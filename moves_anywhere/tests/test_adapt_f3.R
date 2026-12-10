# test_adapt_f3.R ##############################################################
#
# What:      Offline test of F3: starts tables, daily VMT and the importer slots.
# Does:      (1) the 4 starts tables: a user file gives _<table>.csv with the same rows; (2) a daily VMT file
#            gives _sourcetypedayvmt.csv and no _sourcetypeyearvmt.csv; (3) two VMT forms are refused;
#            (4) a generated importer.xml carries the HPMSVtypeYear, HPMSVtypeDay and SourceTypeDayVMT slots.
# Called by: Developer tool. Run from the repository root: Rscript moves_anywhere/tests/test_adapt_f3.R
# Reads:     moves_anywhere/inputs_ny/rs_custom.xml, scripts/importer.R, scripts/importer_template.xml
# Writes:    temporary folders only
# Exits:     0 and prints PASS; 1 and prints what failed
###############################################################################
suppressPackageStartupMessages({ library(dplyr); library(readr); library(tidyr); library(xml2) })
source("moves_anywhere/scripts/adapt_functions.R")
source("moves_anywhere/scripts/adapt_starts.R")
# adapt_vmt2 truncates the other VMT tables in MariaDB at the end; offline, stub the database calls out
vmt_src = paste(readLines("moves_anywhere/scripts/adapt_vmt2.R"), collapse = "
")
vmt_src = sub("custom = connect(\"mariadb\", .custom)", "custom = NULL", vmt_src, fixed = TRUE)
vmt_src = sub("for(i in items_to_drop){ DBI::dbExecute(custom, statement = paste0(\"TRUNCATE TABLE \", i, \";\")) }", "NULL", vmt_src, fixed = TRUE)
vmt_src = sub("dbDisconnect(custom)", "NULL", vmt_src, fixed = TRUE)
stopifnot(!grepl("TRUNCATE", vmt_src, fixed = TRUE))
eval(parse(text = vmt_src))
source("moves_anywhere/scripts/importer.R")
failures = character(0)
check = function(ok, label){ if(!isTRUE(ok)){ failures <<- c(failures, label) } }
msg = function(expr){ tryCatch({ expr; "no error" }, error = function(e){ conditionMessage(e) }) }
root = getwd()
runspec = normalizePath("moves_anywhere/inputs_ny/rs_custom.xml")
source_dir = normalizePath("moves_anywhere/scripts")
inside = function(files, fun){
  d = tempfile("f3_"); dir.create(file.path(d, "inputs"), recursive = TRUE)
  for(n in names(files)){ write_csv(files[[n]], file.path(d, "inputs", n)) }
  setwd(d); on.exit(setwd(root))
  r = msg(capture.output(fun()))
  list(dir = d, msg = r, has = function(f) file.exists(file.path(d, "inputs", f)),
       read = function(f) read_csv(file.path(d, "inputs", f), show_col_types = FALSE))
}

# 1. The four starts tables
starts = list(
  starts = tibble(hourDayID = c(15, 25, 35), monthID = 1, yearID = 2022, ageID = 0, zoneID = 361090,
                  sourceTypeID = c(21, 31, 32), starts = c(10.5, 20.5, 30.5), StartsCV = 0, isUserInput = "Y"),
  startshourfraction = tibble(dayID = c(2, 2, 5), hourID = c(1, 2, 3), sourceTypeID = 21, allocationFraction = c(0.2, 0.3, 0.5)),
  startsperday = tibble(dayID = c(2, 5, 5), sourceTypeID = c(21, 21, 31), startsPerDay = c(3.5, 4.5, 5.5)),
  startsperdaypervehicle = tibble(dayID = c(2, 5, 5), sourceTypeID = c(21, 21, 31), startsPerDayPerVehicle = c(3.5, 4.5, 5.5)))
for(tb in names(starts)){
  r = inside(setNames(list(starts[[tb]]), paste0(tb, ".csv")), function() get(paste0("adapt_", tb))(.runspec = runspec))
  check(r$msg == "no error", paste(tb, "errors:", r$msg))
  check(r$has(paste0("_", tb, ".csv")), paste(tb, ": no _ file written"))
  if(r$has(paste0("_", tb, ".csv"))){
    check(nrow(r$read(paste0("_", tb, ".csv"))) == 3, paste(tb, ": _ file has different rows"))
  }
}

# 2. A daily VMT table gives _sourcetypedayvmt.csv and no yearly file
dayvmt = tibble(yearID = 2022, monthID = 1, dayID = c(2, 5, 5), sourceTypeID = c(21, 21, 31), VMT = c(1e5, 2e5, 3e5))
r = inside(list(sourcetypedayvmt.csv = dayvmt), function() adapt_vmt2(.runspec = runspec))
check(r$msg == "no error", paste("daily VMT errors:", r$msg))
check(r$has("_sourcetypedayvmt.csv") && nrow(r$read("_sourcetypedayvmt.csv")) == 3, "daily VMT: no _sourcetypedayvmt.csv with 3 rows")
check(!r$has("_sourcetypeyearvmt.csv"), "daily VMT: a yearly file was written")

# 3. Two VMT forms are refused
yearvmt = tibble(yearID = 2022, sourceTypeID = c(21, 31), VMT = c(1e6, 2e6))
r = inside(list(sourcetypedayvmt.csv = dayvmt, sourcetypeyearvmt.csv = yearvmt), function() adapt_vmt2(.runspec = runspec))
check(grepl("give one VMT table only", r$msg, fixed = TRUE), paste("two VMT forms not refused:", r$msg))
check(!r$has("_sourcetypedayvmt.csv") && !r$has("_sourcetypeyearvmt.csv"), "two VMT forms: a _ file was written")

# 4. importer.xml carries each slot when its file exists
d = tempfile("f3imp_"); dir.create(d)
invisible(file.copy(runspec, d))
for(f in c("hpmsvtypeyear", "hpmsvtypeday", "sourcetypeyearvmt", "sourcetypedayvmt")){ writeLines("a,b", file.path(d, paste0("_", f, ".csv"))) }
out = create_importer(BUCKET = d, SOURCE = source_dir, dir = "/cat")
imp = xml_find_first(read_xml(out), "/moves/importer")
for(pair in list(c("HPMSVtypeYear", "_hpmsvtypeyear.csv"), c("HPMSVtypeDay", "_hpmsvtypeday.csv"),
                 c("SourceTypeYearVMT", "_sourcetypeyearvmt.csv"), c("SourceTypeDayVMT", "_sourcetypedayvmt.csv"))){
  fn = xml_text(xml_find_first(imp, paste0("./vehicletypevmt/parts/", pair[1], "/filename")))
  check(!is.na(fn) && endsWith(fn, pair[2]), paste("importer slot", pair[1], "missing or wrong:", fn))
}

if(length(failures) > 0){ cat("FAIL:\n", paste0("  ", failures, collapse = "\n"), "\n"); quit(status = 1) }
cat("PASS: F3 starts tables, daily VMT, one VMT form, importer slots\n")
