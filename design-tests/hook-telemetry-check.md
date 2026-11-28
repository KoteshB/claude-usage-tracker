## Temporary hook check

**Goal:** find out whether hooks fire in both the terminal and VS Code. It also shows whether they supply the prompt ID and sub-agent ID needed to match records.

**`~/.claude/settings.json` stays unchanged.** I found no `hooks` entry in it, and the project has no settings files. I'd put the hooks in `.claude/settings.local.json`, which applies to this project and is ignored by Git. This doesn't test hooks set for all projects.

### Files I'd create

| File | Purpose |
| --- | --- |
| `.claude/settings.local.json` | Turns on the temporary hooks |
| `output/hook-check/hook_check.py` | Records what each hook receives; ignored by Git |
| `.claude/skills/hook-check/SKILL.md` | A made-up skill that only replies "OK"; Git can see it, so don't commit it |

I'd also set Step 2 in `README.md` to "In progress".

### Hooks

| Event | What it checks |
| --- | --- |
| `SessionStart`, `SessionEnd` | Session start and end |
| `UserPromptExpansion` | A skill you type |
| `PreToolUse`, `PostToolUse` (`Skill` only) | A skill Claude picks |
| `SubagentStart`, `SubagentStop` | A sub-agent run |

Each entry would look like this:

```json
{"type": "command",
 "command": "python3.12 \"$CLAUDE_PROJECT_DIR/output/hook-check/hook_check.py\"",
 "async": true}
```

According to the [hooks docs](https://code.claude.com/docs/en/hooks), Claude doesn't wait for an `async` hook, and the hook can't block an action. The docs also say its time limit isn't enforced, so the script will only read its input, add one line to a file and exit. It will print nothing.

`SessionStart` would also get a second `async` hook that writes only the time, without Python. If that one records but the Python one doesn't, hooks are firing and the problem is in the Python hook. For example, VS Code might not find `python3.12`.

### What gets recorded
These go in files under `output/hook-check/`:
- **Recorded:** time, event name, input **field names**, session ID, prompt ID, sub-agent ID and type, and tool name. It also records `CLAUDE_CODE_ENTRYPOINT`, if set, which may identify the client. I haven't confirmed that.
- **Never recorded:** prompts, skill arguments, tool inputs or outputs, responses, folder paths or transcript paths.

The hooks receive some of that private content, but the script won't save or send it.

### Step-by-step Action Plan

Follow the steps in order. **Claude** means the AI, and **You** means the human. Elsewhere in this document, "I" means Claude.

- **Main chat:** the Claude Code chat in VS Code where we're planning this work. Keep it open, and send all your updates there.
- **Test session:** a new session used only for testing. There is one in the terminal and later one in VS Code. These are real Claude sessions, so they count towards your plan usage.

| Step | Who | Action |
| --- | --- | --- |
| 1 | You | In the main chat, approve creating the temporary hooks. |
| 2 | Claude | Create the script `output/hook-check/hook_check.py`. |
| 3 | Claude | Create the test skill `.claude/skills/hook-check/SKILL.md`. |
| 4 | Claude | Turn on the hooks in `.claude/settings.local.json`. |
| 5 | Claude | Set Step 2 in `README.md` to "In progress", then tell you the terminal test is ready. |
| 6 | You | Open a new terminal window and go to the project folder. |
| 7 | You | Type `claude` to start the terminal test session. If asked whether you trust the folder, accept. The hooks won't run otherwise. |
| 8 | You | In the terminal test session, type `/hook-check alpha beta` and wait for the reply. |
| 9 | You | In the same session, ask: `Use the hook-check skill.` Wait for the reply. This tests Claude choosing the skill, although your request names it. |
| 10 | You | In the same session, ask: `Use an Explore subagent to count the files in evals/.` Wait for the reply. |
| 11 | You | Type `/exit` to end the terminal test session. |
| 12 | You | In the main chat, say: `Terminal test done.` |
| 13 | Claude | Check the terminal records and show you which events arrived. Then tell you whether to continue with the VS Code test. |
| 14 | You | In VS Code, with the project folder open, start a new Claude Code chat. This is the VS Code test session. |
| 15 | You | In the VS Code test session, type `/hook-check alpha beta` and wait for the reply. |
| 16 | You | In the same session, ask: `Use the hook-check skill.` Wait for the reply. |
| 17 | You | In the same session, ask: `Use an Explore subagent to count the files in evals/.` Wait for the reply. |
| 18 | You | Close only the VS Code test chat. Keep the main chat open. |
| 19 | You | In the main chat, say: `VS Code test done.` |
| 20 | Claude | Check the VS Code records and show you the results for both the terminal and VS Code. Report any missing events. |
| 21 | You | Review the results. If anything is missing, agree the next action with Claude. Otherwise, approve cleanup. |
| 22 | Claude | After you approve cleanup, remove the temporary hooks from `.claude/settings.local.json` **first**. Claude Code can also save permissions in this file, so remove only the temporary additions. Delete the file only if nothing else is in it. |
| 23 | Claude | Remove the temporary script and test skill. |
| 24 | Claude | If both the terminal and VS Code have been checked and cleanup is done, tick the hook check task in `spec.md`. Report the outcome and stop for your review. |

The main chat may also pick up the temporary hooks, because the docs say settings edits are normally loaded automatically. Claude will separate its records by session ID.

### Reading the results
I'll show you which events arrived from each client. **A missing event won't automatically mean hooks don't work.** For example, closing a VS Code chat might not trigger `SessionEnd`, or its `async` hook might not finish. I'd report that and agree what to do next.

## Results so far

Recorded Nov 27, 2026, with Claude Code 2.1.330 in the terminal. The VS Code test records weren't checked for a version. All steps (1–24) are complete, and the temporary hooks have been removed.

### Setup (steps 1–5)

| Step | Result |
| --- | --- |
| 1 | Creating the temporary hooks was approved |
| 2 | Created `output/hook-check/hook_check.py` |
| 3 | Created the test skill `.claude/skills/hook-check/SKILL.md` |
| 4 | Turned on the hooks in `.claude/settings.local.json`; `~/.claude/settings.json` was not changed |
| 5 | Set Step 2 in `README.md` to "In progress" |

Checks made before the terminal test:

- **Script, using made-up input:** the private test marker was not saved. Good input, bad input and a log that couldn't be written all gave exit code 0 with no output.
- **Lint:** Ruff first reported 3 issues because the script caught every exception. After the script was changed to name the expected exceptions, Ruff reported no errors.
- **Hook settings:** the JSON was valid, and all hooks were `async`. Both distinct commands ran successfully by hand on a temporary copy.
- **Git:** it ignores the settings file and script. It can see the test skill, so don't commit that.

### Terminal test (steps 6–13)

**Passed: all 7 hook event types arrived.** No error log was found. These records had `CLAUDE_CODE_ENTRYPOINT` set to `cli`.

| Action | Events recorded | Result |
| --- | --- | --- |
| Steps 6–7: started the session | `SessionStart` | Arrived, and the time-only hook ran too. The Python record had no prompt ID, which is expected before the first input. |
| Step 8: typed `/hook-check alpha beta` | `UserPromptExpansion` | Arrived with a prompt ID and a `command_args` field |
| Step 9: asked Claude to use the skill | `PreToolUse`, `PostToolUse` for `Skill` | Both had the same prompt ID |
| Step 10: asked for an Explore subagent | `SubagentStart`, `SubagentStop` | Both had type `Explore`, with matching sub-agent and prompt IDs |
| Step 11: typed `/exit` | `SessionEnd` | Arrived, even though the hook is `async` |

The records don't save skill names, so the events for steps 8 and 9 were matched by their order and type.

### VS Code test (steps 14–20)

**Passed: all 7 hook event types arrived.** No error log was found. These records had `CLAUDE_CODE_ENTRYPOINT` set to `claude-vscode`. The main chat has the same value, so its records were separated from the test chat by session ID.

| Action | Events recorded | Result |
| --- | --- | --- |
| Step 14: started a new chat | `SessionStart` | Arrived, and the time-only hook ran too. The Python record had no prompt ID. |
| Step 15: typed `/hook-check alpha beta` | `UserPromptExpansion` | Arrived with a prompt ID and a `command_args` field |
| Step 16: asked Claude to use the skill | `PreToolUse`, `PostToolUse` for `Skill` | Both had the same prompt ID |
| Step 17: asked for an Explore subagent | `SubagentStart`, `SubagentStop` | Both had type `Explore`, with matching sub-agent and prompt IDs |
| Step 18: closed the test chat | `SessionEnd` | Arrived, even though the hook is `async` |

For step 19, the test was reported as done in the main chat. For step 20, the results for both tests were shown there.

As in the terminal test, events were matched to actions by their order and type.

### Both clients compared

| Event | Terminal | VS Code |
| --- | --- | --- |
| `SessionStart` | Arrived | Arrived |
| `UserPromptExpansion` | Arrived | Arrived |
| `PreToolUse` for `Skill` | Arrived | Arrived |
| `PostToolUse` for `Skill` | Arrived | Arrived |
| `SubagentStart` (`Explore`) | Arrived | Arrived |
| `SubagentStop` (`Explore`) | Arrived | Arrived |
| `SessionEnd` | Arrived | Arrived |
| Extra `SubagentStop` events with an empty type | 4 | 3 |
| `model` field in `SessionStart` | Present | Absent |

### How steps 8 and 9 differ

Both load the skill, but in different ways.

| | Step 8: you type `/hook-check` | Step 9: you ask in plain words |
| --- | --- | --- |
| Who chooses the skill | You | Claude |
| How it loads | Claude Code expands the command into the skill's instructions before Claude responds | Claude calls the `Skill` tool to load the instructions |
| What the terminal showed | The reply "OK", with no `Skill(...)` line | `Skill(hook-check)`, because Claude used a tool |
| Hooks recorded | `UserPromptExpansion`, with no `Skill` tool events for that prompt | `PreToolUse` and `PostToolUse` for `Skill` |

A tracker that only watched the `Skill` tool could miss typed commands. This is why the spec captures skills in two ways.

### Findings and limits

- **Extra `SubagentStop` events:** the terminal test session had 4 and the VS Code test session had 3, each with an empty type and no matching `SubagentStart`. The cause is unknown. The main chat also produced them. Sub-agent tracking must leave them out of requested runs.
- **Telling clients apart:** `CLAUDE_CODE_ENTRYPOINT` was `cli` in the terminal and `claude-vscode` in VS Code. No documentation saying this setting can be relied on has been found or checked.
- **Model:** `SessionStart` included a `model` field in the terminal but not in VS Code, so the receiver shouldn't depend on getting the model from this hook.
- **Session end:** it arrived in one run per client. That doesn't guarantee that an `async` hook will finish every time a session closes, especially if VS Code or the terminal closes unexpectedly.
- **Project hooks only:** hooks set in `~/.claude/settings.json` for all projects have not been tested.
- **Record matching:** the tests don't yet show that the prompt ID or sub-agent ID matches telemetry.
- **Not yet tested:** anything involving telemetry.

### Cleanup (steps 21–24)

| Step | Result |
| --- | --- |
| 21 | Cleanup was approved |
| 22 | Removed the hooks first by deleting `.claude/settings.local.json`. Before removal, it matched the copy under Reference Script and contained only the temporary hooks. |
| 23 | Removed `output/hook-check/hook_check.py` and `.claude/skills/hook-check/SKILL.md`, then the empty `.claude/` folders created for the test |
| 24 | Ticked the hook check task in `spec.md` after both clients had been checked and cleanup was done. Step 2 stays "In progress" in `README.md`. |

Checks after cleanup:

- **Removal:** the `.claude/` folder was gone.
- **Earlier tests and lint:** all 4 P8 tests passed, and `ruff check` reported no errors.
- **User settings:** `~/.claude/settings.json` was not edited.
- **Test records:** `records.jsonl` and `started.log` remain in `output/hook-check/`, which Git ignores.
- **Not tested:** no new terminal or VS Code sessions were started after cleanup. There was no separate check that already-open chats had stopped trying to run the hooks.

## Reference Script

Copies of the temporary hook settings, script and test skill used for these tests. They are kept for reference and have no effect from this document.

### `.claude/settings.local.json`

```json
{
  "hooks": {
    "SessionStart": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "python3.12 \"$CLAUDE_PROJECT_DIR/output/hook-check/hook_check.py\"",
            "async": true
          },
          {
            "type": "command",
            "command": "/bin/date -u +%Y-%m-%dT%H:%M:%SZ >> \"$CLAUDE_PROJECT_DIR/output/hook-check/started.log\"",
            "async": true
          }
        ]
      }
    ],
    "SessionEnd": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "python3.12 \"$CLAUDE_PROJECT_DIR/output/hook-check/hook_check.py\"",
            "async": true
          }
        ]
      }
    ],
    "UserPromptExpansion": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "python3.12 \"$CLAUDE_PROJECT_DIR/output/hook-check/hook_check.py\"",
            "async": true
          }
        ]
      }
    ],
    "PreToolUse": [
      {
        "matcher": "Skill",
        "hooks": [
          {
            "type": "command",
            "command": "python3.12 \"$CLAUDE_PROJECT_DIR/output/hook-check/hook_check.py\"",
            "async": true
          }
        ]
      }
    ],
    "PostToolUse": [
      {
        "matcher": "Skill",
        "hooks": [
          {
            "type": "command",
            "command": "python3.12 \"$CLAUDE_PROJECT_DIR/output/hook-check/hook_check.py\"",
            "async": true
          }
        ]
      }
    ],
    "SubagentStart": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "python3.12 \"$CLAUDE_PROJECT_DIR/output/hook-check/hook_check.py\"",
            "async": true
          }
        ]
      }
    ],
    "SubagentStop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "python3.12 \"$CLAUDE_PROJECT_DIR/output/hook-check/hook_check.py\"",
            "async": true
          }
        ]
      }
    ]
  }
}
```

### `output/hook-check/hook_check.py`

```python
"""Temporary hook check: record which hooks fire. Delete after the check.

Saves only the values listed in SAVED, the time, input field names and
CLAUDE_CODE_ENTRYPOINT. Prints nothing, and exits 0 on bad input or a failed write.
"""

import contextlib
import json
import os
import sys
from datetime import UTC, datetime
from pathlib import Path

FOLDER = Path(__file__).resolve().parent
SAVED = (
    "hook_event_name",
    "session_id",
    "prompt_id",
    "agent_id",
    "agent_type",
    "tool_name",
)


def append(file_name, record):
    with open(FOLDER / file_name, "a", encoding="utf-8") as out:
        out.write(json.dumps(record) + "\n")


def main():
    now = datetime.now(UTC).isoformat(timespec="seconds")
    try:
        data = json.load(sys.stdin)
        record = {"at": now}
        record.update({name: data.get(name) for name in SAVED})
        record["field_names"] = sorted(data)
        record["entrypoint"] = os.environ.get("CLAUDE_CODE_ENTRYPOINT", "not set")
        append("records.jsonl", record)
    except (AttributeError, OSError, TypeError, ValueError) as error:
        # Only the error type: a message could quote private input.
        append("errors.jsonl", {"at": now, "error_type": type(error).__name__})


if __name__ == "__main__":
    # If even the error log cannot be written, stay silent.
    with contextlib.suppress(OSError):
        main()
```

### `.claude/skills/hook-check/SKILL.md`

```markdown
---
name: hook-check
description: Temporary test skill for checking that hooks fire. Use only when asked to use the hook-check skill.
---

This is a temporary test skill. Reply with only the word OK. Do not use any tools or change any files.
```
