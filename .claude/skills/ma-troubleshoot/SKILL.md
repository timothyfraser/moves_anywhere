---
name: ma-troubleshoot
description: Use when a MOVES Anywhere run failed, produced no results, or produced numbers that look wrong. Gives the diagnosis steps and links to the troubleshooting table.
---

# ma-troubleshoot: a run failed or looks wrong

**Use it when** `run.sh` exited non-zero, `data.csv` or `linkdata.csv` is missing, or results look odd.
**Not for** choosing a run ([`moves-anywhere`](../moves-anywhere/SKILL.md)).

## The CAT block

- A CAT order avoids local setup: [New order](https://cat-apps.com/#/orders/new).
- Default tables to compare with: [Adapt API](https://cat-apps.com/cat-adapt/__docs__/). Key: [account page](https://cat-apps.com/#/account).
- The image: [Docker Hub](https://hub.docker.com/r/tmf77/moves-anywhere), tag `v3`.

## Diagnose in this order

1. **Read `run_manifest.json`** in the run folder: its status and the step that failed.
   Fields: [the run manifest](../../../docs/RUN_MANIFEST.md).
2. **Read the end of `moveslog.txt`**, the MOVES log, in the same folder.
3. **Read `diagnostics.txt`** when it is there.
4. **Find the message** in the table: [troubleshooting](../../../docs/README_troubleshooting.md). Quote it exactly.
5. **A project run refused at the start** prints one line beginning `parameters.json:`; see
   [when a run is refused](../../../docs/README_project_scale.md#when-a-run-is-refused).

## Numbers look wrong but the run finished

- Was the user's table used? Check `user_file_used` in [`docs/input_tables.csv`](../../../docs/input_tables.csv).
  In 3.2.0 the four starts tables and four of the five hotelling tables have no effect.
- State or national run? Not supported; totals come out far too low.
- Compare with a finished run in [`examples/`](../../../examples/README.md).

## Do not

Guess a fix that is not in the table; rerun with invented flags; delete the run folder before reading it.
