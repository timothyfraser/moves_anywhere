# test_adapt_user_tables.R #####################################################
#
# What:      Offline test of the generic user-table adapter (scripts/adapt_user_tables.R).
# Does:      For each of the 10 tables: a good file gives inputs/_<table>.csv with the same rows; a bad
#            column is refused by name; another county's rows (zone/year) are refused; no file means no
#            _ file. Also: a fips column is accepted and filters; a project run with a file stops.
# Called by: Developer tool and tests/run_gate.sh. Not part of a run.
#            Run from the repository root: Rscript moves_anywhere/tests/test_adapt_user_tables.R
# Reads:     moves_anywhere/inputs_ny/rs_custom.xml (county 36109, year 2022), inputs_project/rs_custom.xml
# Writes:    temporary folders only
# Exits:     0 and prints PASS; 1 and prints what failed
###############################################################################

suppressPackageStartupMessages({ library(dplyr); library(readr) })
source("moves_anywhere/scripts/adapt_functions.R")
source("moves_anywhere/scripts/project_functions.R")
source("moves_anywhere/scripts/adapt_user_tables.R")

failures = character(0)
check = function(ok, label){ if(!isTRUE(ok)){ failures <<- c(failures, label) } }
msg = function(expr){ tryCatch({ expr; "no error" }, error = function(e){ conditionMessage(e) }) }

root = getwd()
runspec = normalizePath("moves_anywhere/inputs_ny/rs_custom.xml")
runspec_project = normalizePath("moves_anywhere/inputs_project/rs_custom.xml")
ref = read_csv("moves_anywhere/scripts/reference/user_table_columns.csv", show_col_types = FALSE)

# Three rows of marker values in MOVES's column case; zoneID and yearID are this run's
make = function(tb, zone = 361090, year = 2022){
  cols = ref %>% filter(table == tb) %>% arrange(ordinal) %>% pull(column)
  d = as.data.frame(lapply(cols, function(cn) c(1, 2, 3) + 0.5))
  names(d) = cols
  if("zoneID" %in% cols){ d$zoneID = zone }
  if("yearID" %in% cols){ d$yearID = year }
  # distinct keys so distinct() keeps all rows
  d[[cols[!cols %in% c("zoneID", "yearID")][1]]] = c(1, 2, 3)
  d
}

run_in = function(tb, data, .rs = runspec, file = paste0(tb, ".csv")){
  d = tempfile("ut_"); dir.create(file.path(d, "inputs"), recursive = TRUE)
  if(!is.null(data)){ write_csv(data, file.path(d, "inputs", file)) }
  setwd(d); on.exit(setwd(root))
  out = character(0)
  m = msg(out <- capture.output(adapt_user_table(tb, .runspec = .rs)))
  o = file.path(d, "inputs", paste0("_", tb, ".csv"))
  list(msg = m, out = if(file.exists(o)) read_csv(o, show_col_types = FALSE) else NULL, log = out)
}

for(tb in user_tables){
  good = make(tb)
  # 1. good file
  r = run_in(tb, good)
  check(r$msg == "no error", paste(tb, "good file errors:", r$msg))
  check(!is.null(r$out) && isTRUE(all.equal(as.data.frame(r$out), good, check.attributes = FALSE)), paste(tb, "good: _ file differs from input"))
  check(any(grepl(paste0("---used your table:   ", tb, " [3 x ", ncol(good), "] "), r$log, fixed = TRUE)), paste(tb, "good: log line missing"))
  # lower-case header and a fips column are accepted
  low = good; names(low) = tolower(names(low)); low$fips = 36109
  r = run_in(tb, low)
  check(r$msg == "no error" && !is.null(r$out) && nrow(r$out) == 3 && identical(names(r$out), names(good)), paste(tb, "lower-case + fips file not accepted:", r$msg))
  # fips of another county leaves no rows
  other = good; other$fips = 36001
  r = run_in(tb, other)
  check(grepl("no rows for this run", r$msg) && is.null(r$out), paste(tb, "another county's fips not refused:", r$msg))
  # 2. bad column
  bad = good; bad$bogus = 1
  r = run_in(tb, bad)
  check(grepl("column bogus is not in MOVES table", r$msg) && grepl(tb, r$msg) && is.null(r$out), paste(tb, "bad column not refused by name:", r$msg))
  # missing column
  miss = good[, -ncol(good), drop = FALSE]
  r = run_in(tb, miss)
  check(grepl(paste0("column ", names(good)[ncol(good)], " is missing"), r$msg), paste(tb, "missing column not refused:", r$msg))
  # 3. another county's rows (zone or year, where the table has them)
  if("zoneID" %in% names(good)){
    r = run_in(tb, make(tb, zone = 360010))
    check(grepl("no rows for this run", r$msg) && is.null(r$out), paste(tb, "another county's zone not refused:", r$msg))
  }
  if("yearID" %in% names(good)){
    r = run_in(tb, make(tb, year = 1999))
    check(grepl("no rows for this run", r$msg) && is.null(r$out), paste(tb, "another year not refused:", r$msg))
  }
  # 4. no file, no _ file
  r = run_in(tb, NULL)
  check(r$msg == "no error" && is.null(r$out), paste(tb, "no file: _ file made or error:", r$msg))
  # 5. project run with the file
  r = run_in(tb, good, .rs = runspec_project)
  check(grepl(paste0(tb, ".csv: user ", tb, " is supported for county runs only"), r$msg) && is.null(r$out), paste(tb, "project run not refused:", r$msg))
}

# Wrapper runs every table; two tables at once both land
d = tempfile("ut_all_"); dir.create(file.path(d, "inputs"), recursive = TRUE)
for(tb in c("idledayadjust", "startsmonthadjust")){ write_csv(make(tb), file.path(d, "inputs", paste0(tb, ".csv"))) }
setwd(d); invisible(capture.output(used <- adapt_user_tables(.runspec = runspec))); setwd(root)
check(setequal(dir(file.path(d, "inputs"), pattern = "^_.*[.]csv$"), c("_idledayadjust.csv", "_startsmonthadjust.csv", "_county_inputs.csv")), "adapt_user_tables did not write exactly the two files (plus the county note sidecar)")
check(setequal(used, c("idledayadjust", "startsmonthadjust")) && user_table_used("idledayadjust") && !user_table_used("hotellinghoursperday"), "adapt_user_tables result not recorded")
check(setequal(readLines(file.path(d, "inputs", "_written_by_image.txt")), c("_idledayadjust.csv", "_startsmonthadjust.csv", "_county_inputs.csv")), "image file list not written")

# Refusal list: a listed table stops with its reason
user_table_refusals = data.frame(table = "idledayadjust", reason = "MOVES says no", stringsAsFactors = FALSE)
r = run_in("idledayadjust", make("idledayadjust"))
check(grepl("MOVES says no", r$msg), "refusal list not applied")

# Warnings: month tables in a year-aggregated run; starts.csv with other starts tables
rs_year = readLines(runspec, warn = FALSE)
check(any(grepl('aggregateBy key="Year"', rs_year, ignore.case = TRUE)), "test runspec is not year-aggregated")
run_warn = function(tbs, .rs){
  d = tempfile("ut_w_"); dir.create(file.path(d, "inputs"), recursive = TRUE)
  for(tb in tbs){ write_csv(make(tb), file.path(d, "inputs", paste0(tb, ".csv"))) }
  setwd(d); on.exit(setwd(root))
  log = capture.output(invisible(adapt_user_tables(.runspec = .rs)))
  side = file.path(d, "inputs", "_county_inputs.csv")
  list(log = log, side = if(file.exists(side)) read_csv(side, show_col_types = FALSE) else NULL)
}
r = run_warn(c("hotellingmonthadjust", "startsmonthadjust", "idlemonthadjust"), runspec)
check(any(grepl("---note: hotellingmonthadjust has no effect when results are aggregated by year; MOVES resets it to 1 (PreAggYEAR.sql). Aggregate by month to use it.", r$log, fixed = TRUE)), "year warning for hotellingmonthadjust missing")
check(any(grepl("---note: startsmonthadjust has no effect", r$log, fixed = TRUE)), "year warning for startsmonthadjust missing")
check(any(grepl("---note: idlemonthadjust is averaged", r$log, fixed = TRUE)), "year note for idlemonthadjust missing")
check(!is.null(r$side) && sum(grepl("aggregated by year|averaged over", r$side$note)) == 3, "year notes not in the county sidecar")
rs_month = tempfile(fileext = ".xml")
writeLines(sub('aggregateBy key="Year"', 'aggregateBy key="Month"', sub('outputtimestep value="Year"', 'outputtimestep value="Month"', sub('units="Years"', 'units="Months"', rs_year, ignore.case = TRUE), ignore.case = TRUE), ignore.case = TRUE), rs_month)
r = run_warn(c("hotellingmonthadjust", "startsmonthadjust"), rs_month)
check(!any(grepl("---note:", r$log)), "month-aggregated run got a month-table note")
r = run_warn(c("startsmonthadjust"), runspec)
r$log = NULL
d = tempfile("ut_s_"); dir.create(file.path(d, "inputs"), recursive = TRUE)
for(tb in c("starts", "startsperday", "startshourfraction")){ write_csv(data.frame(zoneID = 361090, x = 1), file.path(d, "inputs", paste0(tb, ".csv"))) }
setwd(d); log = capture.output(notes <- user_table_warnings(.runspec = runspec, used = character(0))); setwd(root)
check(any(grepl("---note: starts.csv replaces MOVES's starts calculation; startshourfraction, startsperday are not used.", log, fixed = TRUE)) || any(grepl("---note: starts.csv replaces MOVES's starts calculation; startsperday, startshourfraction are not used.", log, fixed = TRUE)), "starts.csv warning missing")
d = tempfile("ut_s2_"); dir.create(file.path(d, "inputs"), recursive = TRUE)
write_csv(data.frame(zoneID = 361090, x = 1), file.path(d, "inputs", "starts.csv"))
setwd(d); log = capture.output(user_table_warnings(.runspec = runspec, used = character(0))); setwd(root)
check(!any(grepl("---note:", log)), "starts.csv alone got a note")

setwd(root)
if(length(failures) > 0){
  cat("FAIL:\n", paste0(" - ", failures, collapse = "\n"), "\n"); quit(status = 1)
}
cat("PASS: test_adapt_user_tables.R (", length(user_tables), "tables)\n")
