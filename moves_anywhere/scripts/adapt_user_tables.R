# adapt_user_tables.R #########################################################
#
# What:      Generic adapter for the MOVES input tables a user may supply as plain <table>.csv
#            files and that have no adapter of their own.
# Does:      For each table in user_tables: if inputs/<table>.csv exists, checks its columns against
#            scripts/reference/user_table_columns.csv (case-insensitive; fip/fips are filter-only
#            and dropped), keeps the rows for the run's county zone and year, renames the columns
#            to MOVES's case and imports the table (writes inputs/_<table>.csv). No file means
#            nothing is done and MOVES uses its defaults. A project run with any of these files
#            stops: they are supported for county runs only.
# Called by: task_adapt.R, through run_adapter("usertables", ...), before STARTS and HOTELLING
# Reads:     inputs/<table>.csv (optional), EPA_MOVES_Model/rs_custom.xml (the runspec),
#            scripts/reference/user_table_columns.csv
# Writes:    inputs/_<table>.csv
# Needs:     adapt_functions.R (get_changes, get_is_custom, get_data, import_table), catr, dplyr,
#            readr; project_functions.R (is_project), when sourced
###############################################################################

user_tables = c("hotellinghoursperday", "hotellinghourfraction", "hotellingagefraction", "hotellingmonthadjust",
                "idledayadjust", "idlemodelyeargrouping", "idlemonthadjust", "onroadretrofit",
                "startsageadjustment", "startsmonthadjust")

# Tables MOVES rejects even with correct columns: table, MOVES's message. Empty now; filled after the real runs.
user_table_refusals = data.frame(table = character(0), reason = character(0), stringsAsFactors = FALSE)

# Where the column reference lives: next to this script when it was source()d (resolved now, so a later setwd()
# does not matter), else under scripts/ from the working directory
user_table_reference_here = tryCatch(normalizePath(file.path(dirname(sys.frame(1)$ofile), "reference", "user_table_columns.csv"),
                                                   mustWork = FALSE), error = function(e) NA_character_)
user_table_reference = function(){
  cands = c(user_table_reference_here, "scripts/reference/user_table_columns.csv",
            "moves_anywhere/scripts/reference/user_table_columns.csv")
  hit = cands[!is.na(cands) & file.exists(cands)]
  if(length(hit) == 0){ stop("scripts/reference/user_table_columns.csv not found") }
  hit[1]
}

#' Adapt one user-supplied table
#' @param tablename lower-case MOVES table name
#' @param .runspec path to the run's runspec (XML)
adapt_user_table = function(tablename, .runspec = "EPA_MOVES_Model/rs_custom.xml"){
  BUCKET = "inputs"
  tablename = tolower(tablename)
  files = get_changes(BUCKET)
  f = get_is_custom(files, table = tablename)
  if(!isTRUE(f$is_custom)){ return(invisible(NULL)) }
  fname = basename(f$changes)

  # Project runs: county only
  if(exists("is_project") && is_project(.runspec)){
    stop(fname, ": user ", tablename, " is supported for county runs only", call. = FALSE)
  }
  # Tables MOVES itself refuses
  refused = user_table_refusals[user_table_refusals$table == tablename, "reason"]
  if(length(refused) > 0){ stop(fname, ": ", refused[1], call. = FALSE) }

  rs = catr::translate_rs(.runspec = .runspec)
  .custom = rs$defaultdbname
  .geoidchar = stringr::str_pad(rs$geoid, width = 5, side = "left", pad = "0")
  .zone = as.numeric(.geoidchar) * 10
  .year = as.numeric(rs$year)

  ref = readr::read_csv(user_table_reference(), show_col_types = FALSE) %>%
    dplyr::filter(tolower(table) == tablename) %>% dplyr::arrange(ordinal)
  want = ref$column
  data = get_data(changes = f$changes, .geoidchar = .geoidchar)  # lower-cases names, filters fip/fips
  data = data[, !names(data) %in% c("fip", "fips"), drop = FALSE]

  # Columns
  expected = paste(want, collapse = ", ")
  extra = setdiff(names(data), tolower(want))
  if(length(extra) > 0){
    stop(fname, ": column ", extra[1], " is not in MOVES table ", tablename, "; expected: ", expected, call. = FALSE)
  }
  absent = setdiff(tolower(want), names(data))
  if(length(absent) > 0){
    stop(fname, ": column ", want[match(absent[1], tolower(want))], " is missing from MOVES table ", tablename,
         "; expected: ", expected, call. = FALSE)
  }

  # Rows for this run's county, zone and year
  n_in = nrow(data)
  if("zoneid" %in% names(data)){ data = data[data$zoneid %in% .zone, , drop = FALSE] }
  if("yearid" %in% names(data)){ data = data[data$yearid %in% .year, , drop = FALSE] }
  if(nrow(data) == 0){
    stop(fname, ": no rows for this run (county ", .geoidchar, ", zone ", .zone, ", year ",
         paste(.year, collapse = ", "), ") among its ", n_in, " rows", call. = FALSE)
  }

  # MOVES's column case, in MOVES's order
  data = data[, tolower(want), drop = FALSE]
  names(data) = want

  # import_table prints its own "imported custom table" line; ours replaces it
  invisible(utils::capture.output(
    import_table(data = data, tablename = tablename, .custom = .custom, adapt = FALSE, save = TRUE, volume = BUCKET)))
  cat(paste0("\n---used your table:   ", tablename, counter(data)), "\n")
  invisible(data)
}

#' Adapt every user-supplied table of the list
#' @param .runspec path to the run's runspec (XML)
adapt_user_tables = function(.runspec = "EPA_MOVES_Model/rs_custom.xml"){
  used = character(0)
  for(tb in user_tables){ if(!is.null(adapt_user_table(tb, .runspec = .runspec))){ used = c(used, tb) } }
  user_tables_state$used = used
  user_table_warnings(.runspec = .runspec, used = used)
  invisible(used)
}

#' Notes about table combinations MOVES silently ignores (log lines and the county sidecar; never a stop)
#' @param .runspec path to the run's runspec (XML)
#' @param used tables adapt_user_tables took from the user
#' @return the notes (character), invisibly
user_table_warnings = function(.runspec = "EPA_MOVES_Model/rs_custom.xml", used = user_tables_state$used){
  notes = character(0)
  agg = tryCatch(as.character(catr::translate_rs(.runspec = .runspec)$timeaggregation), error = function(e) character(0))
  if(length(agg) == 1 && tolower(agg) == "year"){
    for(tb in intersect(c("hotellingmonthadjust", "startsmonthadjust"), used)){
      notes = c(notes, paste0(tb, " has no effect when results are aggregated by year; MOVES resets it to 1 (PreAggYEAR.sql). Aggregate by month to use it."))
    }
    if("idlemonthadjust" %in% used){
      notes = c(notes, "idlemonthadjust is averaged over the run's months when results are aggregated by year (PreAggYEAR.sql), so month-by-month shaping is lost. Aggregate by month to use it.")
    }
  }
  files = tryCatch(get_changes("inputs"), error = function(e) NULL)
  has = function(tb){ !is.null(files) && any(files$changed == tb) }
  if(has("starts")){
    others = c("startshourfraction", "startsperday", "startsperdaypervehicle", "startsageadjustment", "startsmonthadjust")
    others = others[vapply(others, has, logical(1))]
    if(length(others) > 0){
      notes = c(notes, paste0("starts.csv replaces MOVES's starts calculation; ", paste(others, collapse = ", "), " ", if(length(others) == 1) "is" else "are", " not used."))
    }
  }
  for(n in notes){
    cat(paste0("
---note: ", n), "
")
    tb = sub(" .*", "", n)
    tryCatch(county_note(table = sub("[.]csv$", "", tb), source = "your file", note = n, BUCKET = "inputs"), error = function(e) NULL)
  }
  invisible(notes)
}

# Which tables this run took from the user (set by adapt_user_tables; read by later adapters, e.g. hotelling)
user_tables_state = new.env()
user_tables_state$used = character(0)

#' Did adapt_user_tables use the user's own file for this table in this run?
#' @param table MOVES table name
user_table_used = function(table){ tolower(table) %in% user_tables_state$used }
