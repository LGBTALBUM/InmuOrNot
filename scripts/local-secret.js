import { randomBytes } from "node:crypto";
import { writeFileSync } from "node:fs";

try {
  writeFileSync(".dev.vars", "QUIZ_SECRET=" + randomBytes(32).toString("base64url") + "\nSURVEY_PERCENT=100\n", {
    flag: "wx",
    mode: 0o600,
  });
} catch (error) {
  if (error.code !== "EEXIST") throw error;
}
