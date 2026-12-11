# `README`: MOVES inputs

This page lists the MOVES input tables a county run can take, and what MOVES Anywhere does with each one.
It is for anyone who wants to supply their own input tables.

Part of the MOVES Anywhere guides: see the [index](README.md).

This document summarizes MOVES input tables used in the MOVES County Data Manager, catagorized by how the MOVES Anywhere software interacts with and adapts them. 

The tables below summarise the MOVES input tables. <!-- source: docs/README_MOVES_inputs.md (the tables that follow) -->

## Which tables your file changes

The full list is [`input_tables.csv`](input_tables.csv): one row per table, with the columns each needs, what fills it when you give nothing, and whether a file you supply changes the run in release 3.2.0. `tests/test_input_tables.sh` checks that list against the code.

- **Used:** most county tables, and all five project tables. Your file replaces the default.
- **Dropped:** `starts`, `startshourfraction`, `startsperday` and `startsperdaypervehicle`. The log prints `imported custom table`, but the table is not written for MOVES, so the run is unchanged.
- **Ignored:** `hotellinghoursperday`, `hotellinghourfraction`, `hotellingagefraction`, `hotellingmonthadjust`, and the other tables marked `no: ignored` in the list. Only `hotellingactivitydistribution` changes hotelling.

A real run of `v3.2.0` with a `startsperdaypervehicle.csv` and a `hotellinghoursperday.csv` gave the same starts, idle hours and emissions as a run without them. See [troubleshooting](README_troubleshooting.md).

## When a table changes results

Read from the MOVES source in the `ma:3.3.0-rc` image (paths under `EPA_MOVES_Model/database/`). Every row of [`input_tables.csv`](input_tables.csv) links here.

**Month tables need month results.** `hotellingmonthadjust` and `startsmonthadjust` change nothing when the run's time aggregation is `year` (the Tompkins example): MOVES resets them to 1 before it builds activity (`PreAggYEAR.sql:222-252`). Set `aggregateBy` and `outputtimestep` to Month. Measured on Tompkins with months 1 and 7: July/January starts 2.0000 for a 1.0/2.0 file, hotelling hours 3.0000 for a 1.0/3.0 file. The run prints a `---note:` line and `diagnostics.txt` repeats it.

| Table | What MOVES does with it | Changes results when | Give it with |
|---|---|---|---|
| hotellinghoursperday | Sets the total hours (`AdjustHotelling.sql:16-65`) | Always | Nothing (replaces the NEI value) |
| hotellinghourfraction | Rescales the hourly shape (`AdjustHotelling.sql:80-120`) | Always for shape; total only if fractions do not sum to 1 | Fractions summing to 1 per zone and day |
| hotellingagefraction | Rescales the age mix (`AdjustHotelling.sql:132-170`) | Always for mix | Fractions summing to 1 per zone |
| hotellingmonthadjust | Rescales by month (`AdjustHotelling.sql:184-232`) | Month or finer aggregation only | `aggregateBy` Month |
| startsmonthadjust | Multiplier in the starts formula (`AdjustStarts.sql:117-137`) | Month or finer aggregation only, and no `starts.csv` | `aggregateBy` Month |
| startsageadjustment | Reshapes the age mix of starts (`AdjustStarts.sql:77-115`) | Age mix only, never the total | Nothing |
| startsperday | Replaces population x starts per vehicle (`AdjustStarts.sql:54-62`) | Always, unless `starts.csv` | Not with startsperdaypervehicle |
| startsperdaypervehicle | Starts per day = population x this (`AdjustStarts.sql:64-69`) | Always, unless startsperday or `starts.csv` | Nothing |
| startshourfraction | Hourly multiplier (`AdjustStarts.sql:129,136`) | Always | Fractions summing to 1 per source type and day |
| starts | If it has rows, MOVES skips the whole starts calculation (`AdjustStarts.sql:26-40`) | Always (overrides) | Nothing; the five tables above are then unused |
| idledayadjust | Multiplies totalIdleFraction by source type and day (`AdjustTotalIdleFraction.sql:44-47`); day shaping is collapsed to one day-weighted value in `PreAggMONTH.sql:552-563` | Off-network idle | Nothing |
| idlemonthadjust | Multiplies totalIdleFraction by source type and month (`AdjustTotalIdleFraction.sql:39-42`) | Month aggregation for month shaping; at year it is averaged into monthID 0 (`PreAggYEAR.sql:461-471`), not set to 1 | `aggregateBy` Month |
| idlemodelyeargrouping | With any rows, replaces the default totalIdleFraction by model-year range (`AdjustTotalIdleFraction.sql:16-36`) | Off-network idle | Rows for every source type and model year you need |
| onroadretrofit | Read by the on-road retrofit control strategy (`OnRoadRetrofitStrategy.java`, started from `ExecutionRunSpec.java:366`) | Only when the runspec selects that strategy; the importer range-checks years 1990-2060 and fractions 0 to 1 (`OnRoadRetrofitImporter.sql`) | The retrofit strategy in `rs_custom.xml` |

Not run by us: the idle tables and onroadretrofit are read from source only. No measured ratio yet; the retrofit table has no runspec switch in the shipped examples.

## Optional Tables for EPA MOVES's County Data Manager, *listed by MOVES Menu*

| Topic | Table | Adjustment | Adaptation |
|-------|-------|------------|------------|
| **Menu: Starts** | | | |
| Hourly Vehicle Starts | startsHourFraction | Filtered | Default filtered by dayID and hourID. A file you supply is dropped in 3.2.0. |
| Annual Vehicle Starts | starts | Filtered | Default filtered by yearID. A file you supply is dropped in 3.2.0. |
| Daily Vehicle Starts | startsPerDay | Filtered | Default filtered by dayID. A file you supply is dropped in 3.2.0. |
| Daily Starts per Vehicle | startsPerDayPerVehicle | Filtered | Default filtered by dayID. A file you supply is dropped in 3.2.0. |
| Monthly Adjustment for Starts | startsMonthAdjust | Untouched | MOVES default. A file you supply is ignored in 3.2.0. |
| Age Adjustment for Starts | startsAgeAdjustment | Untouched | MOVES default. A file you supply is ignored in 3.2.0. |
| Operating Mode Distribution for Starts | startsOpModeDistribution | Untouched | Your file is used as given; without one MOVES uses its default. |
| **Menu: Hotelling** | | | |
| Hotelling Activity by Zone | hotellingActivityDistribution | Filtered | Filter by zoneID |
| Hours Spent Hotelling | hotellingHoursPerDay | Untouched | MOVES default. A file you supply is ignored in 3.2.0. |
| Hourly Hotelling Fraction | hotellingHourFraction | Untouched | MOVES default. A file you supply is ignored in 3.2.0. |
| Age Distribution of Hotelling Vehicles | hotellingAgeFraction | Untouched | MOVES default. A file you supply is ignored in 3.2.0. |
| Monthly Adjustment for Hotelling | hotellingMonthAdjust | Untouched | MOVES default. A file you supply is ignored in 3.2.0. |
| **Menu: Idling** | | | |
| Total Fraction of Idling | totalIdleFraction | Untouched | Your file is used as given; without one MOVES uses its default. |
| Model Year Groups for Idling | idleModelYearGrouping | Untouched | MOVES default. A file you supply is ignored in 3.2.0. |
| Monthly Adjustment for Idling | idleMonthAdjust | Untouched | MOVES default. A file you supply is ignored in 3.2.0. |
| Daily Adjustment for Idling | idleDayAdjust | Untouched | MOVES default. A file you supply is ignored in 3.2.0. |
| **Menu: Retrofit Data** | | | |
| On-Road Retrofit Information | onRoadRetrofit | Untouched | MOVES default. A file you supply is ignored in 3.2.0. |


## User-Supplied Tables Required by EPA MOVES's County Data Manager, *listed by MOVES Menu*

| Topic | Table | Adjustment | Adaptation |
|-------|-------|------------|------------|
| **Menu: Vehicle Type VMT** | | | |
| Vehicle Miles Traveled by Vehicle Type | sourceTypeYearVMT OR HPMSVtypeYear | Projected | By default, interpolate SourceTypeYearVMT from National Emissions Inventory |
| **Menu: Source Type Population** | | | |
| Vehicle Population by Vehicle Type | sourceTypeYear | Projected | By default, interpolate sourceTypeYear from National Emissions Inventory |
| **Menu: Road Type Distribution** | | | |
| VMT Distribution by Road Type | roadTypeDistribution | Untouched | *Untouched* |
| **Menu: Age Distribution** | | | |
| Vehicle Population by Age and Type | sourceTypeAge-Distribution | Filtered | Filter by yearID |
| **Menu: Vehicle Type VMT** | | | |
| Monthly VMT Fraction | monthVMTFraction | Untouched | Used if VMT is Annual |
| Daily VMT Fraction | dayVMTFraction | Untouched | Used if VMT is Annual |
| Hourly VMT Fraction | hourVMTFraction | Untouched | Used if VMT is Annual or Daily |
| **Menu: Average Speed Distribution** | | | |
| Average Speeds by Hour | avgSpeedDistribution | Filtered | Filter by hourDayID |
| **Menu: I/M Programs** | | | |
| Inspection & Maintenance Coverage | IMCoverage | Filtered | Filter by stateID, countyID, yearID |
| **Menu: Meteorology Data** | | | |
| Meteorological Conditions by Hour | zoneMonthHour | Filtered | Filter by zoneID, monthID, hourID |
| **Menu: Fuel** | | | |
| Fleet Technology and Fuel Types | AVFT<sup>1</sup> | Projected | Using samplevehiclepopulation, group by sourceTypeID, modelYearID, fuelTypeID, and engTechID and sum stmyFraction to make fuelEngFraction. |
| Fuel Use by Year and County | FuelUsageFraction | Filtered | Filter by countyID, fuelYearID |
| Fuel Supply by Region and Month | FuelSupply | Copied | *Borrowed* from New York State Dept. of Environmental Conservation |
| Fuel Characteristics | FuelFormulation | Copied | *Borrowed* like FuelSupply |

<sup>1</sup> **AVFT** stands for 'Alternate Vehicle Fuel and Technologies' input table.

## Project-scale tables

A project run (one hour, individual road links) uses five more tables: `link`, `linksourcetypehour`, `driveschedulesecondlink`, `offnetworklink` and `opmodedistribution`.

You supply `link.csv` (and `offnetworklink.csv` if there is a parking lot); the others are optional and the image fills in defaults. The adapters write the checked versions as `_link.csv` and so on. The files, columns, defaults and limits are in the [project-scale guide](README_project_scale.md).

**Vehicle ages by county (`AGE_SOURCE`).** The `sourceTypeAgeDistribution` table has three settings, set by `AGE_SOURCE` in the environment or `"age_source"` in `parameters.json` (the environment wins). They work the same in county and project runs (`moves_anywhere/scripts/adapt_ages_county.R`).

- `national` (the default): the national table for the run year, as before.
- `county`: the county's own table from EPA's National Emissions Inventory, from the nearest inventory year (run years up to 2021 take 2020; 2022 and later take 2023), used as is.
- `county_adjusted`: the county's own table in 2020 and 2023. In other years, the national table for the run year times the county-to-national ratio of the nearest inventory year, age by age; between 2020 and 2023 the two years' ratios are interpolated. Each ratio is kept between 0.25 and 4.

Both county settings rescale the shares to add up to 1 for each vehicle type, and long-haul types 53 and 62 always keep the national table. If the reference file or the county is missing, the run uses the national table and says so in `_age_source.txt`. Any other value stops the run.

The reference file is included in the image (`scripts/reference/nei_sourcetypeagedistribution.rds`, 11.8 MB: 3,223 counties for 2020 and 3,224 for 2023). It was built by `dev/make_nei_ages_reference.R` from EPA's inventory county databases.

On Tompkins County, NY (2022), the earlier single `county` setting gave NOx 0.676 and CO2 0.962 of the national-age result, with cars 1.9 years younger and light trucks 2.3 to 3.4 years younger; this used a partial reference file holding 2020 for New York, measured before the full file was built and before the setting was split in three.
<!-- measured; record kept by the maintainers -->

The default stays `national` until this effect has been reviewed.

## MariaDB Tables Used by Adapt Functions

This section lists all MariaDB database tables that are accessed by the adapt functions in `moves_anywhere/moves_anywhere/scripts/adapt_*.R` when performing MOVES input table adaptation. These tables are read from the default MOVES database to generate adapted input tables.

### Identifier Tables
- `county` - County information including countyID, countyTypeID, stateID
- `state` - State information including stateID, idleRegionID
- `zone` - Zone information including zoneID, countyID
- `regioncounty` - Region-county associations including regionID, countyID, fuelYearID
- `zoneroadtype` - Zone-road type associations including zoneID, roadTypeID
- `year` - Year information including yearID, isBaseYear, fuelYearID
- `idleregion` - Idle region information including idleRegionID
- `pollutantprocessassoc` - Pollutant-process associations including pollutantID, polProcessID
- `opmodepolprocassoc` - Operating mode-pollutant-process associations including polProcessID, opModeID

### Fuel Tables
- `fuelusagefraction` - Fuel usage fractions by county, fuelYearID, modelYearGroupID, sourceBinFuelTypeID, fuelSupplyFuelTypeID
- `samplevehiclepopulation` - Sample vehicle population data used to generate AVFT table (grouped by sourceTypeID, modelYearID, fuelTypeID, engTechID)

### VMT Tables
- `hpmsvtypeyear` - HPMS vehicle type year data including HPMSVtypeID, yearID, VMTGrowthFactor, HPMSBaseYearVMT
- `sourcetypeyearvmt` - Source type year VMT data including yearID, sourceTypeID, VMT
- `sourcetypedayvmt` - Source type day VMT data including yearID, monthID, dayID, sourceTypeID, VMT
- `hpmsvtypeday` - HPMS vehicle type day data including yearID, monthID, dayID, HPMSVtypeID, VMT

### VMT Fraction Tables
- `dayvmtfraction` - Daily VMT fraction by sourceTypeID, monthID, roadTypeID, dayID
- `hourvmtfraction` - Hourly VMT fraction by sourceTypeID, roadTypeID, dayID, hourID
- `monthvmtfraction` - Monthly VMT fraction by sourceTypeID, monthID

### Vehicle Population Tables
- `sourcetypeyear` - Source type year population including yearID, sourceTypeID, sourceTypePopulation
- `sourcetypeagedistribution` - Source type age distribution including sourceTypeID, yearID, ageID, ageFraction

### Speed Distribution Tables
- `avgspeeddistribution` - Average speed distribution by sourceTypeID, roadTypeID, hourDayID, avgSpeedBinID, avgSpeedFraction

### Road Type Tables
- `roadtypedistribution` - Road type VMT distribution by sourceTypeID, roadTypeID, roadTypeVMTFraction

### Starts Tables
- `starts` - Annual vehicle starts by hourDayID, monthID, yearID, ageID, zoneID, sourceTypeID
- `startshourfraction` - Hourly starts fraction by dayID, hourID, sourceTypeID, allocationFraction
- `startsperday` - Starts per day by dayID, sourceTypeID, startsPerDay
- `startsperdaypervehicle` - Starts per day per vehicle by dayID, sourceTypeID, startsPerDayPerVehicle
- `startsopmodedistribution` - Starts operating mode distribution by dayID, hourID, sourceTypeID, ageID, opModeID, opModeFraction

### Hotelling Tables
- `hotellingactivitydistribution` - Hotelling activity distribution by zoneID, fuelTypeID, beginModelYearID, endModelYearID, opModeID, opModeFraction

### Idling Tables
- `totalidlefraction` - Total idle fraction by sourceTypeID, minModelYearID, maxModelYearID, monthID, dayID, idleRegionID, countyTypeID

### Inspection & Maintenance Tables
- `imcoverage` - I/M program coverage by polProcessID, stateID, countyID, yearID, sourceTypeID, fuelTypeID, IMProgramID, begModelYearID, endModelYearID, inspectFreq, testStandardsID, useIMyn, complianceFactor

### Climate Tables
- `zonemonthhour` - Zone month hour meteorological data including zoneID, monthID, hourID, temperature, relHumidity

### Notes
- All tables listed above are read from the default MOVES database (typically named "moves" or the default database name specified in the runspec)
- These tables are used as reference data when custom input tables are not provided by the user
- The adapt functions filter these tables based on runspec parameters (geoid, year, month, day, hour, etc.)
- Some tables may be commented out in the adapt functions but are listed here for completeness

---

NEI activity rules (vehicle counts, VMT, hotelling): [APPENDIX_NEI_ACTIVITY_RULES.md](APPENDIX_NEI_ACTIVITY_RULES.md).

Back to the [index](README.md). Next: [The pipeline scripts](README_scripts.md).
