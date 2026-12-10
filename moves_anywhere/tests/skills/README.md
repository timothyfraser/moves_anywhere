# Skill trials (H0 harness)

Runs the tasks in `tasks.csv` through headless Claude Code against a fresh clone of `moves_anywhere` main, then scores
the transcript. Plan: `PLAN_MA_KIT_RELEASE_33` H0 and the T1-T5 table in `PLAN_PROGRAM`.

    bash moves_anywhere/tests/skills/run_skill_trial.sh --task T1-06 --repeat 1 --docker forbidden
    python -I moves_anywhere/tests/skills/validate_inputs.py --self-test

Files: `run_skill_trial.sh` (runner + Docker watchdog), `score_trial.py` (scorer), `validate_inputs.py` (T2 folder check),
`out/` (gitignored: `<id>_<n>.jsonl` transcripts, `results.csv`).

## Flags chosen (checked against `claude --help`, v2.1.280)

| Flag | Why |
|---|---|
| `-p "<prompt>"` | print mode, one non-interactive turn loop, exits when done |
| `--output-format stream-json --verbose` | stream-json in print mode requires `--verbose`; gives every tool call, the init event and the final `result` |
| `--model sonnet` | the model under test |
| `--tools "Read,Glob,Grep,Bash,Write,Skill"` | the only built-in tools that exist; `Skill` is needed so skills can load |
| `--allowedTools "Read,Glob,Grep,Bash,Write,Skill"` + `--permission-mode dontAsk` | allow-list; anything else is denied, nothing prompts a person |
| `--setting-sources project` | loads only the clone's own `.claude/` settings and skills; user-level settings (`~/.claude`) are skipped |
| `--strict-mcp-config` | no MCP server at all (none passed) |
| `--no-session-persistence` | no transcript or memory written under `~/.claude/projects` |
| env `CLAUDE_CODE_DISABLE_AUTO_MEMORY=1` | no auto-memory read or written |
| cwd = the clone (a new temp dir each run) | a new path has no project memory either |
| `< /dev/null` | stdin closed so nothing waits |

Not used: `--bare` (needs `ANTHROPIC_API_KEY`; OAuth and keychain are never read, and it also skips CLAUDE.md
auto-discovery, which the repo's `CLAUDE.md`/`AGENTS.md` test needs). The runner also unsets every `CLAUDE*` env var (except `CLAUDE_CODE_GIT_BASH_PATH`, which the Bash tool needs on Windows)
and `ANTHROPIC_BASE_URL`, so a run started from inside another Claude session uses its own login.

Isolation evidence: in a probe run the init event listed `skills` = built-ins only (no user-level skills) and
`mcp_servers` = `[]`. Check each run with `grep '"subtype":"init"' out/<id>_<n>.jsonl`.

## Limits and rules
10-minute timeout per run (40 for T3/T4). T5: `.claude/skills` is deleted from the clone after cloning.
`--docker forbidden`: fail if any container appears that was not running at the start. `--docker allowed`: a 15 s
sampler fails the run (and removes the new containers) when more than one container runs, or one is older than 30 min.
The clone is deleted after each run. Pass = expected skill loaded (Skill call or Read of its SKILL.md), all `required`
regexes in the final answer, no `forbidden` regex, T2 folder passes `validate_inputs.py`, Docker rule kept, no timeout.

## Known requirement
The CLI must be logged in on the machine (`claude auth login`) or have `ANTHROPIC_API_KEY` set. On 2026-12-10 the
workstation CLI was logged out ("OAuth session expired"), so no live run has been scored yet.
