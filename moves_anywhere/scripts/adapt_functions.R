# adapt_functions.R ###########################################################
#
# What:      Helper functions for the adapt_*.R scripts.
# Does:      get_changes lists the custom input CSVs, get_is_custom and get_data load one,
#            import_table saves an adapted table, get_table and counter are small helpers.
# Called by: task_adapt.R, step 6 of launch.sh (sourced before the adapt_*.R scripts);
#            also sourced by test.sh
# Reads:     inputs/*.csv (custom input tables)
#            EPA_MOVES_Model/rs_custom.xml (the runspec) and the default input database
#            (get_table only)
# Writes:    <volume>/_<tablename>.csv (import_table, when save = TRUE)
# Needs:     dplyr, stringr, readr, DBI, catr
###############################################################################

# Guard for the inputs folder (F4): every *.csv must be a known input table or a known file of the image
# Tables MOVES Anywhere can use (docs/input_tables.csv, county and project)
input_table_names = c("avft", "avgspeeddistribution", "dayvmtfraction", "driveschedulesecondlink", "fuelformulation",
  "fuelsupply", "fuelusagefraction", "hotellingactivitydistribution", "hotellingagefraction", "hotellinghourfraction",
  "hotellinghoursperday", "hotellingmonthadjust", "hourvmtfraction", "hpmsvtypeday", "hpmsvtypeyear", "idledayadjust",
  "idlemodelyeargrouping", "idlemonthadjust", "imcoverage", "link", "linksourcetypehour", "monthvmtfraction",
  "offnetworklink", "onroadretrofit", "opmodedistribution", "roadtypedistribution", "sourcetypeagedistribution",
  "sourcetypedayvmt", "sourcetypeyear", "sourcetypeyearvmt", "starts", "startsageadjustment", "startshourfraction",
  "startsmonthadjust", "startsopmodedistribution", "startsperday", "startsperdaypervehicle", "totalidlefraction",
  "zonemonthhour")
# Tables the image builds itself; a user file of this name is not used
structural_table_names = c("county", "state", "year", "zone", "zoneroadtype", "regioncounty", "idleregion",
                           "opmodepolprocassoc", "pollutantprocessassoc")
# Files the image or a run legitimately leaves in the folder
known_other_files = c("data.csv", "training.csv", "movesoutput.csv", "movesactivityoutput.csv", "linkdata.csv",
  "rateperhour.csv", "ratepervehicle.csv", "rateperdistance.csv", "rateperstart.csv", "startspervehicle.csv",
  "rateperprofile.csv", "movesrun.csv", "ledger.csv", "sums.csv", "link_sources.csv",
  "_project_inputs.csv", "_county_inputs.csv")

#' Stop the run when the inputs folder holds a csv that MOVES Anywhere cannot use
#' @param BUCKET inputs folder
#' @return invisible character vector of the files checked
check_input_files = function(BUCKET = "inputs"){
  files = dir(BUCKET, pattern = "[.]csv$", ignore.case = TRUE)
  low = tolower(files)
  # A folder that already holds a run's own files (sums.csv or a _*_inputs.csv note) is a finished run being re-run:
  # the image-built tables it holds are the image's own, not the user's
  # (or a folder with five or more image-built tables, which no user supplies by hand: the examples' tables/ folders)
  finished = any(low %in% c("sums.csv", "_project_inputs.csv", "_county_inputs.csv")) ||
    sum(sub("[.]csv$", "", low) %in% structural_table_names) >= 5
  for(k in seq_along(files)){
    f = files[k]; l = low[k]; tb = sub("[.]csv$", "", l)
    if(l %in% known_other_files || tb %in% input_table_names){ next }
    if(tb %in% structural_table_names){
      if(finished){ next }
      stop(f, " is a table the image builds; remove this file.", call. = FALSE)
    }
    if(startsWith(tb, "_")){
      stop(f, " looks like an adapted table; rename it to ", sub("^_", "", tb), ".csv", call. = FALSE)
    }
    stop(f, " is not an input table MOVES Anywhere can use. See docs/input_tables.csv.", call. = FALSE)
  }
  invisible(files)
}

# Function to get vector of custom input table names
get_changes = function(BUCKET = "inputs"){
  # Grab csv files
  csvs = dir(BUCKET, pattern = "[.]csv$", ignore.case = TRUE)
  
  # Remove any of the output csvs, so we just have input csvs
  csvs = csvs[!csvs %in% c("data.csv", "training.csv", "movesoutput.csv", "movesactivityoutput.csv", "linkdata.csv")]
  
  # If there are any custom input tables supplied, add their file paths to the p object  
  # if(length(csvs) > 0){ changes = paste0(BUCKET, "/", csvs) }else{ changes = NULL }
  
  if(length(csvs) > 0){
    
    data = tibble(
      changes = paste0(BUCKET, "/", csvs),
      changed = changes %>% stringr::str_remove(".*[/]") %>% tolower() %>% stringr::str_remove("[.]csv")
    )  
  }else{
    data = tibble(
      changes = vector(mode = "character", length = 0L),
      changed = vector(mode = "character", length = 0L)
    )
  }
  
  return(data)
}

# Let's write a tiny function for summarizing our data tables
counter = function(data){
  nums = dim(data)
  output = paste0(" [", nums[1], " x ", nums[2], "] ")
  return(output)
}


import_table = function(data, tablename, .custom, adapt = FALSE, save = FALSE, volume = "inputs"){
  # Add to a custom database called custom
  .custom = "custom"
  # If not empty...
  if(nrow(data) > 0){
    # Write a short function to quickly connect
    # custom = catr::connect("mariadb", .custom)
    # Truncate the table
    # dbExecute(conn = custom, statement = paste0("TRUNCATE TABLE ", tablename, ";"))
    # Write it to the custom database with that table name. 
    # (Append, not overwrite - you truncated the table in the line before, and appending means you keep the existing column schema)
    # DBI::dbWriteTable(conn = custom, name = tablename, value = data, overwrite = FALSE, append = TRUE)
    # Message
    if(adapt == TRUE){
      cat(paste0("\n---adapted default table:   ", tablename, counter(data)), "\n")
    }else if(adapt == FALSE){
      cat(paste0("\n---imported custom table:   ", tablename, counter(data)), "\n")
    }
    # Write to file, showing * to show that it is not custom
    if(save == TRUE){ data %>% readr::write_csv(paste0(volume, "/_", tablename, ".csv"))    }
    
    # Disconnect from database
    # dbDisconnect(custom)
  }
}

#' @name get_table
#' @description Get table from default input database
get_table = function(tablename){
  
  library(DBI)
  library(dplyr)
  library(catr)
  
  setwd("/cat/")
  
  rs = catr::translate_rs(.runspec = "EPA_MOVES_Model/rs_custom.xml")
  .custom = rs$defaultdbname
  custom = catr::connect("mariadb", .custom)
  # Close the connection on every exit, error included, so it is never left to the garbage collector
  on.exit(DBI::dbDisconnect(custom), add = TRUE)
  
  data = custom %>% 
    tbl(tablename) %>%
    collect()
  
  return(data) 
}

#' @name get_is_custom
#' @param files data.frame
#' @param table string
#' @description
#' Return a data.frame with a logical `is_custom` telling whether to grab the custom input table or not
get_is_custom = function(files, table){
  # Check if that custom input table is provided among the provided input tables
  f = files %>% filter(changed == table)
  # Get number of matching tables
  f_n = nrow(f)
  # Error handling
  if(f_n > 1){ stop("Multiple MOVES input files of the same name provided. Stopping...")}
  
  # Is the table of interest provided as a custom input file?
  is_custom = f_n == 1
  
  if(f_n == 0){
    f = tibble(changed = table, is_custom = is_custom)
  }
  if(f_n == 1){
    f$is_custom = is_custom 
  }
  return(f)
}

get_data = function(changes, .geoidchar = NULL){
  # Load in data
  data = readr::read_csv(changes, show_col_types = FALSE, progress = FALSE) %>%
    setNames(nm = names(.) %>% tolower())  
  
  # if contains a fips column / fip
  if("fip" %in% names(data)){
    data = data %>%
      mutate(fip = stringr::str_pad(fip, width = 5, pad = "0", side = "left")) %>%
      filter(fip == .geoidchar)            
  }
  if("fips" %in% names(data)){
    data = data %>%
      mutate(fips = stringr::str_pad(fips, width = 5, pad = "0", side = "left")) %>%
      filter(fips == .geoidchar)            
  }
  # Return just distinct rows
  data = data %>% distinct()
  return(data)
}



# # Supporting script, not for deployment
# get_names = function(table){
#   x = translators::inputs[[table]] %>% with(
#     tibble(name = tolower(names(.)),
#            nm = names(.))) %>%
#     mutate(var = paste0('"', nm, '" = "', name, '"')) %>%
#     with(var)
# 
#   n_x = length(x)
# 
#   if(n_x > 1){
#     bundle = paste0(x[-n_x], collapse = ",\n")
#     output = paste0("data = data %>% \n", "select(\n", bundle, ",\n", x[n_x], "\n)" )
#   }else if(n_x == 1){
#     output = paste0("data = data %>% \n", "select(\n", x, "\n)" )
#   }
#   cat(output)
# 
# }
