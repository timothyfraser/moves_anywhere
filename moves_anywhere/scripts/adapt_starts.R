# adapt_starts.R ##############################################################
#
# What:      adapt starts table
# Does:      Four adapters: starts, startshourfraction, startsperday, startsperdaypervehicle. Each uses
#            a custom inputs/<table>.csv if provided; otherwise takes the default table for the runspec.
# Called by: task_adapt.R, step 6 of launch.sh
# Reads:     EPA_MOVES_Model/rs_custom.xml (runspec); inputs/<table>.csv if provided, otherwise
#            the <table> table in the runspec's default database (MariaDB)
# Writes:    inputs/_<table>.csv for default and custom tables (save = TRUE; the adapters branch on is_custom, so a custom file is not overwritten)
# Needs:     adapt_functions.R (get_changes, get_is_custom, get_data, import_table); catr, DBI, RMariaDB, dplyr, stringr, tidyr
###############################################################################

#' Adapt the starts table
#' @param .runspec path to the run's runspec (XML)
adapt_starts = function(.runspec = "EPA_MOVES_Model/rs_custom.xml"){
  
  table = "starts"
  BUCKET = "inputs"
  
  # Get your list of key values from your runspec
  rs = catr::translate_rs(.runspec = .runspec)
  # Get name of custom input database
  .custom = rs$defaultdbname
  .year = rs$year
  .hour = rs$hour # eg. 1:24,
  .day = rs$day  # eg. c(2,5)
  .hourday = tidyr::expand_grid(hour = .hour, day = .day) %>%
    mutate(hourday = paste0(hour, day)) %>% with(hourday)
  .geoid = rs$geoid
  .geoidchar = stringr::str_pad(.geoid, width = 5, side = "left", pad = "0")
  
  # Get files for my bucket
  files = get_changes(BUCKET)
  
  # Classify that table as valid or not
  f = get_is_custom(files, table = table)   
  
  # If provided, use and filter that
  if(f$is_custom){
    
    # Load data from file
    data = get_data(changes = f$changes, .geoidchar = .geoidchar)
    
    # translators::inputs$starts %>% names()
    # Select final columns
    data = data %>% 
      select(hourDayID = hourdayid, 
             monthID = monthid,
             yearID = yearid,
             ageID = ageid,
             zoneID = zoneid,
             sourceTypeID = sourcetypeid,
             starts = starts,
             StartsCV = startscv,
             isUserInput = isuserinput) %>%
             # If you provided this, isUserInput must be YES
      mutate(isUserInput = "Y")
    
    # Import the table
    import_table(data = data, tablename = f$changed, .custom = .custom, adapt = FALSE, save = TRUE, volume = BUCKET)
    
    # If not provided, estimate a default
  }else if(!f$is_custom){
    # Connect to database
    custom = connect("mariadb", .custom)
    
    # By default, it is EMPTY
    # Query
    data = custom %>% tbl(table) %>% 
      filter(yearID %in% !!.year) %>%
      collect()
    
    # Disconnect
    dbDisconnect(custom)

    # Import table!
    import_table(data = data, tablename = f$changed, .custom = .custom, adapt = TRUE, save = TRUE, volume = BUCKET)
    
    # Cleanup
    remove(data)
  }  
  
}



#' Adapt the startshourfraction table
#' @param .runspec path to the run's runspec (XML)
adapt_startshourfraction = function(.runspec = "EPA_MOVES_Model/rs_custom.xml"){
  
  table = "startshourfraction"
  BUCKET = "inputs"
  
  # Get your list of key values from your runspec
  rs = catr::translate_rs(.runspec = .runspec)
  # Get name of custom input database
  .custom = rs$defaultdbname
  .year = rs$year
  .hour = rs$hour # eg. 1:24,
  .day = rs$day  # eg. c(2,5)
  .hourday = tidyr::expand_grid(hour = .hour, day = .day) %>%
    mutate(hourday = paste0(hour, day)) %>% with(hourday)
  .geoid = rs$geoid
  .geoidchar = stringr::str_pad(.geoid, width = 5, side = "left", pad = "0")
  
  # Get files for my bucket
  files = get_changes(BUCKET)
  
  # Classify that table as valid or not
  f = get_is_custom(files, table = table)   
  
  # If provided, use and filter that
  if(f$is_custom){
    
    # Load data from file
    data = get_data(changes = f$changes, .geoidchar = .geoidchar)
    
    # translators::inputs$startshourfraction %>% names()
    # Select final columns
    data = data %>% 
      select(dayID = dayid, 
             hourID = hourid,
             sourceTypeID = sourcetypeid,
             allocationFraction = allocationfraction)
    
    # Import the table
    import_table(data = data, tablename = f$changed, .custom = .custom, adapt = FALSE, save = TRUE, volume = BUCKET)
    
    # If not provided, estimate a default
  }else if(!f$is_custom){
    # Connect to database
    custom = connect("mariadb", .custom)
    
    # Query
    data = custom %>% tbl(table) %>% 
      filter(dayID %in% !!.day, 
             hourID %in% !!.hour) %>%
      collect()
    
    # Disconnect
    dbDisconnect(custom)

    # Import table!
    import_table(data = data, tablename = f$changed, .custom = .custom, adapt = TRUE, save = TRUE, volume = BUCKET)
    
    # Cleanup
    remove(data)
  }  
  
}


#' Adapt the startsperday table
#' @param .runspec path to the run's runspec (XML)
adapt_startsperday = function(.runspec = "EPA_MOVES_Model/rs_custom.xml"){
  
  table = "startsperday"
  BUCKET = "inputs"
  
  # Get your list of key values from your runspec
  rs = catr::translate_rs(.runspec = .runspec)
  # Get name of custom input database
  .custom = rs$defaultdbname
  .year = rs$year
  .hour = rs$hour # eg. 1:24,
  .day = rs$day  # eg. c(2,5)
  .hourday = tidyr::expand_grid(hour = .hour, day = .day) %>%
    mutate(hourday = paste0(hour, day)) %>% with(hourday)
  .geoid = rs$geoid
  .geoidchar = stringr::str_pad(.geoid, width = 5, side = "left", pad = "0")
  
  # Get files for my bucket
  files = get_changes(BUCKET)
  
  # Classify that table as valid or not
  f = get_is_custom(files, table = table)   
  
  # If provided, use and filter that
  if(f$is_custom){
    
    # Load data from file
    data = get_data(changes = f$changes, .geoidchar = .geoidchar)
    
    # translators::inputs$startshourfraction %>% names()
    # Select final columns
    data = data %>% 
      select(dayID = dayid, 
             sourceTypeID = sourcetypeid,
             startsPerDay = startsperday)
    
    # Import the table
    import_table(data = data, tablename = f$changed, .custom = .custom, adapt = FALSE, save = TRUE, volume = BUCKET)
    
    # If not provided, estimate a default
  }else if(!f$is_custom){
    # Connect to database
    custom = connect("mariadb", .custom)
    
    # By default it is EMPTY
    # Query
    data = custom %>% tbl(table) %>% 
      filter(dayID %in% !!.day) %>%
      collect()
    
    # Disconnect
    dbDisconnect(custom)

    # Import table!
    import_table(data = data, tablename = f$changed, .custom = .custom, adapt = TRUE, save = TRUE, volume = BUCKET)
    
    # Cleanup
    remove(data)
  }  
  
}



#' Adapt the startsperdaypervehicle table
#' @param .runspec path to the run's runspec (XML)
adapt_startsperdaypervehicle = function(.runspec = "EPA_MOVES_Model/rs_custom.xml"){
  
  table = "startsperdaypervehicle"
  BUCKET = "inputs"
  
  # Get your list of key values from your runspec
  rs = catr::translate_rs(.runspec = .runspec)
  # Get name of custom input database
  .custom = rs$defaultdbname
  .year = rs$year
  .hour = rs$hour # eg. 1:24,
  .day = rs$day  # eg. c(2,5)
  .hourday = tidyr::expand_grid(hour = .hour, day = .day) %>%
    mutate(hourday = paste0(hour, day)) %>% with(hourday)
  .geoid = rs$geoid
  .geoidchar = stringr::str_pad(.geoid, width = 5, side = "left", pad = "0")
  
  # Get files for my bucket
  files = get_changes(BUCKET)
  
  # Classify that table as valid or not
  f = get_is_custom(files, table = table)   
  
  # If provided, use and filter that
  if(f$is_custom){
    
    # Load data from file
    data = get_data(changes = f$changes, .geoidchar = .geoidchar)
    
    # translators::inputs$startshourfraction %>% names()
    # Select final columns
    data = data %>% 
      select(dayID = dayid, 
             sourceTypeID = sourcetypeid,
             startsPerDayPerVehicle = startsperdaypervehicle)
    
    # Import the table
    import_table(data = data, tablename = f$changed, .custom = .custom, adapt = FALSE, save = TRUE, volume = BUCKET)
    
    # If not provided, estimate a default
  }else if(!f$is_custom){
    
    # Connect to database
    custom = connect("mariadb", .custom)
    
    # By default it is NOT empty
    # Query
    data = custom %>% tbl(table) %>% 
      filter(dayID %in% !!.day) %>%
      collect()
    # Disconnect
    dbDisconnect(custom)
    
    # Import table!
    import_table(data = data, tablename = f$changed, .custom = .custom, adapt = TRUE, save = TRUE, volume = BUCKET)
    
    # Cleanup
    remove(data)
  }  
  
}