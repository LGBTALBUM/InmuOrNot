import { surveyOptions } from "../public/survey.js";
import { locales, quizBank, quizSetup } from "./question-bank.js";
import { MAX_SCORE, QUESTION_COUNT, buildQuiz, questionExplanation, questionPrompt, reviewQuestion } from "./questions.js";
import { openQuiz, sealQuiz } from "./tickets.js";

const quizLifetime = 30 * 60 * 1000;
const headers = { "Cache-Control": "no-store", "X-Content-Type-Options": "nosniff" };

function error(code, status) {
  return Response.json({ error: code }, { status, headers });
}

async function readBody(request, maxBytes) {
  if (request.headers.get("Content-Type")?.split(";")[0].trim() !== "application/json" || !request.body) {
    return null;
  }
  const reader = request.body.getReader();
  const buffer = new Uint8Array(maxBytes);
  let length = 0;
  try {
    while (true) {
      const { value, done } = await reader.read();
      if (done) break;
      if (length + value.length > buffer.length) {
        await reader.cancel();
        return null;
      }
      buffer.set(value, length);
      length += value.length;
    }
    const body = JSON.parse(new TextDecoder().decode(buffer.subarray(0, length)));
    return body && typeof body === "object" && !Array.isArray(body) ? body : null;
  } catch {
    return null;
  } finally {
    reader.releaseLock();
  }
}

async function start(body, env) {
  if (!locales.includes(body.locale)) return error("invalid_locale", 400);
  const { bank, calibration } = await quizSetup(env.DB, body.locale);
  const { ids, points } = buildQuiz(calibration);
  const session = {
    id: crypto.randomUUID(),
    locale: body.locale,
    ids,
    points,
    bankRevision: bank.revision,
    expiresAt: Date.now() + quizLifetime,
    survey: Math.random() * 100 < Number(env.SURVEY_PERCENT ?? 1),
  };
  const ticket = await sealQuiz(session, env.QUIZ_SECRET);
  return Response.json({
    ticket,
    questions: ids.map((id) => questionPrompt(bank.byId.get(id), body.locale)),
  }, { headers });
}

function answerCode(answer) {
  return answer === null ? 0 : answer ? 2 : 1;
}

function savedAnswer(mask, index) {
  const code = (mask >> (2 * index)) & 3;
  return code === 0 ? null : code === 2;
}

function isUniformSheet(session, mask) {
  const first = savedAnswer(mask, 0);
  if (first === null) return false;
  return session.ids.every((_id, index) => savedAnswer(mask, index) === first);
}

function isEmptySheet(session, mask) {
  return session.ids.every((_id, index) => savedAnswer(mask, index) === null);
}

function grade(session, mask, questions) {
  const results = questions.map((question, index) => {
    const answer = savedAnswer(mask, index);
    return { ...reviewQuestion(question, session.locale, answer, session.points[index]), timedOut: answer === null };
  });
  const incomplete = results.some((result) => result.timedOut);
  const empty = results.every((result) => result.timedOut);
  const score = results.reduce((sum, result) => sum + (result.answer === result.inmu ? result.points : 0), 0);
  const uniform = !incomplete && isUniformSheet(session, mask);
  const lowScore = score < MAX_SCORE / 2;
  const verdictScore = Math.max(score, MAX_SCORE - score);
  let verdict = "released";
  let verdictDetail;
  if (incomplete) verdict = "overdue";
  else if (uniform) verdict = "uniform";
  else if (score === MAX_SCORE || score === 0) verdict = "executed";
  else if (verdictScore >= 75) {
    verdict = lowScore ? "reverse" : "guidance";
    if (verdictScore >= 90) verdictDetail = lowScore ? "intensiveReverse" : "intensiveGuidance";
  } else if (verdictScore >= 65) {
    verdict = "suspected";
    if (lowScore) verdictDetail = "suspectedReverse";
  }
  return {
    score, maxScore: MAX_SCORE, verdict, verdictDetail, results,
    offerSurvey: session.survey && !uniform && !empty,
  };
}

async function submit(body, session, env, questions) {
  const { answers } = body;
  if (!Array.isArray(answers) || answers.length !== QUESTION_COUNT
    || answers.some((answer) => answer !== null && typeof answer !== "boolean")) {
    return error("invalid_answers", 400);
  }
  const mask = answers.reduce((bits, answer, index) => bits | (answerCode(answer) << (2 * index)), 0);
  const committed = await env.DB.prepare(`
    INSERT INTO attempts (id, expires_at, answer_mask) VALUES (?, ?, ?)
    ON CONFLICT (id) DO NOTHING RETURNING answer_mask
  `).bind(session.id, session.expiresAt, mask).first();
  if (!committed) {
    const attempt = await env.DB.prepare("SELECT answer_mask FROM attempts WHERE id = ?")
      .bind(session.id).first();
    if (attempt?.answer_mask !== mask) return error("already_submitted", 409);
  }
  return Response.json(grade(session, mask, questions), { headers });
}

function surveyCounters(body, questions, mask) {
  const counts = {
    ["familiarity:" + body.familiarity]: 1,
    ["approach:" + body.approach]: 1,
    ["language:" + body.nativeLanguage]: 1,
  };
  if (body.approach !== "honest") return counts;

  for (const [index, { id, inmu }] of questions.entries()) {
    const answer = savedAnswer(mask, index);
    if (answer === null) continue;
    const correct = Number(answer === inmu);
    counts[id + ":total"] = 1;
    counts[id + ":correct"] = correct;
    if (body.familiarity === "new" || body.familiarity === "some") {
      counts[id + ":novice"] = 1;
      counts[id + ":noviceCorrect"] = correct;
    } else if (body.familiarity === "expert") {
      counts[id + ":expert"] = 1;
      counts[id + ":expertCorrect"] = correct;
    }
  }
  return counts;
}

function mergeSurveyCounters(db, session, receipt, counts) {
  // Reuse each bound path for the stored value and its delta. A full survey
  // needs 4 + 3 + 4 * 10 = 47 bindings, independent of the bank size.
  const paths = Object.keys(counts).map((key) => "$." + JSON.stringify(key));
  const updates = paths.map((_, index) => {
    const path = `?${index + 5}`;
    return `${path}, COALESCE(json_extract(learning.counters, ${path}), 0) + json_extract(excluded.counters, ${path})`;
  });
  return db.prepare(`
    INSERT INTO learning (locale, counters)
    SELECT ?1, ?2 FROM attempts WHERE id = ?3 AND survey_receipt = ?4
    ON CONFLICT (locale) DO UPDATE SET counters = json_set(learning.counters, ${updates.join(", ")})
  `).bind(session.locale, JSON.stringify(counts), session.id, receipt, ...paths);
}

async function feedback(body, session, env, questions) {
  if (!session.survey) return error("survey_unavailable", 403);
  if (Object.entries(surveyOptions).some(([name, options]) => !options.includes(body[name]))) {
    return error("invalid_feedback", 400);
  }
  const attempt = await env.DB.prepare("SELECT answer_mask, survey_receipt FROM attempts WHERE id = ?")
    .bind(session.id).first();
  if (!attempt) return error("not_submitted", 409);
  if (isUniformSheet(session, attempt.answer_mask) || isEmptySheet(session, attempt.answer_mask)) {
    return error("survey_unavailable", 403);
  }
  if (attempt.survey_receipt) return Response.json({ received: true }, { headers });

  const receipt = crypto.randomUUID();
  const counts = surveyCounters(body, questions, attempt.answer_mask);
  await env.DB.batch([
    env.DB.prepare("UPDATE attempts SET survey_receipt = ? WHERE id = ? AND survey_receipt IS NULL")
      .bind(receipt, session.id),
    mergeSurveyCounters(env.DB, session, receipt, counts),
  ]);
  return Response.json({ received: true }, { headers });
}

async function suggestionId(parts) {
  const payload = new TextEncoder().encode(JSON.stringify(parts));
  const digest = await crypto.subtle.digest("SHA-256", payload);
  return Array.from(new Uint8Array(digest), (byte) => byte.toString(16).padStart(2, "0")).join("");
}

async function contribute(body, env) {
  const fields = [
    body["zh-Hans"] ?? "", body.ja ?? "", body.ko ?? "", body.en ?? "",
    body["zh-TW"] ?? "", body["ca-ES"] ?? "",
  ];
  if (typeof body.origin !== "string" || fields.some((field) => typeof field !== "string")) {
    return error("invalid_contribution", 400);
  }
  const texts = fields.map((field) => field.trim());
  const origin = body.origin.trim();
  if (!texts.some(Boolean) || texts.some((field) => field.length > 180) || !origin || origin.length > 400) {
    return error("invalid_contribution", 400);
  }

  // Retries of the same submission should leave one entry in the review queue.
  const identityTexts = texts.slice(4).some(Boolean) ? texts : texts.slice(0, 4);
  const id = await suggestionId([identityTexts, origin]);
  await env.DB.prepare(`
    INSERT INTO question_contributions (id, zh, ja, ko, en, zh_tw, ca_es, origin)
    VALUES (?, ?, ?, ?, ?, ?, ?, ?)
    ON CONFLICT (id) DO NOTHING
  `).bind(id, ...texts, origin).run();
  return Response.json({ received: true }, { headers });
}

async function suggestTranslation(body, session, env, questions) {
  const { questionIndex, field, text } = body;
  if (!Number.isInteger(questionIndex) || questionIndex < 0 || questionIndex >= questions.length
    || (field !== "prompt" && field !== "explanation") || typeof text !== "string") {
    return error("invalid_translation", 400);
  }
  const question = questions[questionIndex];
  const current = field === "prompt" ? question.text[session.locale] : questionExplanation(question, session.locale);
  const replacement = text.trim();
  if (!replacement || replacement.length > (field === "prompt" ? 180 : 800) || replacement === current.trim()) {
    return error("invalid_translation", 400);
  }
  const attempt = await env.DB.prepare("SELECT id FROM attempts WHERE id = ?").bind(session.id).first();
  if (!attempt) return error("not_submitted", 409);

  const key = [question.id, session.bankRevision, session.locale, field];
  const id = await suggestionId([...key, replacement]);
  await env.DB.prepare(`
    INSERT INTO translation_suggestions (id, question_id, bank_revision, locale, field, current_text, suggested_text)
    VALUES (?, ?, ?, ?, ?, ?, ?)
    ON CONFLICT (id) DO NOTHING
  `).bind(id, ...key, current, replacement).run();
  return Response.json({ received: true }, { headers });
}

const routes = new Map([
  ["/api/quiz", start],
  ["/api/submit", submit],
  ["/api/feedback", feedback],
  ["/api/contributions", contribute],
  ["/api/translation-suggestions", suggestTranslation],
]);

// Per-IP limits (Workers Rate Limiting bindings). Missing binding or errors fail open.
async function limited(request, limiter) {
  if (!limiter) return false;
  try {
    const ip = request.headers.get("CF-Connecting-IP") ?? "unknown";
    const { success } = await limiter.limit({ key: ip });
    return !success;
  } catch {
    return false;
  }
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const route = routes.get(url.pathname);
    if (!route) return error("not_found", 404);
    if (request.method !== "POST") return error("method_not_allowed", 405);
    const origin = request.headers.get("Origin");
    if (origin && origin !== url.origin) return error("invalid_origin", 403);

    const isContribution = route === contribute || route === suggestTranslation;
    if (await limited(request, isContribution ? env.CONTRIBUTE_LIMITER : env.API_LIMITER)) {
      return Response.json({ error: "rate_limited" }, { status: 429, headers: { ...headers, "Retry-After": "60" } });
    }

    const body = await readBody(request, isContribution ? 10_240 : 4096);
    if (!body) return error("invalid_request", 400);
    try {
      if (route === start || route === contribute) return await route(body, env);
      const session = await openQuiz(body.ticket, env.QUIZ_SECRET);
      if (!session) return error("invalid_ticket", 400);
      if (session.expiresAt <= Date.now()) return error("expired_quiz", 410);
      const bank = await quizBank(env.DB, session);
      if (!bank) return error("expired_quiz", 410);
      const questions = session.ids.map((id) => bank.byId.get(id));
      if (questions.some((question) => !question)) return error("expired_quiz", 410);
      return await route(body, session, env, questions);
    } catch (failure) {
      console.error("Quiz request failed:", failure.message);
      return error("unavailable", 503);
    }
  },

  async scheduled(_event, env) {
    await env.DB.prepare("DELETE FROM attempts WHERE expires_at <= ?").bind(Date.now()).run();
  },
};
