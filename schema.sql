-- Claude Code usage tracker: database schema, version 2.
-- Create a new, empty database from the project folder:
--     mkdir -p data && sqlite3 data/usage.db < schema.sql
-- Safe to run again: existing tables and data are left alone.
-- It does not upgrade tables made by an older version of this file.
-- Times are UTC text in ISO 8601 form.

PRAGMA journal_mode = WAL;

BEGIN;

CREATE TABLE IF NOT EXISTS sessions (
    session_id      TEXT PRIMARY KEY NOT NULL,
    name            TEXT,
    started_at      TEXT,
    ended_at        TEXT,
    project         TEXT,
    git_branch      TEXT,
    claude_version  TEXT,
    client          TEXT,
    context_latest  INTEGER,
    context_peak    INTEGER
);

CREATE TABLE IF NOT EXISTS model_requests (
    id                  INTEGER PRIMARY KEY,
    session_id          TEXT NOT NULL,
    prompt_id           TEXT,
    at                  TEXT NOT NULL,
    model               TEXT,
    input_tokens        INTEGER,
    output_tokens       INTEGER,
    cache_read_tokens   INTEGER,
    cache_write_tokens  INTEGER,
    cost_usd            REAL,
    duration_ms         INTEGER,
    context_tokens      INTEGER,
    query_source        TEXT,
    agent_name          TEXT,
    skill_name          TEXT
);

CREATE TABLE IF NOT EXISTS skill_runs (
    id           INTEGER PRIMARY KEY,
    session_id   TEXT NOT NULL,
    prompt_id    TEXT,
    at           TEXT NOT NULL,
    skill_name   TEXT,
    "trigger"    TEXT,
    source       TEXT,
    plugin       TEXT,
    args_masked  TEXT
);

-- Arguments longer than 120 characters are kept as 'too long: ' plus the first 100.
-- Callers must mask secrets before inserting; these triggers only shorten.
CREATE TRIGGER IF NOT EXISTS trg_skill_runs_args_insert
AFTER INSERT ON skill_runs
WHEN length(NEW.args_masked) > 120
BEGIN
    UPDATE skill_runs SET args_masked = 'too long: ' || substr(NEW.args_masked, 1, 100)
    WHERE id = NEW.id;
END;

CREATE TRIGGER IF NOT EXISTS trg_skill_runs_args_update
AFTER UPDATE OF args_masked ON skill_runs
WHEN length(NEW.args_masked) > 120
BEGIN
    UPDATE skill_runs SET args_masked = 'too long: ' || substr(NEW.args_masked, 1, 100)
    WHERE id = NEW.id;
END;

-- A rejected call has decision = 'reject' and no success, error_type or duration_ms.
CREATE TABLE IF NOT EXISTS tool_calls (
    id               INTEGER PRIMARY KEY,
    session_id       TEXT NOT NULL,
    prompt_id        TEXT,
    tool_use_id      TEXT,
    at               TEXT NOT NULL,
    tool_name        TEXT,
    mcp_server       TEXT,
    param_names      TEXT,
    decision         TEXT,
    decision_source  TEXT,
    success          INTEGER CHECK (success IN (0, 1)),
    error_type       TEXT,
    duration_ms      INTEGER,
    UNIQUE (session_id, tool_use_id)
);

CREATE TABLE IF NOT EXISTS subagent_runs (
    id             INTEGER PRIMARY KEY,
    session_id     TEXT NOT NULL,
    agent_id       TEXT,
    agent_type     TEXT,
    is_background  INTEGER CHECK (is_background IN (0, 1)),
    model          TEXT,
    started_at     TEXT,
    ended_at       TEXT,
    tool_count     INTEGER,
    duration_ms    INTEGER
);

CREATE TABLE IF NOT EXISTS hook_runs (
    id           INTEGER PRIMARY KEY,
    session_id   TEXT NOT NULL,
    at           TEXT NOT NULL,
    hook_event   TEXT,
    hook_name    TEXT,
    num_hooks    INTEGER,
    num_success  INTEGER,
    num_errors   INTEGER,
    duration_ms  INTEGER
);

CREATE TABLE IF NOT EXISTS api_errors (
    id           INTEGER PRIMARY KEY,
    session_id   TEXT NOT NULL,
    at           TEXT NOT NULL,
    status_code  INTEGER,
    attempts     INTEGER,
    duration_ms  INTEGER
);

CREATE TABLE IF NOT EXISTS limit_snapshots (
    id                   INTEGER PRIMARY KEY,
    session_id           TEXT NOT NULL,
    at                   TEXT NOT NULL,
    five_hour_pct        REAL,
    five_hour_resets_at  TEXT,
    seven_day_pct        REAL,
    seven_day_resets_at  TEXT
);

-- Empty text, not NULL, means "none", so that each combination has one row.
CREATE TABLE IF NOT EXISTS daily_totals (
    day                 TEXT NOT NULL,
    project             TEXT NOT NULL DEFAULT '',
    git_branch          TEXT NOT NULL DEFAULT '',
    model               TEXT NOT NULL DEFAULT '',
    skill_name          TEXT NOT NULL DEFAULT '',
    agent_name          TEXT NOT NULL DEFAULT '',
    request_count       INTEGER NOT NULL DEFAULT 0,
    skill_run_count     INTEGER NOT NULL DEFAULT 0,
    input_tokens        INTEGER NOT NULL DEFAULT 0,
    output_tokens       INTEGER NOT NULL DEFAULT 0,
    cache_read_tokens   INTEGER NOT NULL DEFAULT 0,
    cache_write_tokens  INTEGER NOT NULL DEFAULT 0,
    cost_usd            REAL NOT NULL DEFAULT 0,
    PRIMARY KEY (day, project, git_branch, model, skill_name, agent_name)
);

CREATE INDEX IF NOT EXISTS idx_model_requests_session ON model_requests (session_id, prompt_id);
CREATE INDEX IF NOT EXISTS idx_model_requests_at      ON model_requests (at);
CREATE INDEX IF NOT EXISTS idx_skill_runs_match       ON skill_runs (session_id, prompt_id, skill_name);
CREATE INDEX IF NOT EXISTS idx_skill_runs_at          ON skill_runs (at);
CREATE INDEX IF NOT EXISTS idx_tool_calls_at          ON tool_calls (at);
CREATE INDEX IF NOT EXISTS idx_subagent_runs_session  ON subagent_runs (session_id, agent_id);
CREATE INDEX IF NOT EXISTS idx_hook_runs_at           ON hook_runs (at);
CREATE INDEX IF NOT EXISTS idx_api_errors_at          ON api_errors (at);
CREATE INDEX IF NOT EXISTS idx_limit_snapshots_at     ON limit_snapshots (at);

PRAGMA user_version = 2;

COMMIT;
