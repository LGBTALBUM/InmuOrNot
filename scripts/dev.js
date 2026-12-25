import { randomBytes } from "node:crypto";
import { mkdirSync, readFileSync, readdirSync } from "node:fs";
import { createServer } from "node:http";
import { Readable } from "node:stream";
import { DatabaseSync } from "node:sqlite";
import { pathToFileURL } from "node:url";
import worker from "../src/worker.js";

const migrations = new URL("../migrations/", import.meta.url);
const assets = new Map([
  ["/", ["index.html", "text/html; charset=utf-8"]],
  ["/index.html", ["index.html", "text/html; charset=utf-8"]],
  ["/logo.svg", ["logo.svg", "image/svg+xml"]],
  ["/favicon.ico", ["logo.svg", "image/svg+xml"]],
  ["/styles.css", ["styles.css", "text/css; charset=utf-8"]],
  ["/app.js", ["app.js", "text/javascript; charset=utf-8"]],
  ["/copy.js", ["copy.js", "text/javascript; charset=utf-8"]],
  ["/survey.js", ["survey.js", "text/javascript; charset=utf-8"]],
]);

export function openLocalDb(filename = ":memory:") {
  const db = new DatabaseSync(filename);
  db.exec("CREATE TABLE IF NOT EXISTS local_migrations (name TEXT PRIMARY KEY)");
  for (const name of readdirSync(migrations).filter((file) => file.endsWith(".sql")).sort()) {
    if (db.prepare("SELECT name FROM local_migrations WHERE name = ?").get(name)) continue;
    db.exec("BEGIN IMMEDIATE");
    try {
      db.exec(readFileSync(new URL(name, migrations), "utf8"));
      db.prepare("INSERT INTO local_migrations VALUES (?)").run(name);
      db.exec("COMMIT");
    } catch (error) {
      db.exec("ROLLBACK");
      db.close();
      throw error;
    }
  }
  const prepare = (query, values = []) => ({
    bind: (...bindings) => prepare(query, bindings),
    run: () => db.prepare(query).run(...values),
    first(column) {
      const row = db.prepare(query).get(...values);
      if (!row) return null;
      return column ? row[column] : row;
    },
  });
  return {
    prepare,
    batch(statements) {
      db.exec("BEGIN IMMEDIATE");
      try {
        const results = statements.map((statement) => statement.run());
        db.exec("COMMIT");
        return results;
      } catch (error) {
        db.exec("ROLLBACK");
        throw error;
      }
    },
    close: () => db.close(),
  };
}

export function createDevServer(db, surveyPercent = 100) {
  const env = {
    DB: db,
    QUIZ_SECRET: randomBytes(32).toString("base64url"),
    SURVEY_PERCENT: String(surveyPercent),
  };
  return createServer(async (incoming, outgoing) => {
    try {
      const url = new URL(incoming.url, "http://" + incoming.headers.host);
      if (url.pathname.startsWith("/api/")) {
        const hasBody = incoming.method !== "GET" && incoming.method !== "HEAD";
        const request = new Request(url, {
          method: incoming.method,
          headers: incoming.headers,
          ...(hasBody ? { body: Readable.toWeb(incoming), duplex: "half" } : {}),
        });
        const response = await worker.fetch(request, env);
        outgoing.writeHead(response.status, Object.fromEntries(response.headers));
        outgoing.end(incoming.method === "HEAD" ? undefined : Buffer.from(await response.arrayBuffer()));
        return;
      }
      const asset = assets.get(url.pathname);
      if (!asset || !["GET", "HEAD"].includes(incoming.method)) {
        outgoing.writeHead(404).end();
        return;
      }
      outgoing.writeHead(200, { "Content-Type": asset[1], "Cache-Control": "no-store" });
      outgoing.end(incoming.method === "HEAD" ? undefined : readFileSync(new URL("../public/" + asset[0], import.meta.url)));
    } catch (error) {
      console.error(error.message);
      if (!outgoing.headersSent) outgoing.writeHead(500);
      outgoing.end();
    }
  });
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  mkdirSync(".local", { recursive: true });
  const db = openLocalDb(".local/quiz.sqlite");
  db.prepare("DELETE FROM attempts WHERE expires_at <= ?").bind(Date.now()).run();
  const port = Number(process.env.PORT ?? 8787);
  const server = createDevServer(db);
  server.listen(port, "127.0.0.1", () => {
    console.log("Quiz available at http://127.0.0.1:" + server.address().port);
  });
}
