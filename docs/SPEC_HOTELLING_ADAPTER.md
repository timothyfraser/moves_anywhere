# Spec: NEI hotelling adapter (task G3, MOVES Anywhere 3.3.0)

One page for the builder. Rules: `docs/APPENDIX_NEI_ACTIVITY_RULES.md` section B. Data: `scripts/reference/nei_hotelling.rds`
(task G2: one row per geoid x year x fuel x process; national rows have `geoid = "00000"`, `status = "national"`).

## 1. Functions

**`get_hotelling(.geoidchar, .year, .weight = "miles", path_nei_hotelling = "scripts/reference/nei_hotelling.rds")`**
in `scripts/adapt_from_nei.R`, beside `get_vmt1` / `get_vmt2` / `get_vmt3`. Returns a one-row tibble:
`rate` (hours per type-62 mile, or per type-62 vehicle when `.weight = "trucks"`), `source`, `years`.
1. Read the rds; keep `geoid == .geoidchar`. Sum `rate_per_mile` (or `rate_per_truck`) over fuel x process
   per NEI year. The G2 column already holds the rate that `status` asks for (B5, B7), so no rate is recomputed:

   | `status` in that NEI year | Rate used | Checked by test |
   |---|---|---|
   | `stated` | the county's own (hours / its type-62 miles) | Harris 2020 0.019496 |
   | `stated_zero` | 0 | (none in the data today; build a fixture row) |
   | `suspect_zero`, `missing` | the national rate of that year | Dallas 48113 2020 = 0.005087 |

2. If the county has no row at all, use the `"00000"` rows (source `national rate`).
3. Years: the NEI years present for the county (2017, 2020, 2023). Clamp the run year to them,
   `xc = min(max(.year, min(x)), max(x))`, then `approxit(x, y, xc)` (line 26). Inside: linear. Outside: the
   nearest year is held (before 2017 holds 2017, after 2023 holds 2023). No growth scaling (B10). Clamping is
   needed because `approxit` returns NA for a single year or a year outside the range.
4. `source`: `county row` if every year used is `stated`; `stated zero` if every year used is `stated_zero`;
   `national rate` if every year used is `missing` / `suspect_zero` or the county is absent; else
   `county row + national rate`. `years`: the one or two NEI years the value came from, e.g. `"2017-2020"`,
   `"2017 (held)"`, `"2020"`.

**`adapt_hotellinghoursperday(.runspec = "EPA_MOVES_Model/rs_custom.xml", BUCKET = "inputs")`** in the new
`scripts/adapt_hotellinghoursperday.R`. Called from `task_adapt.R` inside the existing `run_adapter("hotelling", ...)`
block (now lines 205-211), after `adapt_hotellingactivitydistribution`. The VMT (148) and sourcetypeyear (133)
adapters run earlier, so their `_` files exist. Settings are read from `inputs/parameters.json` the way
`ages_source_mode()` does (`adapt_ages_county.R:35-37`): `"hotelling"` (`"nei"` default, or `"default"`) and
`"hotelling_weight"` (`"miles"` default, or `"trucks"`); any other value stops with a plain message.

## 2. Precedence (first match wins; each writes one sidecar line)

| # | Case | Action | Sidecar `source` |
|---|---|---|---|
| 1 | Project run (`is_project(.runspec)`) | return at once; write nothing (B12; hotelling comes from `offnetworklink.csv`) | none |
| 2 | `"hotellinghoursperday" %in% get_changes(BUCKET)$changed` (the user gave the table; F2 `adapt_user_tables` already wrote `_hotellinghoursperday.csv`) | do nothing | `user table` |
| 3 | `"hotelling": "default"` | write nothing; delete a leftover `_hotellinghoursperday.csv` | `MOVES default` |
| 4 | Activity file missing (section 3) | write nothing; delete a leftover `_` file | `MOVES default` + why |
| 5 | Otherwise | hours from NEI (sections 3, 4); write `_hotellinghoursperday.csv` | from `get_hotelling()` |

Delete only in cases 3 and 4: the importer (`importer.R:198-201`) loads any `_hotellinghoursperday.csv` it finds.

## 3. Activity

- `"miles"`: `inputs/_sourcetypeyearvmt.csv`, row `sourceTypeID == 62`, column `VMT` (annual miles).
- `"trucks"`: `inputs/_sourcetypeyear.csv`, row `sourceTypeID == 62`, column `sourceTypePopulation`.
- **Daily VMT.** When the user gave `sourcetypedayvmt`, `hpmsvtypeday` or `hpmsvtypeyear`, `adapt_vmt.R` writes that
  table and no `_sourcetypeyearvmt.csv`. Then write nothing (case 4), with note
  `"no annual type-62 VMT (user gave <table>); MOVES default hotelling kept"`. Do not convert daily VMT in 3.3.0.
- A type-62 value of 0 gives 0 hours and a file of zeros (that is what the rule says).

## 4. Annual hours to `hotellingHoursPerDay`

`annual = get_hotelling(...)$rate * activity`. Write `inputs/_hotellinghoursperday.csv` with columns
`yearID, zoneID, dayID, hotellingHoursPerDay`: two rows per zone, `dayID = 5` (weekday) and `dayID = 2` (weekend), each
`hotellingHoursPerDay = annual / 365`. `yearID` = the run year; `zoneID` from the custom database's `zone` table for
the county (as `adapt_hotellingactivitydistribution.R` does); county runs have one zone (countyID x 10). Stop
with a plain message if there is more than one.

Proof (HOT-0 run 2, catdashboard `audit/ma_starter_kit_2026-12/hot0/DECISION_PACKAGE.md` section 5): Harris 2020 with
NEI hours / 365 on day types 2 and 5 gave 15,959,899.1 hours in `movesactivityoutput.csv` against NEI 15,959,914.0
(-0.0001%). No month table (B9). 365 also for leap years (2020 is one, and it passed).

## 5. Sidecar `inputs/_county_inputs.csv`

- New `county_note(table, source, note = "", BUCKET = "inputs", reset = FALSE)` in `adapt_functions.R`, a copy of
  `project_note()` (`project_functions.R:216`) with columns `table, source, note`.
- `task_adapt.R` calls it with `reset = TRUE` once, before the first adapter of a county run, so no line survives
  from an earlier run.
- Line for hotelling: `table = "hotellinghoursperday"`; `source` from section 2; note
  `"<years>; weight <miles|trucks>; <annual> hours/year"`, e.g. `"2020; weight miles; 15959914 hours/year"`.
- **Reader.** In the county branch of `task_summarize.R` (the `else` after the project branch, where `diagnostics.txt`
  is written), mirror lines 57-61: if `_county_inputs.csv` exists, append `"Inputs filled in by NEI or default,
  or supplied by you:"` and one `table | source | note` line per row.
- Add `_county_inputs.csv` to the F4 allow-list.

## 6. Unit tests: `tests/test_adapt_hotelling.R` (no Docker; add to `tests/run_gate.sh:206`)

1. NEI year with a stated row returns the NEI hours: Harris 48201 2020, miles 818,633,118 -> 15,959,914 (0.01%).
2. A missing county returns national x miles: 41035 2020 rate = 0.005087 (6 digits).
3. A zero-hour stated row returns 0 (fixture rds row: `stated_zero`, rates 0).
4. Between two NEI years the rate is linear: Harris 2018 = 2017 + (2020 - 2017) / 3 of the step.
5. Trucks equals miles in an NEI year: Harris 2020 rate_per_truck x trucks62 = rate_per_mile x miles62 (0.01%).
6. `"hotelling": "default"` writes no file (and removes a leftover one).
7. A project run writes no file.
8. Suspect zero gets the national rate: Dallas 48113 2020 = 0.005087, source `national rate`.
9. A 2015 run holds the 2017 rate: Harris 2015 = Harris 2017 (0.011351), years `"2017 (held)"`; 2030 holds 2023.
10. A user table wins: `hotellinghoursperday` in `changed` -> the `_` file is untouched; sidecar `user table`.
11. Daily VMT: no `_sourcetypeyearvmt.csv` -> no file; note names the table.
12. Sidecar: after a run, `_county_inputs.csv` has columns `table, source, note` and one hotelling line.

## 7. Real runs (one container at a time; hours = sum of `activity` in `movesactivityoutput.csv` over the year for
`activityTypeID` 3 extended idle, 13 hotelling diesel APU, 14 hotelling battery/AC, 15 hotelling all engines off)

| Run | Pass when |
|---|---|
| Harris 48201, 2020, defaults | hours within 0.5% of 15,959,914 (NEI 2020); processes 90 and 91 move by the same ratio as hours; no import error in `moveslog.txt` |
| Harris 48201, 2017, defaults | hours within 0.5% of 11,809,915 (NEI 2017; the plan's added 2017 run) |
| Tompkins `inputs_ny` (2022), `"hotelling": "default"` | `movesoutput.csv` and `movesactivityoutput.csv` identical to the v3.2.0 run of the same folder |
| Klamath 41035, 2020 (`missing`, miles above zero; 1,019 such counties) | hours within 0.5% of 0.0050870435 x its type-62 VMT in the run's `_sourcetypeyearvmt.csv` (NEI 69,014,871 mi -> 351,082 h) |

Before the runs, check that the run's type-62 VMT equals `miles62` in the rds for Harris 2020 (0.1%); if not, the
0.5% check measures the VMT tables, not the adapter. Say which in the report.
