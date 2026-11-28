# Claude Code usage tracker

A local tracker of the owner's own Claude Code use on macOS: Python receiver, SQLite, local HTML dashboard.

## Read first

- `spec.md`: design, privacy rules and build task list. This is the master copy of the spec.
- `schema.sql`: database definition.
- `evals/rubric.md` and `evals/cases.md`: how your work is judged.
- `notes.md`, if present: decisions and open items (not in git).

Check the task list in `spec.md` for current status. Do not start building until the owner approves.

## Way of working

- Build one step at a time, then stop for review.
- If the spec is unclear, contradictory or wrong, say so. Agree any change first, then update `spec.md`.
- Add nothing beyond the spec without approval.
- Ask before decisions that are hard to undo.
- Explain any change to `~/.claude/settings.json` or login items before the owner runs it.
- Commit or push only when asked.
- End each step with what was tested, what was not, and what you assumed.
- Keep the task list in `spec.md` and the status table in `README.md` accurate. Tick only what is really done.
- When you reference a website and uses information from the website, always add a link of that website to a list maintained under a section titled References at the bottom of README.md
- Ask question when anything unclear or contradictory.
- Anytime you are running quick checks to validate design, create a md file under design-tests for the specific check and update it with a Step-by-Step Action plan and provide results in that document when those tests are completed. Also copy code of any temporary and permanent source files created during such tests so that those design tests can be run in isolation

## Evals

- Never weaken, skip or edit an eval or the rubric to make something pass without approval.
- Run the cases for the current step and rerun earlier ones. Until a case is automated, say how you checked it.
- Do not write code that only recognises the eval inputs.
- The owner does the scoring. Give evidence, not a score.

## Privacy

- Mask secrets before anything is written: database, backup file, logs or dashboard. Mask first, shorten second.
- Skill arguments over 120 characters become `too long: ` plus the first 100. The schema triggers shorten but do not mask.
- For other tools, store parameter names only. Never store prompts, responses or raw error messages.
- The tracker sends nothing off the Mac.
- Test with made-up data, not the records in `data/`. Assemble fake secrets while tests run, so no key-like text is committed.
- Show the owner any sample captured from real sessions, for review, before saving it to the repository.

## Code

- Python 3.12, standard library only at run time. Ask before adding a dependency.
- Lint with Ruff.
- No user-specific paths: the project must work on other Macs.
- The tracker must never slow or break Claude Code, including when the receiver is stopped.

## Database

```bash
mkdir -p data && sqlite3 data/usage.db < schema.sql
```

Rerunning `schema.sql` keeps data but does not upgrade existing tables.
