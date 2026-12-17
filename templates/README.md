# Input table templates

Ready-to-edit CSV files for the tables you are most likely to supply: five for a project run and five for a county run. Each has a header with the exact MOVES column names and example rows.

See [project-level runs](../docs/README_project_scale.md) for the full rules, [MOVES inputs](../docs/README_MOVES_inputs.md) for county tables, and [replication kits](../docs/REPLICATION_KIT.md) for rerunning a saved run.

## How to use them

Copy a file into your run's inputs folder, keep the header, and replace the rows with your own. In CAT, upload the same file on the project order page. Column names are not case sensitive, but spell them as shown.

The project files are the same five files CAT offers for download, byte for byte. The example numbers are for illustration only.

## Project templates

Files in `project/`. Hour 8 means 7:00 to 7:59.

| File | What it is | When you need it | Columns | What a blank means |
|----|----|----|----|----|
| `link.csv` | One row per link: a road segment or the one parking lot | Required unless `parameters.json` gives a `place` | `linkID`, `roadTypeID`, `linkLength` (miles), `linkVolume` (vehicles in the hour) required; `linkAvgSpeed` (mph), `linkAvgGrade` (percent), `linkDescription` optional | Blank speed comes from the link's drive schedule, else the county's speed distribution; blank grade is 0 |
| `offnetworklink.csv` | Vehicles in the parking lot or truck stop | Required if any link has `roadTypeID` 1 | `sourceTypeID`, `vehiclePopulation` (vehicles in the lot) required; `startFraction`, `extendedIdleFraction`, `parkedVehicleFraction` optional, each 0 to 1 | A vehicle type you leave out has population 0; blank start share is filled; blank extended idle is 0; blank parked share is 1 |
| `driveschedulesecondlink.csv` | A second-by-second speed trace of one road link | Optional | `linkID`, `secondID` (1, 2, 3, ...), `speed` (mph); `grade` optional | Blank grade is 0 |
| `linksourcetypehour.csv` | Share of each road link's traffic by vehicle type | Optional | `linkID`, `sourceTypeID`, `sourceTypeHourFraction` | A road link with no rows gets the default vehicle mix |
| `opmodedistribution.csv` | Operating-mode shares per link | Optional | `sourceTypeID`, `hourDayID` (hour times 10 plus the day; hour 8 on a weekday is 85), `linkID`, `polProcessID`, `opModeID`, `opModeFraction` | If you give rows for the off-network link, they replace the default soak times |

## County templates

Files in `county/`, each with a header and two example rows. They replace the default table of the same name for your county.

| File | What it is | Columns |
|----|----|----|
| `sourcetypeyear.csv` | Vehicles by type in the year | `yearID`, `sourceTypeID`, `sourceTypePopulation` |
| `sourcetypeyearvmt.csv` | Annual vehicle miles traveled by type | `yearID`, `sourceTypeID`, `VMT` |
| `avgspeeddistribution.csv` | Share of travel in each speed bin | `sourceTypeID`, `roadTypeID`, `hourDayID`, `avgSpeedBinID`, `avgSpeedFraction` |
| `roadtypedistribution.csv` | Share of each vehicle type's travel by road type | `sourceTypeID`, `roadTypeID`, `roadTypeVMTFraction` |
| `sourcetypeagedistribution.csv` | Share of each vehicle type by age | `sourceTypeID`, `yearID`, `ageID`, `ageFraction` |
| `hotellinghoursperday.csv` | Hotelling hours per day by day type | `yearID`, `zoneID`, `dayID`, `hotellingHoursPerDay` |
| `hotellinghourfraction.csv` | Share of hotelling by hour | `zoneID`, `dayID`, `hourID`, `hourFraction` |
| `hotellingagefraction.csv` | Share of hotelling by vehicle age | `zoneID`, `ageID`, `ageFraction` |
| `hotellingmonthadjust.csv` | Hotelling adjustment by month | `zoneID`, `monthID`, `monthAdjustment` |
| `idledayadjust.csv` | Idle adjustment by day type | `sourceTypeID`, `dayID`, `idleDayAdjust` |
| `idlemodelyeargrouping.csv` | Idle fraction by model-year group | `sourceTypeID`, `minModelYearID`, `maxModelYearID`, `totalIdleFraction` |
| `idlemonthadjust.csv` | Idle adjustment by month | `sourceTypeID`, `monthID`, `idleMonthAdjust` |
| `onroadretrofit.csv` | Retrofit programs (fractions of vehicles retrofitted) | `pollutantID`, `processID`, `fuelTypeID`, `sourceTypeID`, `retrofitYearID`, `beginModelYearID`, `endModelYearID`, `cumFractionRetrofit`, `retrofitEffectiveFraction` |
| `startsageadjustment.csv` | Starts adjustment by vehicle age | `sourceTypeID`, `ageID`, `ageAdjustment` |
| `startsmonthadjust.csv` | Starts adjustment by month | `monthID`, `sourceTypeID`, `monthAdjustment` |
| `hpmsvtypeday.csv` | Daily VMT by HPMS vehicle group | `yearID`, `monthID`, `dayID`, `HPMSVtypeID`, `VMT` |
| `sourcetypedayvmt.csv` | Daily VMT by vehicle type | `yearID`, `monthID`, `dayID`, `sourceTypeID`, `VMT` |
| `starts.csv` | Engine starts by hour-day, month, age and vehicle type | `hourDayID`, `monthID`, `yearID`, `ageID`, `zoneID`, `sourceTypeID`, `starts`, `StartsCV`, `isUserInput` |
| `startshourfraction.csv` | Share of starts by hour | `dayID`, `hourID`, `sourceTypeID`, `allocationFraction` |
| `startsperday.csv` | Starts per day by vehicle type | `dayID`, `sourceTypeID`, `startsPerDay` |
| `startsperdaypervehicle.csv` | Starts per day per vehicle | `dayID`, `sourceTypeID`, `startsPerDayPerVehicle` |

## Rules a new user hits first

- A project run covers one hour. Order a second hour as a second run.
- The vehicle mix in `linksourcetypehour.csv` must add up to 1 for each link.
- A run may have only one off-network link (`roadTypeID` 1). The image stops with an error if two links use it.
- MOVES hour 8 is 7:00 to 7:59, so hour 9 is 8:00 to 8:59.
- The templates are separate examples, not one run: `opmodedistribution.csv` and `driveschedulesecondlink.csv` use `linkID` 6, which must exist in your `link.csv`.

Building links from federal road data stays a CAT and image feature; see [link sources](../docs/README_link_sources.md).

## Check the templates

Run from the repository root:

```
bash tests/test_templates.sh
Rscript tests/test_templates_adapt.R
```

The first checks the column names. The second runs the five project files through the project adapters.
