# Claude Code usage tracker

A local tracker for your own [Claude Code](https://code.claude.com/docs) use on macOS: skills, sub-agents, tools, hooks, tokens and estimated cost, stored in SQLite on your Mac.

> **Status: early.** Only the database schema exists. Nothing collects data yet.

## Progress

| Step | Content | Status |
| --- | --- | --- |
| 1 | Database | Done |
| 2 | Receiver for telemetry and hook data | Not started |
| 3 | Hooks and status line | Not started |
| 4 | Dashboard | Not started |
| 5 | Retention and install scripts | Not started |

The detailed task list is in [spec.md](spec.md#build-plan-and-checks).

## Set up the database

You need `sqlite3`, which comes with macOS.

```bash
git clone <your-repository-url> claude-usage-tracker
cd claude-usage-tracker
mkdir -p data && sqlite3 data/usage.db < schema.sql
sqlite3 data/usage.db ".tables"
```

The last command should list 9 tables. Printing `wal` during setup is normal.

Running `schema.sql` again keeps existing data. It does not upgrade tables created by an older version of the schema.

## Run the tests

You need Python 3.12. From the project folder:

```bash
python3.12 -m unittest discover -s tests -v
```

The tests use made-up data in memory and don't touch `data/`.

## Files

| File | Purpose |
| --- | --- |
| `schema.sql` | Database tables, indexes and triggers (version 2) |
| `CLAUDE.md` | Working rules for Claude Code |
| `tests/` | Automated tests (so far, eval case P8) |
| `evals/` | Build rubric and eval cases (approved) |
| `spec.md` | Design, data model, privacy rules and build plan |

## Privacy

These are the design rules. The code that enforces masking is not written yet.

- Data stays on your Mac. Each Mac keeps its own database, with no syncing.
- Skill arguments are masked, then shortened if longer than 120 characters. The schema does the shortening only, not the masking.
- For other tools, only parameter names are stored.
- Prompts and responses are not stored.

Never commit `data/` or `backup/`: they hold your usage records. `.gitignore` excludes them.

## References

- [Claude Code monitoring docs](https://code.claude.com/docs/en/monitoring-usage)
- [Claude Code hooks docs](https://code.claude.com/docs/en/hooks)
- [Claude Code status line docs](https://code.claude.com/docs/en/statusline)
