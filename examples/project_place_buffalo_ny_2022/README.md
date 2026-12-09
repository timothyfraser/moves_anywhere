# Example: project place buffalo ny 2022

> **These are examples.** The input tables are approximations produced by CAT (https://cat-apps.com) with MOVES Anywhere `v3.2.0` on the date shown. They are not local data and not for regulatory use. Replace them with your own.

A project-scale run built for a place in Buffalo, New York, in 2022. The link builder made 27 links; link_sources.csv says where each number came from.

Back to the [examples index](../README.md). What the tables are: [replication kit](../../docs/REPLICATION_KIT.md).

## About this run

- Level: project scale.
- Date it ran: 2026-11-21.
- Image: `tmf77/moves-anywhere:v3.2.0`, digest `sha256:3509df74aafd5164cfe3ac2afdf2f3f0c07c34c320f35ad9dc3ccbfe120d20c9`.
- MOVES time: 1809 s.
- What you give: `parameters.json`, `rs_custom.xml`.

## Run it

```
cp -r examples/project_place_buffalo_ny_2022/inputs my_run
bash moves_anywhere/run.sh my_run
```

This run builds its links from federal data, so it needs internet and about 30 minutes. The built links are in `tables/` (`link.csv`, `link_sources.csv`, `linksourcetypehour.csv`); copy them into your inputs folder to use them as your own links without the build.

## Tables in `tables/`

Each file is a table MOVES loaded in this run. The last column says whether a copy placed in your inputs folder changes the result in 3.2.0; see [`docs/input_tables.csv`](../../docs/input_tables.csv).

| File | Rows | Used if you copy it into your inputs (3.2.0) |
|---|---|---|
| `avft.csv` | 6327 | yes |
| `avgspeeddistribution.csv` | 832 | yes |
| `county.csv` | 1 | no |
| `dayvmtfraction.csv` | 52 | yes |
| `fuelformulation.csv` | 22 | yes |
| `fuelsupply.csv` | 60 | yes |
| `fuelusagefraction.csv` | 7 | yes |
| `hotellingactivitydistribution.csv` | 36 | yes |
| `hourvmtfraction.csv` | 52 | yes |
| `idleregion.csv` | 1 | no |
| `imcoverage.csv` | 54 | yes |
| `link.csv` | 27 | yes |
| `link_sources.csv` | 273 | yes |
| `linksourcetypehour.csv` | 351 | yes |
| `monthvmtfraction.csv` | 13 | yes |
| `regioncounty.csv` | 2 | no |
| `roadtypedistribution.csv` | 65 | yes |
| `sourcetypeagedistribution.csv` | 533 | yes |
| `sourcetypeyear.csv` | 13 | yes |
| `sourcetypeyearvmt.csv` | 13 | yes |
| `startshourfraction.csv` | 13 | no |
| `startsperdaypervehicle.csv` | 13 | no |
| `state.csv` | 53 | no |
| `year.csv` | 1 | no |
| `zone.csv` | 1 | no |
| `zonemonthhour.csv` | 1 | yes |
| `zoneroadtype.csv` | 4 | no |

To start from this example, copy a table marked yes from `tables/` into your inputs folder and edit it. Leave the rest out and they are filled in the same way again.

## Expected results

`expected/` holds the results and `sums.csv`, one row per file and key, so you can check a rerun. `expected/manifest.json` is the run manifest, documented in [`docs/RUN_MANIFEST.md`](../../docs/RUN_MANIFEST.md).
