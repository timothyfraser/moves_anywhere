# Notes for any AI agent

This file is for agents that read `AGENTS.md` (Codex, Cursor, Copilot and others).

1. Read [`CLAUDE.md`](CLAUDE.md) first. It is written for every agent, not only Claude.
2. The skills are in [`.claude/skills/`](.claude/skills/), one folder each with a `SKILL.md`.
3. Load one skill, [`moves-anywhere`](.claude/skills/moves-anywhere/SKILL.md), for every request. It is the front door: it reads the request and tells you which of the other seven to open. Do not pick among them yourself.
4. The same rules apply to any agent: never invent a flag, one hour per project run, no state or national runs.
5. Every fact has one home; [`CLAUDE.md`](CLAUDE.md#where-each-fact-lives) lists them. Link, do not copy.
