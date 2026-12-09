# Examples: six saved MOVES Anywhere runs

> **These are examples.** The input tables are approximations produced by CAT (https://cat-apps.com) with MOVES Anywhere `v3.2.0` on the date shown. They are not local data and not for regulatory use. Replace them with your own.

Six real runs of the published image, saved with every input table MOVES loaded. Copy a folder's `inputs/` to run it again, or copy a table from `tables/` into your own inputs and edit it.

What the tables are, and how to rerun a result on a stock MOVES install: [replication kit](../docs/REPLICATION_KIT.md). Which tables a copy of yours changes: [`docs/input_tables.csv`](../docs/input_tables.csv).

| Folder | Level | What you give | MOVES time | What you get |
|---|---|---|---|---|
| [`county_tompkins_ny_2025`](county_tompkins_ny_2025/README.md) | county totals | run file, `parameters.json` | 164 s | emissions by pollutant, vehicle and fuel |
| [`county_kings_ny_2026`](county_kings_ny_2026/README.md) | county totals, a large urban county | run file, `parameters.json` | 218 s | emissions by pollutant, vehicle and fuel |
| [`rates_tompkins_ny_2022`](rates_tompkins_ny_2022/README.md) | county emission rates | run file, `parameters.json` | 1,815 s | rate tables (not stored here yet) |
| [`project_own_links_tompkins_ny_2022`](project_own_links_tompkins_ny_2022/README.md) | project, your own links | `link.csv`, `offnetworklink.csv`, `driveschedulesecondlink.csv`, `parameters.json` | 657 s | emissions by link |
| [`project_all_tables_washtenaw_mi_2025`](project_all_tables_washtenaw_mi_2025/README.md) | project, eleven user tables (EPA's training inputs) | 11 tables, `parameters.json` | 53 s | emissions by link |
| [`project_place_buffalo_ny_2022`](project_place_buffalo_ny_2022/README.md) | project built for a place; also the link-level example | `parameters.json` with a `place` box | 1,809 s | emissions by link, and where each link number came from |

The place example needs internet and about 30 minutes. Its `tables/` hold the links it built, so you can use them as "your own links" without the build.

Each folder has `inputs/` (what the user gave), `tables/` (every table MOVES loaded), `expected/` (results, `sums.csv` and the run manifest) and a `README.md`. Check a rerun with `bash tests/test_examples.sh --real <folder>`.
