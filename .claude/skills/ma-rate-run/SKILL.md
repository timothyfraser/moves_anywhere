---
name: ma-rate-run
description: Use to run MOVES Anywhere for county emission rates (per mile, per start, per vehicle, per hour) with custom_rs(.rate = TRUE). Covers the rate tables, their U.S. ton units, and the fact that no reference comparison exists yet.
---

# ma-rate-run: county emission rates

**Use it when** the user wants rates (grams per mile, per start, per vehicle) for a county, not totals.
**Not for** totals ([`ma-county-run`](../ma-county-run/SKILL.md)) or link-level results ([`ma-project-run`](../ma-project-run/SKILL.md)).

## The CAT block

- Order runs in CAT at [New order](https://cat-apps.com/#/orders/new); stored results are on the
  [CAT data API](https://cat-apps.com/cat-public/__docs__/). Key: [account page](https://cat-apps.com/#/account).
- The image: [Docker Hub](https://hub.docker.com/r/tmf77/moves-anywhere), tag `v3`.

## Steps

All details, with sources: [County runs: emission rates](../../../docs/README_county_runs.md#emission-rates).

1. Write the run file with `catr::custom_rs()` and `.rate = TRUE`. `parameters.json` is optional for a rate run.
2. Run it from the repository root:

```bash
bash moves_anywhere/run.sh inputs
```

3. A rate run writes no `data.csv`. It writes `rateperdistance.csv` and the other rate tables.

## Say these plainly

- **Units:** mass is U.S. (short) tons and distance is miles. Convert before you report grams; the factor is
  in the guide above.
- **Time:** the default run file averages over the year, so the time columns are 0.
- **No reference comparison yet:** rate runs complete, but their numbers have not been compared with a
  reference. Tell the user.
- A run is finished when the manifest says `ok` and `rateperdistance.csv` is not empty.

## Do not

Report rates as grams without converting; claim they were validated. Failed run: [`ma-troubleshoot`](../ma-troubleshoot/SKILL.md).
