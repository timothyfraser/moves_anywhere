# test_templates_adapt.R ######################################################
#
# What:      Offline test that the project templates in templates/project/ pass the project adapters.
# Does:      Copies the five templates into a temp inputs folder and runs adapt_link,
#            adapt_linksourcetypehour, adapt_driveschedulesecondlink, adapt_offnetworklink and
#            adapt_opmodedistribution. The templates are examples of columns, not one run, so the
#            test adds the one link each pair needs (link 6) and small literal county tables.
# Called by: run by hand from the repository root: Rscript tests/test_templates_adapt.R
# Reads:     templates/project/*.csv, moves_anywhere/inputs_project/rs_custom.xml, moves_anywhere/scripts/*.R
# Writes:    temp folders only
# Exits:     0 and prints PASS, or prints what failed and exits 1
###############################################################################

suppressPackageStartupMessages({ library(xml2); library(dplyr); library(readr); library(tidyr); library(stringr) })
source("moves_anywhere/scripts/adapt_functions.R")
source("moves_anywhere/scripts/project_functions.R")
source("moves_anywhere/scripts/adapt_link.R")
source("moves_anywhere/scripts/adapt_offnetwork.R")

# The default database is not available here: a literal avgspeedbin and soak table
types = c(11, 21, 31, 32, 41, 42, 43, 51, 52, 53, 54, 61, 62)
get_table = function(tablename){
  if(tablename == "avgspeedbin"){ return(data.frame(avgSpeedBinID = 1:3, avgBinSpeed = c(5, 20, 60))) }
  if(tablename == "startsopmodedistribution"){
    return(expand.grid(dayID = 5, hourID = 8, sourceTypeID = types, ageID = 0:1, opModeID = 101:102) %>%
             mutate(opModeFraction = 0.5))
  }
  stop(paste0("test has no default table ", tablename))
}

failures = character(0)
check = function(ok, what){ if(!isTRUE(ok)){ failures <<- c(failures, what) } }
attempt = function(expr, what){
  msg = tryCatch({ force(expr); NULL }, error = function(e) conditionMessage(e))
  if(!is.null(msg)){ failures <<- c(failures, paste0(what, ": ", msg)) }
  is.null(msg)
}

rs_source = "moves_anywhere/inputs_project/rs_custom.xml"
spec = project_spec(rs_source)
st = spec$sourcetypes

# A temp inputs folder with the five templates copied in and the county tables the adapters read
new_folder = function(extra_link){
  B = tempfile("templates_"); dir.create(B)
  file.copy(Sys.glob("templates/project/*.csv"), B)
  file.copy(rs_source, file.path(B, "rs_custom.xml"))
  link = read_csv(file.path(B, "link.csv"), show_col_types = FALSE)
  write_csv(bind_rows(link, extra_link), file.path(B, "link.csv"))
  write_csv(data.frame(yearID = 2022, sourceTypeID = st, VMT = ifelse(st == 21, 3e6, 1e6)), file.path(B, "_sourcetypeyearvmt.csv"))
  write_csv(data.frame(sourceTypeID = st, monthID = 7, monthVMTFraction = 0.1), file.path(B, "_monthvmtfraction.csv"))
  write_csv(expand.grid(sourceTypeID = st, monthID = 7, roadTypeID = c(4, 5), dayID = 5) %>% mutate(dayVMTFraction = 0.7),
            file.path(B, "_dayvmtfraction.csv"))
  write_csv(expand.grid(sourceTypeID = st, roadTypeID = c(4, 5), dayID = 5, hourID = 8) %>% mutate(hourVMTFraction = 0.06),
            file.path(B, "_hourvmtfraction.csv"))
  write_csv(expand.grid(sourceTypeID = st, roadTypeID = c(1, 4, 5)) %>%
              mutate(roadTypeVMTFraction = ifelse(roadTypeID == 1, 0, 0.5)), file.path(B, "_roadtypedistribution.csv"))
  write_csv(expand.grid(sourceTypeID = st, roadTypeID = c(4, 5), hourDayID = 85, avgSpeedBinID = 2) %>%
              mutate(avgSpeedFraction = 1), file.path(B, "_avgspeeddistribution.csv"))
  write_csv(data.frame(dayID = 5, sourceTypeID = c(21, 31, 32), startsPerDayPerVehicle = 4), file.path(B, "_startsperdaypervehicle.csv"))
  write_csv(data.frame(dayID = 5, hourID = 8, sourceTypeID = c(21, 31, 32), allocationFraction = 0.05), file.path(B, "_startshourfraction.csv"))
  write_csv(expand.grid(sourceTypeID = types, ageID = 0:1) %>% mutate(yearID = 2022, ageFraction = 0.5) %>%
              select(sourceTypeID, yearID, ageID, ageFraction), file.path(B, "_sourcetypeagedistribution.csv"))
  B
}

# 1. Road links: link, linksourcetypehour, driveschedulesecondlink (link 6 is the one the schedule describes)
# The runspec has road types 1, 4 and 5, and each needs a link, so the test adds a freeway (link 7) and,
# where link 6 is a road link, a parking lot (link 8)
freeway = data.frame(linkID = 7, roadTypeID = 4, linkLength = 1, linkVolume = 3000, linkDescription = "freeway")
B1 = new_folder(bind_rows(data.frame(linkID = 6, roadTypeID = 5, linkLength = 0.5, linkVolume = 800, linkDescription = "road link for the drive schedule"), freeway,
  data.frame(linkID = 8, roadTypeID = 1, linkLength = 0, linkVolume = 0, linkDescription = "parking lot")))
rs1 = file.path(B1, "rs_custom.xml")
attempt(adapt_link(rs1, B1), "adapt_link on link.csv")
attempt(adapt_linksourcetypehour(rs1, B1), "adapt_linksourcetypehour on linksourcetypehour.csv")
attempt(adapt_driveschedulesecondlink(rs1, B1), "adapt_driveschedulesecondlink on driveschedulesecondlink.csv")

# 2. Off-network link: offnetworklink and opmodedistribution (link 6 is the one off-network link)
B2 = new_folder(bind_rows(data.frame(linkID = 6, roadTypeID = 1, linkLength = 0, linkVolume = 0, linkDescription = "parking lot"), freeway))
rs2 = file.path(B2, "rs_custom.xml")
invisible(file.remove(file.path(B2, "driveschedulesecondlink.csv")))
if(attempt(adapt_link(rs2, B2), "adapt_link with an off-network link")){
  attempt(adapt_offnetworklink(rs2, B2), "adapt_offnetworklink on offnetworklink.csv")
  attempt(adapt_opmodedistribution(rs2, B2), "adapt_opmodedistribution on opmodedistribution.csv")
}

if(length(failures) > 0){
  cat("FAIL\n"); cat(paste0(" - ", failures, collapse = "\n"), "\n")
  quit(status = 1)
}
cat("PASS\n")
