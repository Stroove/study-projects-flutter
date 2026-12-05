import { DatabaseSync } from "node:sqlite";
import { mkdirSync } from "node:fs";
import { fileURLToPath } from "node:url";

mkdirSync(new URL("./data/", import.meta.url), { recursive: true });
export const db = new DatabaseSync(
  process.env.STUDY_DB ||
    fileURLToPath(new URL("./data/study.sqlite", import.meta.url)),
);
db.exec(`
  PRAGMA foreign_keys = ON;
  PRAGMA journal_mode = WAL;
  CREATE TABLE IF NOT EXISTS users (
    id TEXT PRIMARY KEY, name TEXT NOT NULL, email TEXT UNIQUE NOT NULL,
    password TEXT NOT NULL, recovery TEXT NOT NULL, notifications INTEGER NOT NULL DEFAULT 1
  );
  CREATE TABLE IF NOT EXISTS sessions (
    token TEXT PRIMARY KEY, user_id TEXT NOT NULL REFERENCES users(id), expires INTEGER NOT NULL
  );
  CREATE TABLE IF NOT EXISTS projects (
    id TEXT PRIMARY KEY, title TEXT NOT NULL, description TEXT NOT NULL,
    owner_id TEXT NOT NULL REFERENCES users(id), code TEXT UNIQUE NOT NULL
  );
  CREATE TABLE IF NOT EXISTS members (
    project_id TEXT NOT NULL REFERENCES projects(id), user_id TEXT NOT NULL REFERENCES users(id),
    PRIMARY KEY (project_id, user_id)
  );
  CREATE TABLE IF NOT EXISTS tasks (
    id TEXT PRIMARY KEY, project_id TEXT NOT NULL REFERENCES projects(id),
    title TEXT NOT NULL, description TEXT NOT NULL,
    assignee_id TEXT NOT NULL REFERENCES users(id), due TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'todo'
  );
  CREATE TABLE IF NOT EXISTS notifications (
    id TEXT PRIMARY KEY, user_id TEXT NOT NULL REFERENCES users(id),
    task_id TEXT NOT NULL REFERENCES tasks(id), title TEXT NOT NULL,
    created TEXT NOT NULL, seen INTEGER NOT NULL DEFAULT 0
  );
`);
export function transaction(action) {
  db.exec("BEGIN IMMEDIATE");
  try {
    const result = action();
    db.exec("COMMIT");
    return result;
  } catch (error) {
    db.exec("ROLLBACK");
    throw error;
  }
}

// CREATE IF NOT EXISTS also upgrades databases created before push support.
db.exec(`
  CREATE TABLE IF NOT EXISTS devices (
    registration_id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL REFERENCES users(id),
    session_token TEXT NOT NULL REFERENCES sessions(token) ON DELETE CASCADE
  );
  CREATE TABLE IF NOT EXISTS push_jobs (
    notification_id TEXT NOT NULL REFERENCES notifications(id),
    registration_id TEXT NOT NULL REFERENCES devices(registration_id) ON DELETE CASCADE,
    attempts INTEGER NOT NULL DEFAULT 0,
    next_attempt INTEGER NOT NULL DEFAULT 0,
    PRIMARY KEY (notification_id, registration_id)
  );
`);

if (
  db
    .prepare("PRAGMA table_info(devices)")
    .all()
    .some((column) => column.name === "fid")
) {
  db.exec("ALTER TABLE devices RENAME COLUMN fid TO registration_id");
}
if (
  db
    .prepare("PRAGMA table_info(push_jobs)")
    .all()
    .some((column) => column.name === "device_fid")
) {
  db.exec("ALTER TABLE push_jobs RENAME COLUMN device_fid TO registration_id");
}
