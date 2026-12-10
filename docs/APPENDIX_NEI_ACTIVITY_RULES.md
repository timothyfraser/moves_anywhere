# Appendix: how MOVES Anywhere uses NEI activity data (draft, 2026-12-10)

The single record of the rules. Question-and-answer style, each answer citing the function that applies it.
This file is the home of these rules. Other documents link here and do not restate it. Rules marked **(Tim, date)** are his rulings. Rules marked **(open)** wait for his answer.

Evidence (plain text, in the private catdashboard repository, so not linked): `platform/docs/audit/ma_starter_kit_2026-12/hot1_diag/` (`FINDINGS.md`, `FINDINGS_2014_2017.md`, the scripts and their outputs).

## A. What already exists (vehicle counts and VMT)

**A1. Where do default vehicle counts and VMT come from?**
From the NEI, by county and source type. `adapt_sourcetypeyear2.R:68` and `adapt_vmt2.R:144-150` call
`adapt_from_nei.R` when the user supplied no table.

**A2. What if the run year is between two NEI years the county has?**
Linear interpolation: `approxit()` (`adapt_from_nei.R:26-55`), called from `get_vmt1` (line 91) and
`get_vehicles1` (line 206); branch at lines 404 and 413.

**A3. What if the run year is outside the county's NEI years?**
The nearest NEI year is scaled by national totals: `get_vmt2` (lines 391-394, 423) and `get_vehicles2`
(line 542).

**A4. What if the county has no NEI rows at all?**
A fitted national relationship fills it: `get_vmt3` / `get_vehicles3` (lines 427-430, 549-552; also re-run for
any source type that came back empty, lines 433-450).

**A5. At what breakdown?**
Source type (11 to 62). These tables carry no fuel dimension.

**A6. Does a user's own table win?**
Yes, always. The NEI path runs only when no user table is present.

## B. Hotelling (new in 3.3.0)

**B1. What is the idea? (Tim, 2026-12-08)**
The same pattern as A. Take the county's NEI value where it exists and weight it by the activity already known
for the county. Rate = NEI hotelling hours ÷ NEI long-haul combination truck (source type 62) miles. Hours for
a run = rate × the run's own type-62 miles (`_sourcetypeyearvmt.csv`). Function: `get_hotelling()` in
`adapt_from_nei.R`, called by `adapt_hotellinghoursperday.R` (both new, task G3).

**B2. Per mile or per truck? (Tim, 2026-12-09)**
Per mile by default. `"hotelling_weight": "trucks"` in `parameters.json` uses hours per type-62 vehicle and the
run's type-62 population (`_sourcetypeyear.csv`).
- Measured: in an NEI year the two give identical hours.
- Carried from 2020 to 2023, per mile gives 476 M hours and per truck gives 844 M, against an NEI figure of
  435 M.

**B3. Is NEI hotelling on by default? (Tim, 2026-12-09)**
Yes. `"hotelling": "default"` restores the 3.2.0 behaviour (MOVES's own rule).

**B4. Which NEI years? (Tim, 2026-12-10)**
2017, 2020 and 2023.
- **Why not 2014.** The 2014 hotelling file was built by a different method: state data and EPA defaults, cut
  by about a third for truck-stop parking. From 2017 on, EPA uses restricted-road long-haul miles × 0.00725.
  - The 2014 national rate is 0.0088 hours per long-haul mile, about twice 2017 (0.0040), 2020 (0.0051) and
    2023 (0.0045).
  - 1,255 of its 3,050 counties carry a zero beside non-zero truck miles.
  - Interpolating from 2014 to 2017 would show a fall in 2015 and 2016 that is a change of method, not of
    trucks.
- **What happens instead.** The 2014 file stays in `dev/` and in `sources.csv`, marked unused. Run years before
  2017 hold the 2017 rate (B10).

**B5. When is a county's NEI hotelling value "stated", and when "missing"? (Tim, 2026-12-10)**

| What the NEI files show | Class | Treatment |
|---|---|---|
| A hotelling row with hours above zero | stated | the county's own rate |
| A hotelling row with zero hours, and zero type-62 miles in the VMT file | stated zero | zero |
| A hotelling row with zero hours, but type-62 miles above zero | suspect zero | **missing** |
| No hotelling row; the VMT file states zero type-62 restricted miles (rows present, value 0) | stated zero | zero |
| No hotelling row; the VMT file omits those rows, or has miles there | missing | national rate |

Measured (catdashboard `hot1_diag/out_hot2_zero_vs_missing.txt`, `hot1_diag/hot3_suspect_zero.csv`):

| Year | Counties | With row | Suspect zeros (any-road miles) | No row: stated zero | No row: missing |
|---|---|---|---|---|---|
| 2014 | 3,050 | 3,050 | 1,255 | 0 | 0 |
| 2017 | 3,222 | 2,055 | 0 | 0 | 1,167 |
| 2020 | 3,223 | 2,118 | 217 | 0 | 1,105 |
| 2023 | 3,224 | 1,826 | 0 | 0 | 1,398 |

No year states a zero in the VMT file for a no-row county. Built by `02_build_hotelling.R` into the `status`
column of `nei_hotelling.rds` (task G2).

**B6. When values disagree, which do we trust? (Tim, 2026-12-10)**
Use as much stated, non-zero data as possible. A zero that sits beside non-zero related data is suspect and is
treated as missing. The non-zero value (for example the VMT) still fills its own table as given.

**B7. What does a "missing" county get? (Tim, 2026-12-10)**
The national rate for that year × the county's own type-62 miles. Every county MOVES can run gets a figure, not
only counties in the NEI. This replaces the fitted relationship of A4.

**B8. How is the national rate computed? (Tim, 2026-12-10: "the same general way as the other tables")**
The same way `get_vmt3` and `get_vehicles3` work (`adapt_from_nei.R:283-322`, `324-370`). Those fit their
relationship on the counties that have NEI data and apply it to the county that has none.
- **For hotelling:** national rate = total hours ÷ total type-62 miles, both summed over the counties whose
  hotelling value is stated (B5). It is then applied to every county whose value is missing.
- **Values (`nei_hotelling.rds`, task G2):** 2017 0.004015, 2020 0.005087, 2023 0.004504 hours per long-haul mile.
  - The 2020 value changed from 0.00501 (catdashboard `hot1_diag/hot3_national_rates.csv`): the 217 suspect zeros
    of 2020 are now treated as missing (B6), so their miles no longer enter the denominator.

**B9. At what breakdown? (Tim, 2026-12-10: as narrow as the data allows)**
The NEI hotelling files carry fuel and process only:
- **Processes.** Extended idle (SCC ending 53) and auxiliary power (ending 91).
- **Fuels.** Diesel in every year; natural gas added in 2023 (0.7% of hours).
- **Not carried.** Source type other than 62, road type, age, hour.
- **Months.** Monthly values exist in 2020 and 2023 only.

`nei_hotelling.rds` keeps one row per county, year, fuel and process, so nothing is lost. National rates are
computed at the same breakdown.

What MOVES can load:

| Dimension | MOVES table | Loaded in 3.3.0? |
|---|---|---|
| Total hours | `hotellinghoursperday` | Yes (the sum over fuel and process) |
| Process and fuel split | `hotellingactivitydistribution` | No. MOVES's own split is kept (Tim, 2026-12-10); the NEI split is stored only |
| Month | `hotellingmonthadjust` | No. Hours are yearly (Tim, 2026-12-10); only 2020 and 2023 carry months |

**B10. Run years between and outside NEI years?**
- Between: the rate is interpolated with `approxit()` (as A2).
- Outside: the nearest year's rate is held. The run's own miles already carry the growth, so no extra scaling
  (unlike A3) is applied.

**B11. Does a user's own `hotellinghoursperday.csv` win?**
Yes (`adapt_user_tables.R`, task F2), as in A6.

**B12. Which runs?**
County totals and county rates. Project runs take hotelling from `offnetworklink.csv` and are unchanged.

**B13. How does a run say what it used?**
One line in `inputs/_county_inputs.csv`, shown in `diagnostics.txt`: the source (county row, national rate,
stated zero, user table, MOVES default), the NEI years used, and the weight.
