# test_input_guard.R ###########################################################
#
# What:      Offline test of the inputs-folder guard (check_input_files in scripts/adapt_functions.R).
# Does:      An unknown name, a structural name and a user "_" file are refused; a finished rate folder, a finished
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
# Finished folders: a rate run (sums.csv + image-built tables) and a project run (_project_inputs.csv)
check(msg(check_input_files(folder(c("avft.csv", "zone.csv", "county.csv", "sums.csv", "rateperdistance.csv")))) == "no error", "finished rate folder refused")
check(msg(check_input_files(folder(c("avft.csv", "state.csv", "link.csv", "_project_inputs.csv", "_county_inputs.csv")))) == "no error", "finished project folder refused")
# Every examples/ folder
ex = unique(dirname(list.files("examples", pattern = "[.]csv$", recursive = TRUE, full.names = TRUE)))
check(length(ex) >= 6, "examples/ folders not found")
for(d in ex){ m = msg(check_input_files(d)); check(m == "no error", paste(d, m)) }
# The allow-list equals docs/input_tables.csv
tb = read_csv("docs/input_tables.csv", show_col_types = FALSE)$table
check(setequal(c(input_table_names, structural_table_names), tb), paste("allow-list differs:", paste(setdiff(tb, c(input_table_names, structural_table_names)), collapse = ","), paste(setdiff(c(input_table_names, structural_table_names), tb), collapse = ",")))

if(length(failures) > 0){ cat("FAIL:\n", paste0("  ", failures, collapse = "\n"), "\n"); quit(status = 1) }
cat("PASS: input guard (", length(ex), "examples folders )\n")
