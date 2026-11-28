# Claude Code usage tracker: spec

Nov 26, 2026 · Kotesh

Saved Nov 27, 2026. The two diagrams are drawn in Mermaid.

## Summary and decisions

Build a local tracker for your own Claude Code use on macOS, with a dashboard refreshed daily or on demand. This spec comes first; no collector code until you approve it.

| Topic | Decision |
| --- | --- |
| Scope | Claude Code only, one user, VS Code and terminal |
| Plan | Pro or Max |
| Goals | Adoption, cost and tokens, debugging, audit |
| Dashboard | Local HTML page on your Mac |
| Parameters | Skills: masked, shortened argument string. Tools and MCP: names only |
| History | New sessions only |
| Retention | 90 days of detail, then daily totals |
| Grouping | Project folder and git branch |
| Extra fields | Model and cache tokens, errors and duration, tools, MCP and hooks |
| Left out | Compaction events, Claude app and API usage |
| Existing setup | No hooks or status line to preserve |
| Language | Python |
| Storage | SQLite, written by the Python receiver |
| Skill arguments | Masked; over 120 characters, stored as `too long: ` plus the first 100 |
| Skill end time | Not recorded; sessions and sub-agents keep theirs |
| Backup | JSON Lines file for skill runs when the receiver is down |

## Capture

Use Claude Code's built-in telemetry as the main feed, with hooks and the status line filling the gaps. Nothing leaves your Mac through the tracker.

```mermaid
flowchart TD
    CC["Claude Code: VS Code or terminal"]
    CC --> T["Telemetry: tokens, cost, skills, tools, sub-agents, hook runs"]
    CC --> H["Hooks: session start and end, folder, git branch"]
    CC --> S["Status line: session name, context, plan limits"]
    T --> R["Local receiver on localhost: masks skill arguments, keeps only names for other tools"]
    H --> R
    S --> R
    R --> DB[("SQLite database: 90 days, then daily totals")]
    DB --> D["HTML dashboard: built daily or on demand"]
```

- **Telemetry** ([monitoring docs](https://code.claude.com/docs/en/monitoring-usage)): OpenTelemetry events and metrics sent to `localhost`. `OTEL_LOG_TOOL_DETAILS=1` is needed to see real names of your own skills and agents.
- **Hooks** ([hooks docs](https://code.claude.com/docs/en/hooks)): asynchronous command hooks, so Claude is not slowed. They receive session ID, folder and sub-agent ID, and the script reads the git branch. A `UserPromptExpansion` hook captures the arguments of slash commands you type.
- **Status line** ([status line docs](https://code.claude.com/docs/en/statusline)): the source for session name, context percentage and 5-hour and weekly limits.
- **Not used as a feed:** session transcript files, so the tracker does not depend on their format.

## Example: tracking `myskill`

You type `/myskill fix login`. The hook and telemetry report separately, and the receiver matches them by session ID and prompt ID.

Solid arrows are used by the tracker. Dashed arrows are emitted but not stored.

```mermaid
sequenceDiagram
    participant U as You
    participant C as Claude Code
    participant H as Hook scripts
    participant R as Receiver
    participant D as SQLite
    Note over U,D: Session start
    C->>H: 1. SessionStart
    H->>R: 2. folder, git branch
    R->>D: save sessions
    C-->>R: 3. hook_registered
    Note over U,D: Your prompt
    U->>C: 4. /myskill fix login
    C->>H: 5. UserPromptExpansion
    H->>R: 6. masked arguments
    C-->>R: 7. user_prompt
    C->>R: 8. skill_activated
    R->>D: save skill_runs
    Note over U,D: Skill work, repeats as needed
    C->>R: 9. api_request
    R->>D: save model_requests
    C->>R: 10. api_error, if failed
    R->>D: save api_errors
    C->>R: 11. tool_decision
    R->>D: save tool_calls, if rejected
    C->>R: 12. tool_result
    R->>D: save tool_calls
    C->>H: 13. SubagentStart/Stop
    H->>R: 14. agent ID, times
    C->>R: 15. subagent_completed
    R->>D: save subagent_runs
    C-->>R: 16. hook_execution_start
    C->>R: 17. hook_execution_complete
    R->>D: save hook_runs
    Note over U,D: Reply and session end
    C->>U: 18. response
    C->>H: 19. status line data
    H->>R: 20. name, limits
    R->>D: save limit_snapshots
    C->>H: 21. SessionEnd
    H->>R: 22. end time
    R->>D: save sessions
```

- **Message 6** is masked and shortened if too long in the hook script, before it is sent on and stored with the skill run.
- **Message 9** carries token counts, estimated cost and `skill.name`. It repeats for each model request.
- **Messages 10 to 17** happen only if the run hits an error, uses a tool or sub-agent, or fires a hook. Their order varies.
- **Hook events** also fire for the tracker's own hooks, so the dashboard should be able to hide them.
- **If Claude picks `myskill` itself,** messages 5 and 6 don't happen. The arguments come from the `Skill` tool's `tool_result` event, and the receiver masks them.
- **Not drawn:** the token and cost metrics used for sub-agent totals, and events outside this run, such as MCP connections, plugin loads, permission mode changes and compaction. The [monitoring docs](https://code.claude.com/docs/en/monitoring-usage) list more.

## Data model

One local SQLite database holds the records below. Every record carries the session ID and a timestamp.

| Record | Fields | Source |
| --- | --- | --- |
| Session | ID, name, start, end, project folder, git branch, Claude version, client | Hooks, status line, telemetry |
| Model request | Model, input, output, cache read and cache write tokens, estimated cost, duration, context size, agent, skill | Telemetry `api_request` |
| Skill use | Skill name, trigger, source, plugin, masked argument string | Telemetry `skill_activated`; arguments from tool_result or the UserPromptExpansion hook |
| Tool and MCP call | Tool, server, parameter names, decision and who made it, success, error type, duration | Telemetry `tool_result`; tool_decision for rejected calls |
| Sub-agent run | Type, background or not, model, tool count, duration, start and end | Telemetry `subagent_completed`, sub-agent hooks |
| Hook run | Hook event and name, count, successes, errors, duration | Telemetry `hook_execution_complete` |
| API failure | Status code, attempts, duration | Telemetry `api_error` |
| Limit snapshot | 5-hour and 7-day usage percent, reset times | Status line |
| Daily total | Day, project, branch, model, skill, agent, counts, tokens, cost | Rolled up locally |

- **Context size** is input plus cache read plus cache write tokens on each main-conversation request. The session record keeps the latest and the peak.
- **Sub-agent tokens** come from per-request or token-counter data. The `total_tokens` field on `subagent_completed` [covers only the final request](https://code.claude.com/docs/en/monitoring-usage).
- **Slash commands** that run skills are counted under skill use.

## SQL schema

Proposed SQLite tables. Only the local receiver writes to them; Claude Code never writes to the database directly. Times are UTC text in ISO 8601 form.

| Table | Key | Other columns |
| --- | --- | --- |
| `sessions` | `session_id TEXT` | `name TEXT`, `started_at TEXT`, `ended_at TEXT`, `project TEXT`, `git_branch TEXT`, `claude_version TEXT`, `client TEXT`, `context_latest INTEGER`, `context_peak INTEGER` |
| `model_requests` | `id INTEGER` | `session_id TEXT`, `prompt_id TEXT`, `at TEXT`, `model TEXT`, `input_tokens INTEGER`, `output_tokens INTEGER`, `cache_read_tokens INTEGER`, `cache_write_tokens INTEGER`, `cost_usd REAL`, `duration_ms INTEGER`, `context_tokens INTEGER`, `query_source TEXT`, `agent_name TEXT`, `skill_name TEXT` |
| `skill_runs` | `id INTEGER` | `session_id TEXT`, `prompt_id TEXT`, `at TEXT`, `skill_name TEXT`, `trigger TEXT`, `source TEXT`, `plugin TEXT`, `args_masked TEXT` |
| `tool_calls` | `id INTEGER` | `session_id TEXT`, `prompt_id TEXT`, `tool_use_id TEXT`, `at TEXT`, `tool_name TEXT`, `mcp_server TEXT`, `param_names TEXT`, `decision TEXT`, `decision_source TEXT`, `success INTEGER`, `error_type TEXT`, `duration_ms INTEGER` |
| `subagent_runs` | `id INTEGER` | `session_id TEXT`, `agent_id TEXT`, `agent_type TEXT`, `is_background INTEGER`, `model TEXT`, `started_at TEXT`, `ended_at TEXT`, `tool_count INTEGER`, `duration_ms INTEGER` |
| `hook_runs` | `id INTEGER` | `session_id TEXT`, `at TEXT`, `hook_event TEXT`, `hook_name TEXT`, `num_hooks INTEGER`, `num_success INTEGER`, `num_errors INTEGER`, `duration_ms INTEGER` |
| `api_errors` | `id INTEGER` | `session_id TEXT`, `at TEXT`, `status_code INTEGER`, `attempts INTEGER`, `duration_ms INTEGER` |
| `limit_snapshots` | `id INTEGER` | `session_id TEXT`, `at TEXT`, `five_hour_pct REAL`, `five_hour_resets_at TEXT`, `seven_day_pct REAL`, `seven_day_resets_at TEXT` |
| `daily_totals` | `day`, `project`, `git_branch`, `model`, `skill_name`, `agent_name` (all `TEXT`) | `request_count INTEGER`, `skill_run_count INTEGER`, `input_tokens INTEGER`, `output_tokens INTEGER`, `cache_read_tokens INTEGER`, `cache_write_tokens INTEGER`, `cost_usd REAL` |

A rejected call is a `tool_calls` row with `decision` set to `reject` and `success`, `error_type` and `duration_ms` left empty. Approved calls come from `tool_result`, so no call is stored twice. Dashboard success rates leave rejected rows out.

The tables are defined in `schema.sql` in the project folder. To set up the database on another Mac, copy the project folder without `data/` and run `mkdir -p data && sqlite3 data/usage.db < schema.sql` inside it. Each Mac keeps its own data; nothing is synced.

## Storage choice: SQLite

Store the data in SQLite, fed by the Python receiver (decided 2026-11-27). The alternative was JSON Lines files, with or without a receiver.

| | SQLite with receiver (chosen) | Files with receiver | Files without receiver |
| --- | --- | --- | --- |
| Source | Telemetry, hooks, status line | Telemetry, hooks, status line | Hooks and session transcripts |
| Background process | Yes | Yes | No |
| Tokens | From telemetry | From telemetry | Read from transcripts |
| Cost estimate | Supplied by telemetry | Supplied by telemetry | Calculated from a price table |
| Hook run results | Recorded | Recorded | Mostly lost |
| Matching related records | Database queries | Dashboard builder code | Dashboard builder code |
| 90-day retention | Roll up, then delete rows | Roll up, then delete daily files | Roll up, then delete session files |
| Main risk | Receiver stops | Receiver stops | Transcript format changes or cleanup |

- **Gained:** records are easy to match, such as skill arguments to their run.
- **Given up:** files are simpler to open, search and back up by hand.
- **Why a receiver remains:** telemetry has to be sent somewhere. It is needed for either storage format.

## Backup when the receiver is down

If a hook can't reach the receiver, it writes the skill run to a JSON Lines file (decided 2026-11-27).

```json
{"at":"2026-11-27T22:05:00Z","session_id":"abc123","prompt_id":"p-01","skill_name":"myskill","trigger":"user-slash","args_masked":"fix login"}
```

- **File:** `backup/skill_runs-YYYY-MM-DD.jsonl` inside the project folder, wherever it is, one record per line. The example values are made up.
- **Writers:** the `UserPromptExpansion` hook for typed commands, and an added hook on the `Skill` tool for skills Claude picks.
- **Privacy:** arguments are masked and, if too long, shortened before they are written.
- **Reload:** when the receiver starts, it loads the files into SQLite, skips records already stored and deletes each loaded file. Records are matched on session ID, prompt ID and skill name.
- **Not covered:** tokens and cost, and any case where hooks don't fire. Two runs of one skill in the same prompt may be merged.

## Dashboard views

One HTML page with a date, project and branch filter and four views.

| View | Shows | Question it answers |
| --- | --- | --- |
| Session timeline | Each session's skills, sub-agents, tools and hooks in order, with name, start, end and peak context | What ran, and when? |
| Token and cost trends | Tokens by type and estimated cost by day, model and session, plus limit usage | Where do tokens go? |
| Skill and agent ranking | Runs, trigger, tokens, estimated cost and last used | What do I actually use? |
| Errors and slow steps | Failed tool, hook and API calls, and the longest durations | What broke or dragged? |

Cost is a list-price estimate for comparison, not what your Pro or Max plan bills.

## Privacy, retention and limits

The database stores names, numbers and masked skill arguments, never prompts, responses or other parameter values.

- Values are processed in memory. Skill arguments are masked first. Any longer than 120 characters are stored as `too long: ` followed by the first 100. Other tools keep parameter names only.
- Masking replaces API keys, tokens, passwords, private keys, URL credentials, email addresses and long random-looking strings. Your home folder path becomes `~`.
- Raw error messages are dropped because they can quote values. Only error type and status code are kept.
- Prompt, response and raw API body logging stay off.
- Detail rows are deleted after 90 days, including session records and limit snapshots. Daily totals are kept. They hold no counts of tool calls, errors, hook runs or sub-agent runs.

Known limits:

- **Skill parameters:** masking works by pattern, so an unusual secret or sensitive plain text can slip through.
- **Collector downtime:** telemetry sent while it is not running should be treated as lost, so it starts at login (added in Step 5; until then it is started by hand). Skill runs alone are saved to a backup file.
- **Status line:** user reports say the VS Code chat panel does not run it. Expect no plan limits there, and a session name only if you set one.
- **VS Code hooks:** some users report hooks not firing in the extension, so this is tested first.
- **Parallel sub-agents:** token totals split by agent type; two runs of the same type may not be separable.
- **Long inputs:** telemetry truncates large tool inputs, so some parameter names may be missed.

## Build plan and checks

Build in Python in five steps. Step 2 starts by checking, with a temporary hook, that hooks fire in both VS Code and the terminal. It also checks that telemetry arrives from both.

**Step 0: Planning**

- [x] Interview and decisions
- [x] Spec, diagrams and schema
- [x] Project folder connected; Python 3.12.7 and Claude Code 2.1.330 confirmed
- [x] Draft the [build rubric](evals/rubric.md) and [eval cases](evals/cases.md)
- [x] Approve the rubric and eval cases (you)
- [x] Approve the spec and start the build (you)

**Step 1: Database**

- [x] Write the schema file, `schema.sql`
- [x] Test it with sample rows
- [x] Create the database on your Mac (you)

**Step 2: Receiver**

- [ ] Check with a temporary hook that hooks fire in the terminal and VS Code, then remove it (you run the sessions)
- [ ] Write the receiver for telemetry and hook data
- [ ] Mask skill arguments and drop other parameter values
- [ ] Test with sample data
- [ ] Add telemetry settings and start the receiver
- [ ] Run one test session in the terminal and one in VS Code (you)

**Step 3: Hooks and status line**

- [ ] Session and sub-agent hooks
- [ ] Skill argument hooks, for typed commands and the `Skill` tool
- [ ] Status line script
- [ ] Backup file and reload
- [ ] Check that data arrives from the terminal and VS Code (you)

**Step 4: Dashboard**

- [ ] Session timeline
- [ ] Token and cost trends
- [ ] Skill and agent ranking
- [ ] Errors and slow steps
- [ ] Date, project and branch filters
- [ ] Build on demand (the daily run is added in Step 5)

**Step 5: Retention and install**

- [ ] 90-day roll-up to daily totals
- [ ] Install and uninstall scripts that work on any Mac
- [ ] Start the receiver at login and build the dashboard daily, set up by the install script
- [ ] Run the install script and pass the checks below (you)

Done when all of these pass:

- [ ] A test session with one skill, one sub-agent, one MCP call and one failing command shows all four.
- [ ] Token totals for that session are close to what `/usage` reports, with any gap explained.
- [ ] A fake API key passed to a skill appears nowhere in the database, and a marker passed to another tool does not either.
- [ ] A terminal session and a VS Code session both appear, each with its skill arguments.
- [ ] Claude Code works normally with the collector stopped.
- [ ] With the receiver stopped, a skill run lands in the backup file and appears in the database after a restart.

## Open questions

- [x] Resolved: skill arguments over 120 characters are stored as `too long: ` plus the first 100, not rejected.
- [x] Resolved: rejected tool calls are recorded in `tool_calls`, with no extra table.
