# Eval cases

Used by [rubric.md](rubric.md). Status: approved, not yet automated.

**Type:** Auto is checked by a script with sample data. Manual needs a real Mac session.
**Step:** the build step from which the case applies. Rerun earlier cases after each later step.

Use only made-up secrets. Test code should assemble them while running, so that no key-like text is committed.

## Privacy

| ID | Step | Type | Input | Expected result |
| --- | --- | --- | --- | --- |
| P1 | 2 | Auto | Skill argument with a fake API key | Key is masked |
| P2 | 2 | Auto | Long argument with a secret crossing character 100 | Masked first, then shortened; no part of the secret remains |
| P3 | 2 | Auto | Fake password, token, private key, URL credentials, email address and long random string | Each is masked |
| P4 | 2 | Auto | Argument containing the home folder path | Path is shown as `~` |
| P5 | 2 | Auto | Marker text as a value for a non-skill tool | Parameter name stored, value absent |
| P6 | 2 | Auto | Error whose message contains a marker | Only error type or status code stored |
| P7 | 2 | Auto | Events carrying prompt and response text | Neither is stored |
| P8 | 1 | Auto | Arguments of 120 and 121 characters | 120 unchanged; 121 becomes `too long: ` plus the first 100 |

## Capture

| ID | Step | Type | Input | Expected result |
| --- | --- | --- | --- | --- |
| C1 | 3 | Auto | Typed `/myskill fix login` | One `skill_runs` row with the masked argument |
| C2 | 2 | Auto | Claude picks a skill itself | One `skill_runs` row with arguments from `tool_result` |
| C3 | 2 | Auto | Rejected tool call | One row, `decision = reject`; success, error type and duration empty |
| C4 | 2 | Auto | Approved tool call that fails | One row, `success = 0`, with an error type |
| C5 | 2 | Auto | MCP call | Server, tool and parameter names stored |
| C6 | 3 | Auto | Sub-agent run | One `subagent_runs` row with type, start and end |
| C7 | 2 | Auto | Hook run and API error | One row each in `hook_runs` and `api_errors` |
| C8 | 3 | Manual | One terminal and one VS Code session | Both appear, each with skill arguments |

## Accuracy

| ID | Step | Type | Input | Expected result |
| --- | --- | --- | --- | --- |
| A1 | 2 | Auto | Sample requests with known token counts | Stored sums match exactly |
| A2 | 2 | Auto | Request with input and cache tokens | Context size = input + cache read + cache write |
| A3 | 2 | Manual | Real session | Total tokens within 5% of `/usage` |

## Resilience

| ID | Step | Type | Input | Expected result |
| --- | --- | --- | --- | --- |
| R1 | 3 | Auto | Skill run with the receiver stopped | Masked record in the backup file |
| R2 | 3 | Auto | Same backup record loaded twice | One database row; loaded file deleted |
| R3 | 2 | Auto | Malformed and unknown events | Receiver keeps running |
| R4 | 3 | Auto | Hook data and telemetry in either order | Same final records |
| R5 | 3 | Manual | Receiver stopped during normal work | Claude Code behaves normally |

## Dashboard, retention and setup

| ID | Step | Type | Input | Expected result |
| --- | --- | --- | --- | --- |
| D1 | 4 | Manual | Sample data | Each view's question in the spec is answered in under a minute |
| D2 | 4 | Auto | Date, project and branch filters | Only matching records counted |
| D3 | 4 | Auto | Rejected calls in the data | Left out of success rates |
| T1 | 5 | Auto | Records older than 90 days | Detail deleted; daily totals unchanged |
| I1 | 5 | Manual | Second Mac, following only the README | Setup succeeds |
| I2 | 5 | Manual | Install, then uninstall | Your earlier settings are restored |
