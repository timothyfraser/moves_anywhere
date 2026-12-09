# Example: county tompkins ny 2025

> **These are examples.** The input tables are approximations produced by CAT (https://cat-apps.com) with MOVES Anywhere `v3.2.0` on the date shown. They are not local data and not for regulatory use. Replace them with your own.

County totals for Tompkins County, New York, in 2025. You give a run file and a parameters file; everything else is filled in.

Back to the [examples index](../README.md). What the tables are: [replication kit](../../docs/REPLICATION_KIT.md).

## About this run

- Level: county totals.
- Date it ran: 2026-12-06.
- Image: `tmf77/moves-anywhere:v3.2.0`, digest `sha256:3509df74aafd5164cfe3ac2afdf2f3f0c07c34c320f35ad9dc3ccbfe120d20c9`.
- MOVES time: 164 s.
- What you give: `parameters.json`, `rs_custom.xml`.

## Run it

```
cp -r examples/county_tompkins_ny_2025/inputs my_run
bash moves_anywhere/run.sh my_run
```

## Tables in `tables/`

Each file is a table MOVES loaded in this run. The last column says whether a copy placed in your inputs folder changes the result in 3.2.0; see [`docs/input_tables.csv`](../../docs/input_tables.csv).

| File | Rows | Used if you copy it into your inputs (3.2.0) |
|---|---|---|
| `avft.csv` | 6327 | yes |
| `avgspeeddistribution.csv` | 39936 | yes |
| `county.csv` | 1 | no |
| `dayvmtfraction.csv` | 1248 | yes |
| `fuelformulation.csv` | 22 | yes |
| `fuelsupply.csv` | 60 | yes |
| `fuelusagefraction.csv` | 7 | yes |
| `hotellingactivitydistribution.csv` | 36 | yes |
| `hourvmtfraction.csv` | 2496 | yes |
| `idleregion.csv` | 1 | no |
| `imcoverage.csv` | 54 | yes |
| `monthvmtfraction.csv` | 156 | yes |
| `regioncounty.csv` | 2 | no |
| `roadtypedistribution.csv` | 65 | yes |
| `sourcetypeagedistribution.csv` | 533 | yes |
| `sourcetypeyear.csv` | 13 | yes |
| `sourcetypeyearvmt.csv` | 13 | yes |
| `startshourfraction.csv` | 624 | no |
| `startsperdaypervehicle.csv` | 26 | no |
| `state.csv` | 53 | no |
| `year.csv` | 1 | no |
| `zone.csv` | 1 | no |
| `zonemonthhour.csv` | 288 | yes |
| `zoneroadtype.csv` | 4 | no |

To start from this example, copy a table marked yes from `tables/` into your inputs folder and edit it. Leave the rest out and they are filled in the same way again.

## Expected results

`expected/` holds the results and `sums.csv`, one row per file and key, so you can check a rerun. `expected/manifest.json` is the run manifest, documented in [`docs/RUN_MANIFEST.md`](../../docs/RUN_MANIFEST.md).
