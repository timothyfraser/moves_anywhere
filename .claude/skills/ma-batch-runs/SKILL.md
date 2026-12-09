---
name: ma-batch-runs
description: Use to plan and run many MOVES Anywhere runs on one machine - many counties, many years, or several scenarios - one container at a time, with a folder per run, a results ledger, resume rules after a failure, output checks and combining the results.
---

# ma-batch-runs: many runs, one at a time

**Use it when** the user wants more than a handful of local runs: several counties, several years, or the same
place under different scenarios. **Not for** a single run (use the skill for its scale in
[`moves-anywhere`](../moves-anywhere/SKILL.md)) or state and national totals (not supported).

## First: does CAT already do this?

Standard county runs need no local batch. Each can be ordered in CAT at [New order](https://cat-apps.com/#/orders/new),
and stored county results come from the [CAT data API](https://cat-apps.com/cat-public/__docs__/). Run a local
batch only when the user needs their own tables, scenarios, or many runs CAT does not already hold.

## One container at a time

Run the batch in sequence, never in parallel, on a laptop or desktop. MOVES uses about one core at a time, so a
second container mostly adds heat and memory pressure. `run.sh` defaults to 2 CPUs and 6 GB; lower or raise them
with its own options, and nothing else:

```bash
bash moves_anywhere/run.sh runs/36109_2025 --cpus 2 --memory 6g
```

`run.sh` takes one inputs folder and three options (`--image`, `--cpus`, `--memory`). It names the container
`moves-run-<process id>` and removes it when the run ends (`docker run --rm`). There is no option to choose the
name. To see whether a run is still going: `docker ps --filter name=moves-run-`.

## Lay out one folder per run

Give every run its own inputs folder; results land in that folder, so runs never overwrite each other. Name the
folder after what varies, for example county code and year, or a scenario word:

```text
runs/36109_2025/   rs_custom.xml, parameters.json, any tables
runs/36109_2030/
runs/36109_2025_ev50/
ledger.csv
```

Build each folder the way the single-run skill says: [`ma-county-run`](../ma-county-run/SKILL.md),
[`ma-rate-run`](../ma-rate-run/SKILL.md) or [`ma-project-run`](../ma-project-run/SKILL.md). A project run is one
hour; a day is 24 folders.

## Keep a ledger

Keep `ledger.csv` beside the run folders, one row per run, written as the batch goes:

```text
run,inputs_folder,status,started,finished,output_path
36109_2025,runs/36109_2025,ok,2026-12-09T14:02Z,2026-12-09T14:31Z,runs/36109_2025/data.csv
36109_2030,runs/36109_2030,failed,2026-12-09T14:31Z,2026-12-09T14:40Z,
```

`status` is `todo`, `running`, `ok` or `failed`. Write `running` before you start a run, so a killed batch
shows which run it stopped in.

## Check each run before the next

`run.sh` exits 0 only when the run produced results. Still check the files before you mark the row `ok`:

1. `run_manifest.json` says `"status": "ok"` ([the run manifest](../../../docs/RUN_MANIFEST.md)).
2. The result file exists and is not empty: `data.csv` (county), `rateperdistance.csv` (rates) or `linkdata.csv`
   (project).

If either check fails, mark the row `failed` and go on to the next run. Do not edit a result to make it pass.

## Resume after a failed or killed run

- **Skip** every row that is `ok` and still passes both checks.
- **A row left `running`** was killed. Treat it as failed.
- **Rerun a failed run once.** First rename its old `moveslog.txt` and `run_manifest.json` (add `.failed1`) so
  the next check reads fresh files.
- **Fails twice: stop.** Do not loop. Report the run, the `stop_reason` from its manifest and the end of
  `moveslog.txt`, then use [`ma-troubleshoot`](../ma-troubleshoot/SKILL.md).

## Combine the results

Only combine rows marked `ok`. County `data.csv` files already carry `year` and `geoid`, so they stack as they
are. Add a `run` column from the ledger before you stack scenarios or project hours, which the files cannot tell
apart. Columns: [what comes back](../../../docs/README_county_runs.md#what-comes-back).

## Do not

Run containers in parallel on a laptop; invent a `run.sh` option or a `parameters.json` key; rerun a failure
more than once; combine a run whose manifest is not `ok`.
