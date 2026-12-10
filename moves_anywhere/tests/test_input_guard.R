# test_input_guard.R ###########################################################
#
# What:      Offline test of the inputs-folder guard (check_input_files in scripts/adapt_functions.R).
# Does:      An unknown name, a structural name and a user "_" file are refused; a rerun after a failed run
#            passes when its "_" files are in _written_by_image.txt; a finished rate folder, a finished
#            project folder and every examples/ folder pass; ".csv.gz" is not matched as a csv; the allow-list matches
#            docs/input_tables.csv.
# Called by: moves_anywhere/tests/test_bad_table.sh and tests/run_gate.sh. Run from the repository root:
#            Rscript moves_anywhere/tests/test_input_guard.R
# Reads:     docs/input_tables.csv, examples/
# Writes:    temporary folders only
# Exits:     0 and prints PASS; 1 and prints what failed
###############################################################################
suppressPackageStartupMessages({ library(dplyr); library(readr); library(stringr) })
source("moves_anywhere/scripts/adapt_functions.R")
failures = character(0)
check = function(ok, label){ if(!isTRUE(ok)){ failures <<- c(failures, label) } }
msg = function(expr){ tryCatch({ expr; "no error" }, error = function(e){ conditionMessage(e) }) }
folder = function(files){ d = tempfile("g_"); dir.create(d); for(f in files){ writeLines("a\n1", file.path(d, f)) }; d }

m = msg(check_input_files(folder(c("avft.csv", "bogus.csv"))))
check(grepl("bogus.csv is not an input table MOVES Anywhere can use. See docs/input_tables.csv.", m, fixed = TRUE), paste("unknown:", m))
m = msg(check_input_files(folder(c("avft.csv", "zone.csv"))))
check(grepl("zone.csv is a table the image builds; remove this file.", m, fixed = TRUE), paste("structural:", m))
m = msg(check_input_files(folder(c("_avft.csv"))))
check(grepl("rename it to avft.csv", m, fixed = TRUE), paste("underscore:", m))
m = msg(check_input_files(folder(c("avft.csv.gz"))))
check(m == "no error", paste("csv.gz is not a csv and is not matched:", m))
m = msg(check_input_files(folder(c("zone.csv", "county.csv"))))
check(grepl("builds", m, fixed = TRUE), paste("two structural files only are still refused:", m))
check(msg(check_input_files(folder(c("AVFT.CSV", "hotellinghoursperday.csv", "starts.csv", "data.csv", "ledger.csv")))) == "no error", "good names refused")
# Finished folders: movesoutput.csv or sums.csv marks a run that finished; image-built tables and "_" files are then allowed
check(msg(check_input_files(folder(c("avft.csv", "zone.csv", "county.csv", "sums.csv", "rateperdistance.csv")))) == "no error", "finished rate folder refused")
check(msg(check_input_files(folder(c("avft.csv", "state.csv", "link.csv", "movesoutput.csv", "_project_inputs.csv", "_county_inputs.csv")))) == "no error", "finished project folder refused")
# Unfinished folder: one structural file is refused (no five-table heuristic), a "_" project note is refused
m = msg(check_input_files(folder(c("avft.csv", "zone.csv", "county.csv", "state.csv", "year.csv", "regioncounty.csv"))))
check(grepl("builds", m, fixed = TRUE), paste("unfinished folder with structural tables:", m))
m = msg(check_input_files(folder(c("avft.csv", "county.csv"))))
check(grepl("builds", m, fixed = TRUE), paste("unfinished folder with one structural file:", m))
m = msg(check_input_files(folder(c("avft.csv", "_project_inputs.csv"))))
check(grepl("rename it to project_inputs.csv", m, fixed = TRUE), paste("unfinished folder with _ file:", m))
# Rerun after a failed or killed run: the image's own "_" files are listed in _written_by_image.txt and pass;
# the list is written by import_table(save = TRUE) and county_note() themselves; an unlisted "_" file is refused
d = folder(c("avft.csv", "sourcetypeyear.csv"))
invisible(capture.output(import_table(data.frame(a = 1), "avft", .custom = "custom", save = TRUE, volume = d)))
county_note(BUCKET = d, reset = TRUE); county_note("hotellinghoursperday", "national rate", "x", BUCKET = d)
check(setequal(readLines(file.path(d, "_written_by_image.txt")), c("_avft.csv", "_county_inputs.csv")), "image list not written")
check(!file.exists(file.path(d, "movesoutput.csv")), "failed-run folder must be unfinished")
m = msg(check_input_files(d)); check(m == "no error", paste("rerun after failed run refused:", m))
writeLines("a
1", file.path(d, "_sourcetypeyear.csv"))
m = msg(check_input_files(d))
check(grepl("rename it to sourcetypeyear.csv", m, fixed = TRUE), paste("unlisted _ file after failed run:", m))
# Every examples/ folder
ex = list.dirs("examples", recursive = TRUE)
ex = ex[basename(ex) == "inputs"]
check(length(ex) >= 6, "examples/ folders not found")
for(d in ex){ m = msg(check_input_files(d)); check(m == "no error", paste(d, m)) }
# The allow-list equals docs/input_tables.csv
tb = read_csv("docs/input_tables.csv", show_col_types = FALSE)$table
check(setequal(c(input_table_names, structural_table_names), tb), paste("allow-list differs:", paste(setdiff(tb, c(input_table_names, structural_table_names)), collapse = ","), paste(setdiff(c(input_table_names, structural_table_names), tb), collapse = ",")))

if(length(failures) > 0){ cat("FAIL:\n", paste0("  ", failures, collapse = "\n"), "\n"); quit(status = 1) }
cat("PASS: input guard (", length(ex), "examples folders )\n")
