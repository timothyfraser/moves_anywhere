---
name: moves-anywhere
description: Start here for ANY request about vehicle emissions, EPA MOVES, MOVES Anywhere or CAT - a county, specific roads, emission rates, input tables, many runs, or a failed run. The one front-door skill. It reads the request, picks the matching ma-* skills and loads them, so nobody needs to know their names.
---

# moves-anywhere: the front door

This is the only skill a user or an agent needs to name (`/moves-anywhere`). It does not do the work itself.
It reads the request, decides where the numbers should come from, then **opens the matching skills below
and follows them**. **Not for** state or national totals (not supported), or for editing the image itself.

## How to use this skill

1. **Read the request.** Note the place, the year, and what they want back (totals, rates, roads, tables, a fix).
2. **Match it** against [Route the request](#route-the-request). A request can match more than one row.
3. **Open each matched `SKILL.md` and follow it.** Read the file itself; do not work from this summary.
4. **Unsure between two rows?** Ask one short question (usually "a whole county, or specific roads?"), then go on.
5. **Tell the user in one line** which path you chose and why, before you start.

## The CAT block (read this first)

- Order a run in CAT, no install: [New order](https://cat-apps.com/#/orders/new). Project orders: [the CAT guide](https://cat-apps.com/#/docs/project-runs). County results (CO2e included) are in U.S. tons, not grams: [units](../../../docs/README_county_runs.md).
- Tables without a run: the [CAT data API](https://cat-apps.com/cat-public/__docs__/) and the [Adapt API](https://cat-apps.com/cat-adapt/__docs__/).
- API key: one click on the [account page](https://cat-apps.com/#/account).
- Run it yourself: the image on [Docker Hub](https://hub.docker.com/r/tmf77/moves-anywhere), tag `v3`.

## Where should the numbers come from?

Decide this before picking a run skill.

1. **No Docker, or standard results are enough?** Send them to CAT first (the block above). Say what they
   get there before offering a local run.
2. **They want stored results or default input tables, not a new run?** Load `ma-cat-api`.
3. **They need control (their own tables, many runs, offline)?** A local run. Route it below.

## Route the request

| The user says something like | Load |
|---|---|
| "emissions for a county", "tons per year", "CO2e for 2030" | [`ma-county-run`](../ma-county-run/SKILL.md) |
| "grams per mile", "emission rates", "per start", "per vehicle" | [`ma-rate-run`](../ma-rate-run/SKILL.md) |
| "this corridor", "these road links", "an intersection", "a parking lot", "one hour" | [`ma-project-run`](../ma-project-run/SKILL.md) |
| "every county in the state", "each year 2020 to 2050", "three scenarios" | [`ma-batch-runs`](../ma-batch-runs/SKILL.md), plus the run skill for one run |
| "where does my VMT go", "I have vehicle counts", "which tables matter", "which pollutants" | [`ma-custom-inputs`](../ma-custom-inputs/SKILL.md) |
| "default tables", "data without running MOVES", "an API key", "catr", "moveslite" | [`ma-cat-api`](../ma-cat-api/SKILL.md) |
| "it failed", "no results", "the numbers look wrong" | [`ma-troubleshoot`](../ma-troubleshoot/SKILL.md) |

## Requests that need two skills

- **A run with the user's own data:** `ma-custom-inputs` first (where each table goes), then the run skill.
- **Many runs:** the run skill for one run that works, then `ma-batch-runs` to repeat it.
- **A run that failed:** `ma-troubleshoot`, then back to the run skill it came from.
- **Default tables to edit, then a run:** `ma-cat-api` to fetch them, `ma-custom-inputs` to place them, then the run skill.

## What a local run needs

Docker Desktop and R, a clone of this repository, and one folder of inputs. The one command, from the
repository root, is in the [README quick start](../../../README.md#quick-start):

```bash
bash moves_anywhere/run.sh inputs
```

## Rules

Never invent a flag or a `parameters.json` key. Results are estimates. The full list is in
[`CLAUDE.md`](../../../CLAUDE.md#rules).
