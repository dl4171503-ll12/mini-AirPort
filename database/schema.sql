PRAGMA foreign_keys=ON;
CREATE TABLE IF NOT EXISTS snapshots(
    sha256 TEXT PRIMARY KEY CHECK(length(sha256)=64),
    payload BLOB NOT NULL CHECK(length(payload)>=16),
    stored_utc TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS revisions(
    source TEXT NOT NULL,
    slot TEXT NOT NULL,
    sha256 TEXT NOT NULL REFERENCES snapshots(sha256),
    saved_ns INTEGER NOT NULL,
    PRIMARY KEY(source,slot,sha256)
);
CREATE INDEX IF NOT EXISTS by_slot ON revisions(source,slot,saved_ns DESC);
PRAGMA user_version=1;
