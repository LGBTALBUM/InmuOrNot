import { execFileSync } from "node:child_process";
import { locales } from "../src/question-bank.js";
import { calibrateQuestions } from "../src/questions.js";

const query = [
  "SELECT revision, questions,",
  "(SELECT json_group_object(locale, json(counters)) FROM learning) AS learning",
  "FROM question_bank_versions ORDER BY revision DESC LIMIT 1",
].join(" ");

function printScores(promptLocale) {
  const output = execFileSync("mise", [
    "exec", "--", "wrangler", "d1", "execute", "DB", "--remote", "--json", "--command", query,
  ], {
    cwd: new URL("../", import.meta.url),
    encoding: "utf8",
    maxBuffer: 16 * 1024 * 1024,
    stdio: ["ignore", "pipe", "inherit"],
  });

  const [response] = JSON.parse(output);
  if (!response?.success) throw new Error("D1 查询失败。");
  const [latest] = response.results;
  if (!latest) throw new Error("没有已发布的题库。");

  const bank = JSON.parse(latest.questions);
  const learning = JSON.parse(latest.learning ?? "{}");
  const promptColumn = `题面 (${promptLocale})`;
  const rows = new Map(bank.map(({ id, text }) => {
    const row = { id, 日文题面: text.ja };
    if (promptLocale !== "ja") row[promptColumn] = text[promptLocale] ?? "";
    return [id, row];
  }));

  for (const locale of locales) {
    const { yes, no } = calibrateQuestions(bank, locale, learning[locale] ?? {});
    for (const item of [...yes, ...no]) {
      rows.get(item.id)[locale] = Number(item.baseline.toFixed(3));
    }
  }

  const columns = ["id", "日文题面", ...(promptLocale === "ja" ? [] : [promptColumn]), ...locales];
  console.log(`题库版本 ${latest.revision}`);
  console.table([...rows.values()], columns);
}

const [promptLocale = "zh-Hans", ...extra] = process.argv.slice(2);
const usage = `用法：mise run scores [语言代码]\n可选语言：${locales.join("、")}\n默认：zh-Hans`;
if (promptLocale === "--help" || promptLocale === "-h") {
  console.log(usage);
} else if (!locales.includes(promptLocale) || extra.length) {
  console.error(usage);
  process.exitCode = 1;
} else {
  try {
    printScores(promptLocale);
  } catch (error) {
    console.error("无法读取动态分值。", error.message);
    process.exitCode = 1;
  }
}
