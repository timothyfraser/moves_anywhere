# task_adapt.R ################################################################
#
# What:      Runs the adapt protocol: adapts the MOVES input tables for this run.
# Does:      Sources adapt_functions.R and each adapt_*.R script, then runs their adapt_*()
#            functions in order on the runspec, from identifiers to climate. Each group runs
#            inside run_adapter(): on an error it writes /cat/run/stop_reason ("adapt failed on
#            <name>: <first error line>"), prints the full error, and exits with status 1.
#            First it checks every csv in inputs/ (check_input_files).
#            Project-scale runs (MOVES domain PROJECT) also run project_check and project_check_im,
#            adapt the age distribution from env PROJECT_AGES (adapt_projectage.R), and delete the
#            county-only tables _link, _linksourcetypehour, _driveschedulesecondlink, _offnetworklink,
#            _opmodedistribution and _project_inputs (.csv).
# Called by: launch.sh, step 6 of launch.sh
# Reads:     EPA_MOVES_Model/rs_custom.xml; inputs/; the MOVES default database named in the runspec
# Writes:    adapted tables as files in inputs/ (through the adapt_* scripts);
#            /cat/run/stop_reason if an adapter fails
# Needs:     scripts/adapt_functions.R, scripts/adapt_*.R;
#            packages catr, DBI, RMariaDB, dplyr, readr
###############################################################################

# Script to get a vector of csvs

# Testing values
# FOLDER=paste0(rstudioapi::getActiveProject(), "/moves_anywhere")
# BUCKET=paste0(rstudioapi::getActiveProject(), "/moves_anywhere/inputs_ny")
# R

# Message start
cat("\n\n---ADAPTING INPUT TABLES------------------\n")

# Runtime Variables
FOLDER="/cat/"
BUCKET="inputs"
.runspec = "EPA_MOVES_Model/rs_custom.xml"
.volume=BUCKET

# Set working directory to /cat/
setwd(FOLDER)

# Load packages
library(catr, warn.conflicts = FALSE,  quietly = TRUE)
library(DBI, warn.conflicts = FALSE, quietly = TRUE)
library(RMariaDB, warn.conflicts = FALSE,  quietly = TRUE)
library(dplyr, warn.conflicts = FALSE, quietly = TRUE)
library(readr, warn.conflicts = FALSE, quietly = TRUE)
# Load functions
source("scripts/adapt_functions.R")
# Project-scale helpers (MOVES domain PROJECT: road links, one hour); used only when the runspec asks for it
source("scripts/project_functions.R")

# First useful line of an error message: no cli bullets, ANSI colour codes or backticks; "" if none
adapt_first_line = function(msg){
  lines = strsplit(msg, "\n")[[1]]
  lines = gsub("\033[[][0-9;]*m", "", lines)
  lines = gsub("`", "", lines)
  lines = sub("^[[:space:]]*([ix!*v]|\u2139|\u2716|\u2714|\u2022)[[:space:]]+", "", lines)
  lines = trimws(gsub("[[:space:]]+", " ", lines))
  lines = lines[nzchar(lines)]
  if(length(lines) == 0) "" else lines[1]
}

# conditionMessage() that cannot itself fail. A malformed condition (seen once on Cloud MOVES, 2026-11-19: the handler
# died with "VECTOR_ELT() can only be applied to a 'list', not a 'NULL'" and the real cause was lost) falls back to
# the printed condition, so the log always says what went wrong.
adapt_safe_message = function(e){
  out = tryCatch(conditionMessage(e), error = function(e2) NULL)
  if(is.null(out) || !length(out)){
    out = tryCatch(paste(utils::capture.output(print(e)), collapse = "
"), error = function(e2) "unreadable error")
  }
  paste(as.character(out), collapse = "
")
}

# Short reason for a failed adapter: the innermost cause of the error, else the outer message
adapt_reason = function(e){
  inner = e
  while(!is.null(inner$parent) && inherits(inner$parent, "condition")){ inner = inner$parent }
  out = adapt_first_line(adapt_safe_message(inner))
  if(!nzchar(out)){ out = adapt_first_line(adapt_safe_message(e)) }
  if(!nzchar(out)){ out = "failed before MOVES started; there is no MOVES log" }
  out
}

# Run one adapter group; on error, record why and stop the run with status 1 (read by launch.sh)
run_adapter = function(name, expr){
  tryCatch(force(expr), error = function(e){
    full = adapt_safe_message(e)
    msg = paste0("adapt failed on ", name, ": ", adapt_reason(e))
    msg = substr(msg, 1, 110)
    if(dir.exists("/cat/run")){ writeLines(msg, "/cat/run/stop_reason", sep = "") }
    message(paste0("ERROR: adapt failed on ", name, ": ", gsub("[[:space:]]*\n[[:space:]]*", " | ", full)))
    quit(save = "no", status = 1)
  })
}

# PROJECT RUNSPEC (project-scale runs only) ######
# MOVES refuses a project runspec with more than one hour, day or month but still exits 0,
# so the rules are checked here, before anything else runs.
if(is_project(.runspec)){
  cat("

---PROJECT RUNSPEC-----------------------
")
  run_adapter("project runspec", project_check(.runspec = .runspec, BUCKET = BUCKET))
}

# INPUT FILE GUARD ###############################
# Stops on any csv that is not a known input table, a structural table, or an adapted "_" file (docs/input_tables.csv)
run_adapter("input files", check_input_files(BUCKET))

# County runs: start the list of inputs filled in by NEI or default (read by task_summarize.R)
if(!is_project(.runspec)){ county_note(BUCKET = BUCKET, reset = TRUE) }

# IDENTIFIERS ####################################
cat("\n\n---IDENTIFER TABLES----------------------\n")
run_adapter("adapt_ids", {
  source("scripts/adapt_ids.R")
  adapt_ids(.runspec = .runspec)
})

## FUEL ###############################################
cat("\n\n---FUELS----------------------------------\n")
run_adapter("fuel", {
  source("scripts/adapt_fuel.R")
  adapt_fuelformulation(.runspec = .runspec)
  adapt_fuelsupply(.runspec = .runspec)
  adapt_fuelusagefraction(.runspec = .runspec)
  adapt_avft(.runspec = .runspec)
})


# SOURCETYPE YEAR #################################
cat("\n\n---VEHICLE POPULATION TABLES----------------------\n")

# Skip using raw defaults
# source("scripts/adapt_sourcetypeyear.R")
# adapt_sourcetypeyear(.runspec = .runspec)

# Instead, adapt from NEI MOVES Input data
run_adapter("sourcetypeyear", {
  source("scripts/adapt_from_nei.R")
  source("scripts/adapt_sourcetypeyear2.R")
  adapt_sourcetypeyear2(.runspec = .runspec)
})


# VMT #################################
cat("\n\n---VEHICLE VMT TABLES----------------------\n")

# Skip using raw defaults
# source("scripts/adapt_vmt.R")
# adapt_vmt(.runspec = .runspec)

# Instead adapt from NEI MOVES Input data
run_adapter("vmt", {
  source("scripts/adapt_from_nei.R")
  source("scripts/adapt_vmt2.R")
  adapt_vmt2(.runspec = .runspec)
})



# VMT FRACTIONS ########################################
cat("\n\n---VMT FRACTION TABLES----------------------\n")
run_adapter("vmtfraction", {
  source("scripts/adapt_vmtfraction.R")
  adapt_dayvmtfraction(.runspec = .runspec)
  adapt_hourvmtfraction(.runspec = .runspec)
  adapt_monthvmtfraction(.runspec = .runspec)
})

## AGE DISTRIBUTION ####################################
cat("\n\n---AGE DISTRIBUTION TABLES----------------------\n")
run_adapter("sourcetypeagedistribution", {
  source("scripts/adapt_sourcetypeagedistribution.R")  
  adapt_sourcetypeagedistribution(.runspec = .runspec)
})


## SPEED DISTRIBUTION ##################################
cat("\n\n---AVG SPEED DISTRIBUTION TABLES----------------------\n")
run_adapter("avgspeeddistribution", {
  source("scripts/adapt_avgspeeddistribution.R")
  adapt_avgspeeddistribution(.runspec = .runspec)
})


## ROADTYPE VMT ########################################
cat("\n\n---ROADTYPE DISTRIBUTION TABLES-----------------------\n")
run_adapter("roadtypedistribution", {
  source("scripts/adapt_roadtypedistribution.R")
  adapt_roadtypedistribution(.runspec = .runspec)
})


## USER TABLES (plain <table>.csv files without an adapter of their own) ###
cat("\n\n---USER-SUPPLIED TABLES--------------------------\n")
run_adapter("usertables", {
  source("scripts/adapt_user_tables.R")
  adapt_user_tables(.runspec = .runspec)
})


## STARTS ##############################################
cat("\n\n---STARTS TABLES-----------------------------\n")
run_adapter("starts", {
  source("scripts/adapt_starts.R")
  adapt_startshourfraction(.runspec = .runspec)
  adapt_starts(.runspec = .runspec)
  adapt_startsperday(.runspec = .runspec)
  adapt_startsperdaypervehicle(.runspec = .runspec)
})

run_adapter("startsopmodedistribution", {
  source("scripts/adapt_startsopmodedistribution.R")
  adapt_startsopmodedistribution(.runspec = .runspec)
})


## HOTELLING ############################################
cat("\n\n---HOTELLING TABLES-----------------------\n")
run_adapter("hotelling", {
  source("scripts/adapt_hotellingactivitydistribution.R")
  adapt_hotellingactivitydistribution(.runspec = .runspec)
  source("scripts/adapt_from_nei.R")
  source("scripts/adapt_hotellinghoursperday.R")
  adapt_hotellinghoursperday(.runspec = .runspec, BUCKET = BUCKET)
})


## IDLING ##############################################
cat("\n\n---IDLING TABLES--------------------------\n")
run_adapter("totalidlefraction", {
  source("scripts/adapt_totalidlefraction.R")
  adapt_totalidlefraction(.runspec = .runspec)
})

## IM PROGRAMS ##########################################
cat("\n\n---IM PROGRAM TABLES------------------------\n")
run_adapter("imcoverage", {
  source("scripts/adapt_imcoverage.R")
  adapt_imcoverage(.runspec = .runspec)
})

## CLIMATE ##############################################
cat("\n\n---CLIMATE TABLES---------------------------\n")
run_adapter("zonemonthhour", {
  source("scripts/adapt_zonemonthhour.R")
  adapt_zonemonthhour(.runspec = .runspec)
})


## PROJECT LINKS (project-scale runs only) ###############
# Runs last: the link defaults are built from the county tables written above.
if(is_project(.runspec)){
  cat("

---PROJECT LINK TABLES----------------------
")
  # Start clean, so a table left by an earlier run in this folder is never loaded
  unlink(paste0(BUCKET, "/_", c("link", "linksourcetypehour", "driveschedulesecondlink",
                                "offnetworklink", "opmodedistribution", "project_inputs"), ".csv"))
  # A county with no I/M programme cannot pass MOVES's own validation: say so now
  run_adapter("project runspec", project_check_im(.runspec = .runspec, BUCKET = BUCKET))
  # Ages first: the off-network soak default reads the same table as MOVES
  run_adapter("vehicle ages", {
    source("scripts/adapt_projectage.R")
    adapt_projectage(.runspec = .runspec, BUCKET = BUCKET)
  })
  run_adapter("link", {
    source("scripts/adapt_link.R")
    adapt_link(.runspec = .runspec, BUCKET = BUCKET)
    adapt_linksourcetypehour(.runspec = .runspec, BUCKET = BUCKET)
    adapt_driveschedulesecondlink(.runspec = .runspec, BUCKET = BUCKET)
  })
  run_adapter("offnetwork", {
    source("scripts/adapt_offnetwork.R")
    adapt_offnetworklink(.runspec = .runspec, BUCKET = BUCKET)
    adapt_opmodedistribution(.runspec = .runspec, BUCKET = BUCKET)
  })
}

## CLEANUP ############################################
gc() # clear cache
cat("\n---done!---------------------------\n")


# Close
q(save = "no")
