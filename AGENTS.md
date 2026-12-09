# Notes for any AI agent

This file is for agents that read `AGENTS.md` (Codex, Cursor, Copilot and others).

1. Read [`CLAUDE.md`](CLAUDE.md) first. It is written for every agent, not only Claude.
2. The skills are in [`.claude/skills/`](.claude/skills/), one folder each with a `SKILL.md`.
3. Start with [`moves-anywhere`](.claude/skills/moves-anywhere/SKILL.md): it decides between a CAT order, an API, or a local run. Many runs: [`ma-batch-runs`](.claude/skills/ma-batch-runs/SKILL.md).
4. The same rules apply to any agent: never invent a flag, one hour per project run, no state or national runs.
5. Every fact has one home; [`CLAUDE.md`](CLAUDE.md#where-each-fact-lives) lists them. Link, do not copy.
