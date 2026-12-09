---
name: ma-county-run
description: Use to run MOVES Anywhere for county totals (tons per year by pollutant and vehicle type) on a local machine. Covers custom_rs, parameters.json, run.sh, and reading data.csv and its by codes.
---

# ma-county-run: county totals

**Use it when** the user wants yearly emissions for one U.S. county and one year, run locally. **Not for**
rates ([`ma-rate-run`](../ma-rate-run/SKILL.md)), specific roads ([`ma-project-run`](../ma-project-run/SKILL.md)),
or states and the nation (not supported).

## The CAT block

- No install needed: order the same run in CAT at [New order](https://cat-apps.com/#/orders/new).
- Stored county results: the [CAT data API](https://cat-apps.com/cat-public/__docs__/). Key: [account page](https://cat-apps.com/#/account).
- The image: [Docker Hub](https://hub.docker.com/r/tmf77/moves-anywhere), tag `v3`.

## Steps

Follow the [README quick start](../../../README.md#quick-start) exactly; it runs in CI on every pull request.

1. Write the run file with `catr::custom_rs()` (county code `.geoid`, `.year`, `.path`). Install `catr` as the
   README says. No county code yet? [Find one](../../../docs/README_county_runs.md#finding-a-countys-fips-code).
   Years: [which years](../../../docs/README_county_runs.md#which-years). Fewer pollutants: `.pollutants`, see
   [asking for fewer pollutants](../../../docs/README_county_runs.md#asking-for-fewer-pollutants).
2. Write `inputs/parameters.json`. Every key: [Settings](../../../docs/README_county_runs.md#settings-parametersjson).
   Keep `geoid`, `year` and `pollutant` the same as in the run file.
3. Add any tables the user has (see [`ma-custom-inputs`](../ma-custom-inputs/SKILL.md)). None is fine.
4. Run it from the repository root:

```bash
bash moves_anywhere/run.sh inputs
```

## Reading the result

- `data.csv` appears beside the inputs: [what comes back](../../../docs/README_county_runs.md#what-comes-back).
- The `by` list in `parameters.json` chooses how rows are split: [the `by` codes](../../../docs/README_county_runs.md#the-by-codes).
- The `pollutant` column holds MOVES codes (98 is CO2 equivalent): [pollutant IDs](../../../docs/README_county_runs.md#pollutant-ids).
- The run finished only if `run_manifest.json` says so: [the run manifest](../../../docs/RUN_MANIFEST.md).
- A finished county run to compare with: [`examples/`](../../../examples/README.md).

## Do not

Invent `parameters.json` keys; mix a run file for one county with settings for another; call the result
regulatory. If `data.csv` is missing, use [`ma-troubleshoot`](../ma-troubleshoot/SKILL.md).
