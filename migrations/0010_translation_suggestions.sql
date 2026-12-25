CREATE TABLE translation_suggestions (
  id TEXT PRIMARY KEY,
  question_id TEXT NOT NULL,
  bank_revision INTEGER NOT NULL,
  locale TEXT NOT NULL,
  field TEXT NOT NULL CHECK (field IN ('prompt', 'explanation')),
  current_text TEXT NOT NULL,
  suggested_text TEXT NOT NULL,
  submitted_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'applied', 'declined'))
) WITHOUT ROWID;
