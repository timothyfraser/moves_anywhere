# adapt_hotellinghoursperday.R ################################################
#
# What:      Adapts the hotellinghoursperday input table for a county run from the NEI.
# Does:      Hours = NEI hotelling rate (get_hotelling) x the run's own type-62 activity (miles from
#            _sourcetypeyearvmt.csv, or trucks from _sourcetypeyear.csv), then annual / 365 on day types 5 and 2.
#            Settings in inputs/parameters.json: "hotelling" ("nei" default, or "default" = MOVES's own rule) and
#            "hotelling_weight" ("miles" default, or "trucks"). Writes nothing for project runs, when the user gave
#            hotellinghoursperday.csv, for "default", or when no annual type-62 activity file exists (user gave daily
#            VMT). Each case writes one line to inputs/_county_inputs.csv (county_note).
# Called by: task_adapt.R, step 6 of launch.sh (after adapt_hotellingactivitydistribution)
# Reads:     EPA_MOVES_Model/rs_custom.xml; inputs/parameters.json; inputs/_sourcetypeyearvmt.csv or
#            inputs/_sourcetypeyear.csv; table zone in the custom database; scripts/reference/nei_hotelling.rds
# Writes:    inputs/_hotellinghoursperday.csv (yearID, zoneID, dayID, hotellingHoursPerDay); a line in
#            inputs/_county_inputs.csv
# Needs:     adapt_functions.R (county_note, note_image_file), adapt_user_tables.R (user_table_used), adapt_from_nei.R (get_hotelling), project_functions.R
#            (is_project); catr, dplyr, DBI, jsonlite, readr
###############################################################################

#' Read one hotelling setting from parameters.json
#' @param name "hotelling" or "hotelling_weight"
#' @param allowed allowed values; the first is the default
hotelling_setting = function(name, allowed, BUCKET = "inputs"){
  value = ""
  path = paste0(BUCKET, "/parameters.json")
  if(file.exists(path)){
    p = jsonlite::fromJSON(path)
    if(!is.null(p[[name]])){ value = as.character(p[[name]])[1] }
  }
  value = tolower(trimws(value))
  if(is.na(value) || value == ""){ return(allowed[1]) }
  if(!value %in% allowed){
    stop(paste0(name, " must be ", paste(allowed, collapse = " or "), " (found ", value, ")"), call. = FALSE)
  }
  value
}

#' Adapt the hotellinghoursperday table from the NEI
#' @param .runspec path to the run's runspec (XML)
#' @param BUCKET inputs folder
adapt_hotellinghoursperday = function(.runspec = "EPA_MOVES_Model/rs_custom.xml", BUCKET = "inputs"){

  table = "hotellinghoursperday"
  out = paste0(BUCKET, "/_", table, ".csv")

  # 1. Project runs take hotelling from offnetworklink.csv
  if(isTRUE(is_project(.runspec))){ return(invisible(NULL)) }

  # 2. The user gave the table: adapt_user_tables (run just before) already wrote the _ file
  if(exists("user_table_used", mode = "function") && user_table_used(table)){
    county_note(table, "user table", "", BUCKET)
    return(invisible(NULL))
  }

  mode = hotelling_setting("hotelling", c("nei", "default"), BUCKET)
  weight = hotelling_setting("hotelling_weight", c("miles", "trucks"), BUCKET)

  # 3. MOVES's own rule
  if(mode == "default"){
    unlink(out, force = TRUE)
    county_note(table, "MOVES default", "hotelling set to default", BUCKET)
    return(invisible(NULL))
  }

  rs = catr::translate_rs(.runspec = .runspec)
  .geoidchar = stringr::str_pad(rs$geoid, width = 5, side = "left", pad = "0")
  .year = rs$year

  # 4. Activity: annual type-62 miles or trucks
  if(weight == "miles"){
    apath = paste0(BUCKET, "/_sourcetypeyearvmt.csv"); acol = "VMT"
  }else{
    apath = paste0(BUCKET, "/_sourcetypeyear.csv"); acol = "sourceTypePopulation"
  }
  activity = NA_real_
  if(file.exists(apath)){
    a = readr::read_csv(apath, show_col_types = FALSE)
    a = a[a$sourceTypeID == 62, , drop = FALSE]
    if(nrow(a) > 0){ activity = sum(a[[acol]], na.rm = TRUE) }
  }
  if(is.na(activity)){
    unlink(out, force = TRUE)
    why = if(weight == "miles"){
      given = intersect(c("sourcetypedayvmt", "hpmsvtypeday", "hpmsvtypeyear"), get_changes(BUCKET)$changed)
      if(length(given) > 0){ paste0("no annual type-62 VMT (user gave ", given[1], "); MOVES default hotelling kept") }
      else{ "no annual type-62 VMT; MOVES default hotelling kept" }
    }else{ "no type-62 vehicles; MOVES default hotelling kept" }
    county_note(table, "MOVES default", why, BUCKET)
    return(invisible(NULL))
  }

  # 5. Hours from the NEI
  h = get_hotelling(.geoidchar, .year, .weight = weight)
  annual = h$rate * activity

  custom = connect("mariadb", rs$defaultdbname)
  on.exit(DBI::dbDisconnect(custom), add = TRUE)
  zones = custom %>% dplyr::tbl("zone") %>% dplyr::filter(countyID %in% !!as.integer(rs$geoid)) %>%
    dplyr::select(zoneID) %>% dplyr::distinct() %>% dplyr::collect()
  if(nrow(zones) != 1){
    stop(paste0("hotelling needs one zone for county ", .geoidchar, " (found ", nrow(zones), ")"), call. = FALSE)
  }

  data = data.frame(
    yearID = .year, zoneID = zones$zoneID[1], dayID = c(5, 2),
    hotellingHoursPerDay = annual / 365)
  note_image_file(out, BUCKET)
  readr::write_csv(data, out)
  county_note(table, h$source, paste0(h$years, "; weight ", weight, "; ", round(annual), " hours/year"), BUCKET)
  invisible(data)
}
