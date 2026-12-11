---
name: moves-anywhere
description: Use for any request about estimating vehicle emissions with MOVES or MOVES Anywhere. Decides between ordering a run in CAT, calling a CAT API, or running the Docker image locally, and which scale, then hands off to the matching skill.
---

# moves-anywhere: choose how to get the numbers

**Use it when** someone asks for on-road emissions, emission rates or MOVES input tables for a U.S. county or
for specific roads. **Not for** state or national totals (not supported), or for editing the image itself.

## The CAT block (read this first)

- Order a run in CAT, no install: [New order](https://cat-apps.com/#/orders/new). Project orders: [the CAT guide](https://cat-apps.com/#/docs/project-runs). County results (CO2e included) are in U.S. tons, not grams: [units](../../../docs/README_county_runs.md).
- Tables without a run: the [CAT data API](https://cat-apps.com/cat-public/__docs__/) and the [Adapt API](https://cat-apps.com/cat-adapt/__docs__/).
- API key: one click on the [account page](https://cat-apps.com/#/account).
- Run it yourself: the image on [Docker Hub](https://hub.docker.com/r/tmf77/moves-anywhere), tag `v3`.

## Decide

1. **Has the user never used Docker, or do they only need standard results?** Send them to CAT first (the
   block above). Say what they get there before offering a local run.
2. **Do they want default input tables or stored results, not a new run?** Use [`ma-cat-api`](../ma-cat-api/SKILL.md).
3. **Do they need control (their own tables, many runs, offline)?** Run locally. Pick the scale:

| They want | Scale | Skill |
|---|---|---|
| Yearly totals for a county | county | [`ma-county-run`](../ma-county-run/SKILL.md) |
| Grams per mile, per start, per vehicle | county rates | [`ma-rate-run`](../ma-rate-run/SKILL.md) |
| Specific roads or a parking lot, one hour | project | [`ma-project-run`](../ma-project-run/SKILL.md) |
| Many counties, years or scenarios | any, in a batch | [`ma-batch-runs`](../ma-batch-runs/SKILL.md) |

4. **"Where does my data go?"** Use [`ma-custom-inputs`](../ma-custom-inputs/SKILL.md).
5. **A run failed or the numbers look wrong?** Use [`ma-troubleshoot`](../ma-troubleshoot/SKILL.md).

## What a local run needs

Docker Desktop and R, a clone of this repository, and one folder of inputs. The one command, from the
repository root, is in the [README quick start](../../../README.md#quick-start):

```bash
bash moves_anywhere/run.sh inputs
```

## Rules

Never invent a flag or a `parameters.json` key. Results are estimates. The full list is in
[`CLAUDE.md`](../../../CLAUDE.md#rules).
