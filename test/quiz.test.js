import assert from "node:assert/strict";
import { createHash, randomBytes } from "node:crypto";
import { once } from "node:events";
import { after, before, test } from "node:test";
import { copy } from "../public/copy.js";
import { surveyOptions } from "../public/survey.js";
import { createDevServer, openLocalDb } from "../scripts/dev.js";
import { MAX_SCORE, buildQuiz, calibrateQuestions, questionPrompt } from "../src/questions.js";
import { sealQuiz } from "../src/tickets.js";
import worker from "../src/worker.js";

let db;
let server;
let base;
// The published bank in the migrated database is the source of truth.
const seed = openLocalDb();
const latest = seed.prepare("SELECT revision, questions FROM question_bank_versions ORDER BY revision DESC LIMIT 1").first();
seed.close();
const bank = { locales: ["zh-Hans", "zh-TW", "ja", "ko", "en", "ca-ES"], questions: JSON.parse(latest.questions) };
const questionById = new Map(bank.questions.map((question) => [question.id, question]));

before(async () => {
  db = openLocalDb();
  server = createDevServer(db);
  server.listen(0, "127.0.0.1");
  await once(server, "listening");
  base = "http://127.0.0.1:" + server.address().port;
});

after(async () => {
  if (server?.listening) await new Promise((resolve) => server.close(resolve));
  db?.close();
});

async function post(route, payload) {
  const response = await fetch(base + "/api/" + route, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(payload),
  });
  assert.equal(response.headers.get("cache-control"), "no-store");
  return { status: response.status, data: await response.json() };
}

test("all quiz languages provide the survey, contribution and verdict labels", () => {
  assert.deepEqual(Object.keys(copy).sort(), [...bank.locales].sort());
  for (const locale of bank.locales) {
    const strings = copy[locale];
    assert.deepEqual(Object.keys(strings).sort(), Object.keys(copy.en).sort());
    assert.deepEqual(Object.keys(strings.translation).sort(), Object.keys(copy.en.translation).sort());
    assert.ok(Object.values(strings.translation).every((label) => label.trim()));
    for (const [field, key] of [["familiarity", "familiarityOptions"], ["approach", "approachOptions"], ["nativeLanguage", "languageOptions"]]) {
      assert.ok(surveyOptions[field].every((option) => strings[key][option]?.trim()), `${locale} ${field}`);
    }
    assert.equal(strings.contribution.fields.length, bank.locales.length, locale);
    assert.ok(strings.contribution.fields.every((label) => label.trim()), `${locale} contribution fields`);
  }
});

test("opening a round returns localized prompts and a ticket without writing an attempt", async () => {
  const countAttempts = () => db.prepare("SELECT count(*) AS total FROM attempts").first("total");
  const before = countAttempts();
  assert.equal((await fetch(base)).status, 200);
  for (const path of ["/data/questions.json", "/src/questions.js", "/wrangler.jsonc", "/.dev.vars"]) {
    assert.equal((await fetch(base + path)).status, 404);
  }
  for (const locale of bank.locales) {
    const { status, data } = await post("quiz", { locale });
    assert.equal(status, 200);
    assert.deepEqual(Object.keys(data).sort(), ["questions", "ticket"]);
    assert.equal(data.questions.length, 10);
    assert.equal(new Set(data.questions.map((question) => question.text)).size, 10);
    const allowed = locale === "ja" ? ["text"] : ["text", "original", "japanese", "kana", "romaji"];
    assert.ok(data.questions.every((question) => question.text && Object.keys(question).every((key) => allowed.includes(key))));
    const labels = data.questions.map(({ text }) => bank.questions.find((question) => question.text[locale] === text).inmu);
    assert.equal(labels.filter(Boolean).length, 5);
    assert.equal(labels.filter((label) => !label).length, 5);
  }
  const local = bank.questions.find((question) => question.id === "pingwei-why-yelling");
  assert.deepEqual(questionPrompt(local, "zh-Hans"), {
    text: local.text["zh-Hans"], japanese: local.text.ja, kana: local.kana, romaji: local.romaji,
  });
  assert.deepEqual(questionPrompt(local, "ja"), { text: local.text.ja });
  for (const question of bank.questions) {
    if (question.romaji !== null) {
      assert.match(question.romaji, /^[\x20-\x7E]+$/, `Expected pure ASCII romaji for ${question.id}`);
    }
  }
  assert.equal(countAttempts(), before);
});

test("publishing new questions refreshes new quizzes and preserves open quizzes", async (t) => {
  let now = Date.now();
  t.mock.method(Date, "now", () => now);
  const localDb = openLocalDb();
  t.after(() => localDb.close());
  const reads = [];
  const binding = {
    ...localDb,
    prepare(sql) {
      if (sql.startsWith("SELECT")) reads.push(sql);
      return localDb.prepare(sql);
    },
  };
  const env = {
    DB: binding,
    QUIZ_SECRET: randomBytes(32).toString("base64url"),
    SURVEY_PERCENT: "100",
  };
  const request = async (path, body, database = binding) => {
    const response = await worker.fetch(new Request("http://localhost/api/" + path, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(body),
    }), { ...env, DB: database });
    assert.equal(response.status, 200);
    return response.json();
  };
  const before = await request("quiz", { locale: "zh-Hans" });
  assert.equal(reads.length, 2);
  await request("quiz", { locale: "zh-Hans" });
  assert.equal(reads.length, 2);

  const publish = () => localDb.prepare(`
    INSERT INTO question_bank_versions (questions)
    VALUES ((SELECT questions FROM question_bank_publishable))
    RETURNING revision
  `).first("revision");
  localDb.prepare("UPDATE questions SET enabled = 0").run();
  assert.throws(publish, /NOT NULL/);
  localDb.prepare("UPDATE questions SET enabled = 1, zh = '新版 ' || zh, inmu = 1 - inmu").run();
  const addQuestion = localDb.prepare("INSERT INTO questions (id, inmu, ja, source_locale, origin) VALUES (?, ?, ?, ?, ?)");
  assert.throws(() => addQuestion.bind("new-example", 1, null, "ca-ES", "测试出处").run(), /NOT NULL/);
  addQuestion.bind("new-example", 1, "新しい問題", "ca-ES", "测试出处").run();
  assert.equal(publish(), latest.revision + 1);
  const contents = localDb.prepare("SELECT questions FROM question_bank_versions WHERE revision = ?").bind(latest.revision + 1).first("questions");
  const updatedBank = JSON.parse(contents);
  assert.equal(updatedBank.length, bank.questions.length + 1);
  for (const locale of bank.locales) {
    const { yes } = calibrateQuestions(updatedBank, locale, {});
    assert.equal(yes.some(({ id }) => id === "new-example"), locale === "ja", locale);
  }

  const cached = await request("quiz", { locale: "zh-Hans" });
  assert.ok(cached.questions.every(({ text }) => !text.startsWith("新版 ")));
  assert.equal(reads.length, 2);
  now += 2 * 60 * 1000 + 1;
  const updated = await request("quiz", { locale: "zh-Hans" });
  assert.ok(updated.questions.every(({ text }) => text.startsWith("新版 ")));
  assert.equal(reads.length, 4);

  const originalAnswers = before.questions.map(({ text }) => bank.questions.find((item) => item.text["zh-Hans"] === text).inmu);
  const result = await request("submit", { ticket: before.ticket, answers: originalAnswers }, { ...binding });
  assert.equal(result.score, MAX_SCORE);
  assert.deepEqual(result.results.map(({ text }) => text), before.questions.map(({ text }) => text));
  assert.ok(reads.some((sql) => sql.includes("WHERE revision = ?")));
});

test("one answer sheet is graded and exact retries return the same result", async () => {
  const { data: { ticket } } = await post("quiz", { locale: "en" });
  const yes = Array(10).fill(true);
  const no = Array(10).fill(false);
  assert.equal((await post("submit", { ticket, answers: [true] })).status, 400);
  const wrongTicket = (ticket[0] === "A" ? "B" : "A") + ticket.slice(1);
  assert.equal((await post("submit", { ticket: wrongTicket, answers: yes })).status, 400);

  const submissions = await Promise.all([
    post("submit", { ticket, answers: yes, score: 999 }),
    post("submit", { ticket, answers: no, score: 999 }),
  ]);
  assert.deepEqual(submissions.map((item) => item.status).sort(), [200, 409]);
  const winner = submissions.findIndex((item) => item.status === 200);
  const retry = await post("submit", { ticket, answers: winner === 0 ? yes : no });
  assert.deepEqual(retry, submissions[winner]);
  const graded = retry.data;
  assert.equal(graded.maxScore, MAX_SCORE);
  assert.equal(graded.results.length, 10);
  assert.equal(new Set(graded.results.map((item) => item.text)).size, 10);
  assert.ok(graded.results.every((item) => typeof item.inmu === "boolean" && Number.isInteger(item.points) && item.explanation));
  assert.equal(graded.results.reduce((sum, item) => sum + item.points, 0), MAX_SCORE);
  assert.equal(graded.score, graded.results.reduce((sum, item) => sum + (item.inmu === item.answer ? item.points : 0), 0));
  assert.equal(graded.offerSurvey, false);
  assert.equal(graded.verdict, "uniform");
});

test("incomplete sheets are caught as overdue and weighted 100-point scores trigger the story verdict", async () => {
  const { data: { ticket, questions } } = await post("quiz", { locale: "ja" });
  const inverse = (question) => !bank.questions.find((item) => item.text.ja === question.text).inmu;
  const partialAnswers = questions.map((question, index) => (index < 6 ? !inverse(question) : null));
  const { data: partial } = await post("submit", { ticket, answers: partialAnswers });
  assert.equal(partial.results[6].answer, null);
  assert.equal(partial.results[6].timedOut, true);
  assert.equal(partial.score, 60);
  assert.equal(partial.verdict, "overdue");

  const { data: mostlyWrong } = await post("quiz", { locale: "ja" });
  const { data: oneCorrect } = await post("submit", {
    ticket: mostlyWrong.ticket,
    answers: mostlyWrong.questions.map((question, index) => (index === 0 ? !inverse(question) : inverse(question))),
  });
  assert.equal(oneCorrect.score, 10);
  assert.equal(oneCorrect.verdict, "reverse");

  const { data: second } = await post("quiz", { locale: "ja" });
  const { data: correct } = await post("submit", {
    ticket: second.ticket,
    answers: second.questions.map((question) => !inverse(question)),
  });
  assert.equal(correct.score, 100);
  assert.equal(correct.verdict, "executed");

  const { data: nearPerfect } = await post("quiz", { locale: "ja" });
  const { data: eightCorrect } = await post("submit", {
    ticket: nearPerfect.ticket,
    answers: nearPerfect.questions.map((question, index) => (index < 8 ? !inverse(question) : inverse(question))),
  });
  assert.equal(eightCorrect.score, 80);
  assert.equal(eightCorrect.verdict, "guidance");

  const { data: third } = await post("quiz", { locale: "ja" });
  const { data: incorrect } = await post("submit", { ticket: third.ticket, answers: third.questions.map(inverse) });
  assert.equal(incorrect.score, 0);
  assert.equal(incorrect.verdict, "executed");

  const { data: fourth } = await post("quiz", { locale: "ja" });
  const { data: timed } = await post("submit", { ticket: fourth.ticket, answers: Array(10).fill(null) });
  assert.ok(timed.results.every((result) => result.answer === null && result.timedOut));
  assert.equal(timed.score, 0);
  assert.equal(timed.verdict, "overdue");
  assert.equal(timed.offerSurvey, false);

  for (const reverse of [false, true]) {
    const { data } = await post("quiz", { locale: "ja" });
    const answers = data.questions.map((question, index) => {
      const preferred = reverse ? inverse(question) : !inverse(question);
      return index < 7 ? preferred : !preferred;
    });
    const { data: suspected } = await post("submit", { ticket: data.ticket, answers });
    assert.equal(suspected.verdict, "suspected");
  }
});

test("weighted scores cross the same story thresholds in both directions", async () => {
  const env = { DB: db, QUIZ_SECRET: randomBytes(32).toString("base64url") };
  const questions = [true, false].flatMap((answer) => (
    bank.questions.filter((question) => question.inmu === answer && question.text.ja).slice(0, 5)
  ));
  const points = [5, 15, 10, 10, 10, 11, 9, 10, 10, 10];
  const cases = [
    [[1, 2, 5], 64, ["released"], ["released"]],
    [[1, 2, 3], 65, ["suspected"], ["suspected", "suspectedReverse"]],
    [[1, 5], 74, ["suspected"], ["suspected", "suspectedReverse"]],
    [[1, 2], 75, ["guidance"], ["reverse"]],
    [[5], 89, ["guidance"], ["reverse"]],
    [[2], 90, ["guidance", "intensiveGuidance"], ["reverse", "intensiveReverse"]],
    [[0], 95, ["guidance", "intensiveGuidance"], ["reverse", "intensiveReverse"]],
    [[], 100, ["executed"], ["executed"]],
  ];

  for (const [missed, highScore, highOutcome, lowOutcome] of cases) {
    for (const reversed of [false, true]) {
      const ticket = await sealQuiz({
        id: crypto.randomUUID(), locale: "ja", ids: questions.map((question) => question.id), points,
        bankRevision: latest.revision, expiresAt: Date.now() + 60_000, survey: false,
      }, env.QUIZ_SECRET);
      const answers = questions.map(({ inmu }, index) => missed.includes(index) !== reversed ? !inmu : inmu);
      const response = await worker.fetch(new Request("http://localhost/api/submit", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ ticket, answers }),
      }), env);
      assert.equal(response.status, 200);
      const { score, verdict, verdictDetail } = await response.json();
      const [expectedVerdict, expectedDetail] = reversed ? lowOutcome : highOutcome;
      assert.equal(score, reversed ? MAX_SCORE - highScore : highScore);
      assert.equal(verdict, expectedVerdict);
      assert.equal(verdictDetail, expectedDetail);
    }
  }
});

function trainingFixture(locale, reverse = false) {
  const tiers = [
    { correct: 64, novice: 14, expert: 14, weight: 137 / 225 },
    { correct: 32, novice: 7, expert: 7, weight: 1 },
    { correct: 10, novice: 0, expert: 10, weight: 179 / 90 },
  ];
  const counters = {};
  const pools = { true: [], false: [] };
  for (const [index, item] of bank.questions.entries()) {
    if (typeof item.text[locale] !== "string") continue;
    const tier = tiers[reverse ? 2 - index % 3 : index % 3];
    counters[item.id + ":total"] = 64;
    counters[item.id + ":correct"] = tier.correct;
    counters[item.id + ":novice"] = 14;
    counters[item.id + ":noviceCorrect"] = tier.novice;
    counters[item.id + ":expert"] = 14;
    counters[item.id + ":expertCorrect"] = tier.expert;
    pools[item.inmu].push({ id: item.id, weight: tier.weight });
  }
  const baselines = new Map();
  for (const pool of Object.values(pools)) {
    const mean = pool.reduce((sum, item) => sum + item.weight, 0) / pool.length;
    for (const item of pool) baselines.set(item.id, 5 + 5 * item.weight / mean);
  }
  return { counters, baselines };
}

test("balanced sheets round the locale's bank baselines to 100 and cover all tiers", (t) => {
  let seed = 90210;
  const random = Math.random;
  t.after(() => { Math.random = random; });
  Math.random = () => {
    seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
    return seed / 2 ** 32;
  };
  for (const locale of bank.locales) {
    assert.deepEqual(buildQuiz(calibrateQuestions(bank.questions, locale, {})).points, Array(10).fill(10));
    const { counters, baselines } = trainingFixture(locale);
    const calibration = calibrateQuestions(bank.questions, locale, counters);
    const seen = new Set();
    for (let round = 0; round < 200; round++) {
      const { ids, points } = buildQuiz(calibration);
      assert.equal(new Set(ids).size, 10);
      assert.equal(ids.filter((id) => questionById.get(id).inmu).length, 5);
      assert.equal(points.reduce((sum, value) => sum + value, 0), MAX_SCORE);
      assert.ok(Math.min(...points) < 10 && Math.max(...points) > 10);
      for (const [index, id] of ids.entries()) {
        const baseline = baselines.get(id);
        assert.ok([Math.floor(baseline), Math.ceil(baseline)].includes(points[index]));
        seen.add(id);
      }
    }
    assert.equal(seen.size, baselines.size);
  }
});

test("when every sampled sheet is too easy, same-answer swaps recover a mixed sheet", (t) => {
  t.mock.method(Math, "random", () => 0);
  const pools = { yes: [], no: [] };
  for (const [answer, pool] of Object.entries(pools)) {
    for (let index = 0; index < 10; index++) {
      // Drawing index zero repeatedly selects the first item and then the last four.
      const baseline = index === 0 || index >= 6 ? 8 : 12;
      pool.push({ id: `${answer}-${index}`, weight: 1, baseline, floor: baseline, ceil: baseline });
    }
  }
  const { ids, points } = buildQuiz({ ...pools, bankSpread: 2 });
  assert.equal(new Set(ids).size, 10);
  assert.equal(ids.filter((id) => id.startsWith("yes-")).length, 5);
  assert.deepEqual(points.toSorted((left, right) => left - right), [8, 8, 8, 8, 8, 12, 12, 12, 12, 12]);
});

test("a bank without an exact rounding solution spreads the minimum point correction", () => {
  const counters = {};
  const baselines = new Map();
  const noPool = bank.questions.filter((item) => !item.inmu);
  for (const [index, { id }] of noPool.entries()) {
    const easy = index < noPool.length / 2;
    counters[id + ":total"] = 64;
    counters[id + ":correct"] = easy ? 50 : 14;
    counters[id + ":novice"] = 14;
    counters[id + ":noviceCorrect"] = easy ? 12 : 0;
    counters[id + ":expert"] = 14;
    counters[id + ":expertCorrect"] = easy ? 14 : 13;
    baselines.set(id, easy ? 8 : 12);
  }
  const { ids, points } = buildQuiz(calibrateQuestions(bank.questions, "ja", counters));
  assert.equal(points.reduce((sum, value) => sum + value, 0), MAX_SCORE);
  // Five 8-or-12 point items alongside five 10-point items total 98 or 102 at best.
  const corrections = ids.map((id, index) => Math.abs(points[index] - (baselines.get(id) ?? 10)));
  assert.ok(corrections.every((value) => value <= 1));
  assert.equal(corrections.reduce((sum, value) => sum + value, 0), 2);
});

test("opening a quiz locks the points from its own language's calibration", async (t) => {
  const afterCacheExpiry = Date.now() + 5 * 60 * 1000 + 1;
  t.mock.method(Date, "now", () => afterCacheExpiry);
  const save = (locale, data) => db.prepare("INSERT OR REPLACE INTO learning (locale, counters) VALUES (?, ?)")
    .bind(locale, JSON.stringify(data)).run();
  t.after(() => db.prepare("DELETE FROM learning WHERE locale IN ('ja', 'en')").run());
  const profiles = new Map([
    ["ja", trainingFixture("ja")],
    ["en", trainingFixture("en", true)],
  ]);
  for (const [locale, { counters }] of profiles) save(locale, counters);
  const rounds = new Map();
  for (const locale of profiles.keys()) {
    const { status, data } = await post("quiz", { locale });
    assert.equal(status, 200);
    rounds.set(locale, data);
    save(locale, {});
  }
  for (const [locale, { ticket, questions }] of rounds) {
    const items = questions.map(({ text }) => bank.questions.find((item) => item.text[locale] === text));
    const { status, data } = await post("submit", { ticket, answers: items.map((item) => item.inmu) });
    assert.equal(status, 200);
    assert.equal(data.score, MAX_SCORE);
    const otherLocale = locale === "ja" ? "en" : "ja";
    let differsFromOtherLocale = false;
    for (const [index, { id }] of items.entries()) {
      const baseline = profiles.get(locale).baselines.get(id);
      const otherBaseline = profiles.get(otherLocale).baselines.get(id);
      const points = data.results[index].points;
      assert.ok([Math.floor(baseline), Math.ceil(baseline)].includes(points));
      if (![Math.floor(otherBaseline), Math.ceil(otherBaseline)].includes(points)) differsFromOtherLocale = true;
    }
    assert.ok(differsFromOtherLocale);
  }
});

test("survey is optional, counted once, and only sincere answers train item weights", async () => {
  const survey = { familiarity: "expert", approach: "honest", nativeLanguage: "ko" };
  const totals = () => {
    const row = db.prepare("SELECT counters FROM learning WHERE locale = ?").bind("ko").first();
    return JSON.parse(row.counters);
  };
  for (const choice of [true, false]) {
    const { data: { ticket } } = await post("quiz", { locale: "ko" });
    const graded = await post("submit", { ticket, answers: Array(10).fill(choice) });
    assert.equal(graded.data.offerSurvey, false);
    assert.equal(graded.data.verdict, "uniform");
    assert.equal((await post("feedback", { ticket, ...survey })).status, 403);
  }
  const mixed = Array.from({ length: 10 }, (_item, index) => index % 2 === 0);
  mixed[0] = null;
  const feedbackCases = [["honest", "ko"], ["honest", "zh-TW"], ["pretend", "ca"]];
  for (const [approach, nativeLanguage] of feedbackCases) {
    const { data: { ticket } } = await post("quiz", { locale: "ko" });
    assert.equal((await post("feedback", { ticket, ...survey })).status, 409);
    const graded = await post("submit", { ticket, answers: mixed });
    assert.equal(graded.data.offerSurvey, true);
    const responses = await Promise.all(Array.from({ length: 2 }, () => post("feedback", { ticket, ...survey, approach, nativeLanguage })));
    assert.ok(responses.every((response) => response.status === 200 && response.data.received));
  }
  const counters = totals();
  assert.equal(counters["approach:honest"], 2);
  assert.equal(counters["approach:pretend"], 1);
  for (const [, nativeLanguage] of feedbackCases) assert.equal(counters["language:" + nativeLanguage], 1);
  assert.equal(Object.entries(counters).filter(([key]) => key.endsWith(":total")).reduce((sum, [, count]) => sum + count, 0), 18);
});

test("a full survey merges counters without expanding the locale's JSON into rows", async (t) => {
  const { data: { ticket, questions } } = await post("quiz", { locale: "en" });
  const items = questions.map(({ text }) => bank.questions.find((item) => item.text.en === text));
  const answers = items.map(({ inmu }, index) => index === 0 ? !inmu : inmu);
  assert.equal((await post("submit", { ticket, answers })).status, 200);

  const previous = {
    "approach:honest": 11, "retired:total": 42,
    [items[0].id + ":total"]: 7, [items[0].id + ":correct"]: 5,
  };
  db.prepare("INSERT INTO learning (locale, counters) VALUES ('en', ?)").bind(JSON.stringify(previous)).run();
  t.after(() => db.prepare("DELETE FROM learning WHERE locale = 'en'").run());

  const prepare = t.mock.method(db, "prepare");
  const survey = { ticket, familiarity: "new", approach: "honest", nativeLanguage: "zh-TW" };
  assert.equal((await post("feedback", survey)).status, 200);
  for (const call of prepare.mock.calls) assert.doesNotMatch(call.arguments[0], /json_(each|tree)\b/i);

  const expected = { ...previous, "approach:honest": 12, "familiarity:new": 1, "language:zh-TW": 1 };
  for (const [index, { id }] of items.entries()) {
    expected[id + ":total"] = index === 0 ? 8 : 1;
    expected[id + ":correct"] = index === 0 ? 5 : 1;
    expected[id + ":novice"] = 1;
    expected[id + ":noviceCorrect"] = index === 0 ? 0 : 1;
  }
  const saved = db.prepare("SELECT counters FROM learning WHERE locale = 'en'").first("counters");
  assert.deepEqual(JSON.parse(saved), expected);
});

test("translation suggestions capture the reviewed text and stay pending for manual review", async () => {
  const { data: { ticket } } = await post("quiz", { locale: "ca-ES" });
  const questionIndex = 3;
  const proposal = { ticket, questionIndex, field: "prompt", text: " Un altre enunciat. " };
  const suggest = (fields = {}) => post("translation-suggestions", { ...proposal, ...fields });
  assert.equal((await suggest({ ticket: undefined })).status, 400);
  assert.equal((await suggest()).status, 409);

  const { data: { results } } = await post("submit", { ticket, answers: Array(10).fill(null) });
  const item = results[questionIndex];
  assert.equal((await suggest({ questionIndex: 10 })).status, 400);
  assert.equal((await suggest({ field: "answer" })).status, 400);
  assert.equal((await suggest({ text: item.text })).status, 400);
  assert.equal((await suggest({ text: "x".repeat(181) })).status, 400);
  assert.equal((await suggest({ field: "explanation", text: "x".repeat(801) })).status, 400);

  const accepted = { status: 200, data: { received: true } };
  const retries = await Promise.all([suggest({ locale: "en", current_text: "tampered" }), suggest()]);
  assert.deepEqual(retries, [accepted, accepted]);
  const explanation = "Una altra explicació. ".repeat(12).trim();
  assert.deepEqual(await suggest({ field: "explanation", text: explanation }), accepted);

  const { id } = bank.questions.find((question) => question.text["ca-ES"] === item.text);
  const read = (field) => db.prepare("SELECT * FROM translation_suggestions WHERE field = ?").bind(field).first();
  assert.equal(db.prepare("SELECT count(*) AS total FROM translation_suggestions").first("total"), 2);
  for (const [field, current, replacement] of [
    ["prompt", item.text, proposal.text.trim()],
    ["explanation", item.explanation, explanation],
  ]) {
    const row = read(field);
    assert.equal(row.question_id, id);
    assert.equal(row.bank_revision, latest.revision);
    assert.equal(row.locale, "ca-ES");
    assert.equal(row.current_text, current);
    assert.equal(row.suggested_text, replacement);
    assert.equal(row.status, "pending");
  }
  assert.equal(db.prepare("SELECT ca_es FROM questions WHERE id = ?").bind(id).first("ca_es"), item.text);
});

test("contributions accept six languages and keep legacy submissions deduplicated", async () => {
  const legacy = { "zh-Hans": "投稿题面", origin: "投稿出处" };
  const legacyId = createHash("sha256").update(JSON.stringify([[legacy["zh-Hans"], "", "", ""], legacy.origin])).digest("hex");
  db.prepare("INSERT INTO question_contributions (id, zh, ja, ko, en, origin) VALUES (?, ?, '', '', '', ?)")
    .bind(legacyId, legacy["zh-Hans"], legacy.origin).run();

  const accepted = { status: 200, data: { received: true } };
  assert.deepEqual(await post("contributions", { ...legacy, "zh-TW": "", "ca-ES": "" }), accepted);
  const legacyCount = db.prepare("SELECT count(*) AS total FROM question_contributions WHERE origin = ?");
  assert.equal(legacyCount.bind(legacy.origin).first("total"), 1);

  const long = Object.fromEntries(bank.locales.map((locale, index) => [locale, String.fromCodePoint(0x4e00 + index).repeat(180)]));
  long.origin = "出".repeat(400);
  assert.ok(Buffer.byteLength(JSON.stringify(long)) > 4096);
  assert.deepEqual(await post("contributions", long), accepted);
  const saved = db.prepare("SELECT zh_tw, ca_es FROM question_contributions WHERE origin = ?").bind(long.origin).first();
  assert.equal(saved.zh_tw, long["zh-TW"]);
  assert.equal(saved.ca_es, long["ca-ES"]);
});
