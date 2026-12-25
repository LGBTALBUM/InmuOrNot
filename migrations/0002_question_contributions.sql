CREATE TABLE question_contributions (
  id TEXT PRIMARY KEY,
  zh TEXT NOT NULL,
  ja TEXT NOT NULL,
  ko TEXT NOT NULL,
  en TEXT NOT NULL,
  origin TEXT NOT NULL,
  submitted_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'added', 'declined'))
) WITHOUT ROWID;
