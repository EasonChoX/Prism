CREATE TABLE IF NOT EXISTS reports(
 id TEXT PRIMARY KEY, created INTEGER NOT NULL, game TEXT NOT NULL, kind TEXT NOT NULL, detail TEXT NOT NULL,
 diagnostics TEXT NOT NULL, state TEXT NOT NULL DEFAULT 'new', fixed TEXT, duplicate TEXT,
 FOREIGN KEY(duplicate) REFERENCES reports(id) ON DELETE SET NULL
);
CREATE INDEX IF NOT EXISTS report_sort ON reports(created DESC);
CREATE INDEX IF NOT EXISTS report_queue ON reports(state,kind,created DESC);
CREATE INDEX IF NOT EXISTS related_game ON reports(game COLLATE NOCASE,kind,created DESC);
CREATE TABLE IF NOT EXISTS compatibility(
 appid TEXT PRIMARY KEY, result TEXT NOT NULL, profile TEXT NOT NULL, build INTEGER NOT NULL, updated INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS metrics(
 day TEXT NOT NULL,event TEXT NOT NULL,count INTEGER NOT NULL DEFAULT 0,PRIMARY KEY(day,event)
);
CREATE TABLE IF NOT EXISTS attachments(
 report_id TEXT PRIMARY KEY REFERENCES reports(id) ON DELETE CASCADE,
 bytes INTEGER NOT NULL CHECK(bytes>0 AND bytes<=524288)
);
CREATE TABLE IF NOT EXISTS login_challenges(
 account TEXT PRIMARY KEY, challenge TEXT UNIQUE NOT NULL, proof TEXT NOT NULL,
 created INTEGER NOT NULL, expires INTEGER NOT NULL, attempts INTEGER NOT NULL CHECK(attempts BETWEEN 0 AND 5)
);
CREATE INDEX IF NOT EXISTS challenge_ttl ON login_challenges(expires);
CREATE TABLE IF NOT EXISTS login_sessions(
 handle TEXT PRIMARY KEY, account TEXT NOT NULL, expires INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS session_ttl ON login_sessions(expires);
CREATE TABLE IF NOT EXISTS prism_accounts(
 account TEXT PRIMARY KEY, uid TEXT NOT NULL UNIQUE, created INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS owner_sessions ON login_sessions(account);

CREATE TABLE IF NOT EXISTS pilot_images(
 report_id TEXT PRIMARY KEY REFERENCES attachments(report_id) ON DELETE CASCADE,
 image BLOB NOT NULL CHECK(length(image)>0 AND length(image)<=524288)
);
CREATE TABLE IF NOT EXISTS mail_quota(
 account TEXT PRIMARY KEY, window_start INTEGER NOT NULL, sent INTEGER NOT NULL
);
CREATE TRIGGER IF NOT EXISTS remove_prism_identity AFTER DELETE ON prism_accounts
BEGIN
 DELETE FROM login_sessions WHERE account=OLD.account;
 DELETE FROM login_challenges WHERE account=OLD.account;
END;
