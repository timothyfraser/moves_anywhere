# test_adapt_hotelling.R ########################################################
#
# What:      Offline test of the NEI hotelling adapter (task G3, docs/SPEC_HOTELLING_ADAPTER.md section 6).
# Does:      12 checks of get_hotelling() (scripts/adapt_from_nei.R) and adapt_hotellinghoursperday()
#            (scripts/adapt_hotellinghoursperday.R) with SQLite standing in for MariaDB: Harris and Dallas and a
#            missing county, a stated zero (fixture row), interpolation, holding the end years, trucks vs miles,
#            the "default" switch, project runs, a user table, daily VMT, and the _county_inputs.csv sidecar.
# Called by: Developer tool and tests/run_gate.sh (project-unit step). Run from the repository root:
#            Rscript moves_anywhere/tests/test_adapt_hotelling.R
# Reads:     moves_anywhere/scripts/reference/nei_hotelling.rds, moves_anywhere/inputs_ny/rs_custom.xml,
#            moves_anywhere/inputs_project/rs_custom.xml
# Writes:    temporary folders only
# Exits:     0 and prints PASS; 1 and prints what failed
###############################################################################

suppressPackageStartupMessages({ library(dplyr); library(readr); library(DBI); library(RSQLite); library(dbplyr); library(catr) })
source("moves_anywhere/scripts/adapt_functions.R")
source("moves_anywhere/scripts/project_functions.R")
source("moves_anywhere/scripts/adapt_from_nei.R")
source("moves_anywhere/scripts/adapt_user_tables.R")
source("moves_anywhere/scripts/adapt_hotellinghoursperday.R")

# The run uses scripts/ relative to moves_anywhere; the test runs from the repository root
formals(get_hotelling)$path_nei_hotelling = "moves_anywhere/scripts/reference/nei_hotelling.rds"
failures = character(0)
check = function(ok, label){ if(!isTRUE(ok)){ failures <<- c(failures, label) } }
near = function(a, b, rel) isTRUE(abs(a - b) <= rel * abs(b))
rds = "moves_anywhere/scripts/reference/nei_hotelling.rds"
gh = function(g, y, w = "miles", path = rds) get_hotelling(g, y, w, path)
ref = readRDS(rds)

# Stand-in custom database: one zone per county asked for
dbfile = tempfile(fileext = ".sqlite")
con0 = dbConnect(SQLite(), dbfile)
dbWriteTable(con0, "zone", data.frame(zoneID = c(482010, 481130, 410350, 361090), countyID = c(48201, 48113, 41035, 36109)))
dbDisconnect(con0)
connect = function(type, dbname){ dbConnect(SQLite(), dbfile) }

# A county runspec for geoid g and year y, taken from the NY example
make_run = function(g, y, miles = NULL, trucks = NULL, params = NULL, extra = character(0)){
  d = tempfile("hot"); dir.create(d)
  x = readLines("moves_anywhere/inputs_ny/rs_custom.xml", warn = FALSE)
  x = sub('key="36109"', paste0('key="', g, '"'), x, fixed = TRUE)
  x = sub('<year key="2022"/>', paste0('<year key="', y, '"/>'), x, fixed = TRUE)
  writeLines(x, file.path(d, "rs_custom.xml"))
  if(!is.null(miles)) write_csv(data.frame(yearID = y, sourceTypeID = c(61, 62), VMT = c(1e9, miles)), file.path(d, "_sourcetypeyearvmt.csv"))
  if(!is.null(trucks)) write_csv(data.frame(yearID = y, sourceTypeID = c(61, 62), sourceTypePopulation = c(5e4, trucks)), file.path(d, "_sourcetypeyear.csv"))
  if(!is.null(params)) writeLines(params, file.path(d, "parameters.json"))
  for(f in extra) writeLines("a,b", file.path(d, f))
  d
}
run = function(d) adapt_hotellinghoursperday(.runspec = file.path(d, "rs_custom.xml"), BUCKET = d)
hrs = function(d) read_csv(file.path(d, "_hotellinghoursperday.csv"), show_col_types = FALSE)

# 1. Harris 2020 stated: NEI hours
miles62 = 818633118
h = gh("48201", 2020)
check(near(h$rate * miles62, 15959914.0, 1e-4), "1 Harris 2020 hours")
check(near(h$rate, 0.0194958, 1e-4) && h$source == "county row" && h$years == "2020", "1 Harris 2020 rate/source")
d = make_run("48201", 2020, miles = miles62); run(d)
check(near(sum(hrs(d)$hotellingHoursPerDay) * 365 / 2, 15959914.0, 1e-4), "1 file annual hours")
check(setequal(hrs(d)$dayID, c(5, 2)) && all(hrs(d)$zoneID == 482010) && all(hrs(d)$yearID == 2020), "1 file layout")

# 2. A missing county: national rate
m = ref %>% filter(year == 2020, geoid == "41035") %>% pull(status) %>% unique()
check(identical(m, "missing"), "2 41035 is missing in 2020")
h = gh("41035", 2020)
check(round(h$rate, 6) == 0.005087 && h$source == "national rate", "2 missing county")

# 3. Stated zero: fixture rows
fx = ref %>% filter(geoid == "48201") %>% mutate(status = "stated_zero", rate_per_mile = 0, rate_per_truck = 0)
fxp = tempfile(fileext = ".rds"); saveRDS(fx, fxp)
h = gh("48201", 2020, path = fxp)
check(h$rate == 0 && h$source == "stated zero", "3 stated zero")

# 4. Linear between NEI years
r17 = gh("48201", 2017)$rate; r20 = gh("48201", 2020)$rate
check(near(gh("48201", 2018)$rate, r17 + (r20 - r17) / 3, 1e-9) && gh("48201", 2018)$years == "2017-2020", "4 linear")

# 5. Trucks equals miles in an NEI year
hr = ref %>% filter(geoid == "48201", year == 2020)
trucks62 = hr$trucks62[1]; miles = hr$miles62[1]
check(near(gh("48201", 2020, "trucks")$rate * trucks62, gh("48201", 2020)$rate * miles, 1e-4), "5 trucks = miles")

# 6. "default" writes no file and removes a leftover
d = make_run("48201", 2020, miles = miles62, params = '{"hotelling": "default"}')
writeLines("x", file.path(d, "_hotellinghoursperday.csv")); run(d)
check(!file.exists(file.path(d, "_hotellinghoursperday.csv")), "6 default removes file")
check(read_csv(file.path(d, "_county_inputs.csv"), show_col_types = FALSE)$source == "MOVES default", "6 default sidecar")

# 7. Project run writes nothing
dp = tempfile("hot"); dir.create(dp); invisible(file.copy("moves_anywhere/inputs_project/rs_custom.xml", file.path(dp, "rs_custom.xml")))
write_csv(data.frame(yearID = 2022, sourceTypeID = 62, VMT = 1e9), file.path(dp, "_sourcetypeyearvmt.csv"))
run(dp)
check(!file.exists(file.path(dp, "_hotellinghoursperday.csv")) && !file.exists(file.path(dp, "_county_inputs.csv")), "7 project run")

# 8. Suspect zero: national rate (Dallas 2020)
h = gh("48113", 2020)
check(round(h$rate, 6) == 0.005087 && h$source == "national rate", "8 suspect zero")

# 9. Held years
h15 = gh("48201", 2015); h30 = gh("48201", 2030)
check(round(h15$rate, 6) == 0.011351 && h15$years == "2017 (held)", "9 2015 holds 2017")
check(near(h30$rate, gh("48201", 2023)$rate, 1e-12) && h30$years == "2023 (held)", "9 2030 holds 2023")

# 10. A user table wins
d = make_run("48201", 2020, miles = miles62, extra = "hotellinghoursperday.csv")
writeLines("keep", file.path(d, "_hotellinghoursperday.csv"))
user_tables_state$used = "hotellinghoursperday"; run(d); user_tables_state$used = character(0)
check(identical(readLines(file.path(d, "_hotellinghoursperday.csv")), "keep"), "10 untouched")
check(read_csv(file.path(d, "_county_inputs.csv"), show_col_types = FALSE)$source == "user table", "10 sidecar")

# 11. Daily VMT: no annual file, no output, note names the table
d = make_run("48201", 2020, extra = "sourcetypedayvmt.csv"); run(d)
check(!file.exists(file.path(d, "_hotellinghoursperday.csv")), "11 no file")
check(grepl("sourcetypedayvmt", read_csv(file.path(d, "_county_inputs.csv"), show_col_types = FALSE)$note), "11 note")

# 12. Sidecar after a normal run
d = make_run("48201", 2020, miles = miles62); run(d)
sc = read_csv(file.path(d, "_county_inputs.csv"), show_col_types = FALSE)
check(identical(names(sc), c("table", "source", "note")) && nrow(sc) == 1 && sc$table == "hotellinghoursperday", "12 sidecar")
check(grepl("^2020; weight miles; 159599", sc$note), "12 note")

if(length(failures) > 0){ cat("FAIL:\n", paste0("  ", failures, collapse = "\n"), "\n", sep = ""); quit(status = 1) }
cat("PASS: test_adapt_hotelling.R (12 tests)\n")
