# 02_build_hotelling.R
#
# What:      Developer script, step 2 of the NEI hotelling work (task G2).
# Does:      Builds the reference table of NEI hotelling hours, one row per county x year x fuel x process, with
#            a status per docs/APPENDIX_NEI_ACTIVITY_RULES.md section B5, hours, type-62 miles (all roads and
#            restricted roads), type-62 vehicle counts, and rates per mile and per truck. County rows with status
#            suspect_zero or missing carry the national rate (B8: total hours / total type-62 miles over the
#            counties whose status is stated). National rows have geoid "00000". Years 2017, 2020, 2023 only (B4).
# Status:    stated        a hotelling row with hours above zero
#            stated_zero   a row with zero hours and zero type-62 miles; or no row and the VMT file states zero
#                          type-62 restricted miles (restricted rows present, value 0)
#            suspect_zero  a row with zero hours but type-62 miles above zero on any road (treated as missing)
#            missing       no row, and the VMT file omits restricted type-62 rows or has miles there
# Reads:     moves_anywhere/dev/nei/sources.csv (paths); 2017 files in moves_anywhere/dev/;
#            2020 zip and 2023 files in the cache folder (env NEI_CACHE, default C:/Users/tmf77/nei-cache)
# Writes:    moves_anywhere/scripts/reference/nei_hotelling.rds
# Run:       Rscript moves_anywhere/dev/nei/02_build_hotelling.R   (from the repository root)

library(dplyr)
library(tidyr)
library(data.table)

# Paths ########################################################
args = commandArgs(trailingOnly = FALSE)
here = dirname(sub("^--file=", "", grep("^--file=", args, value = TRUE)[1]))
root = normalizePath(file.path(here, "..", "..", ".."), winslash = "/")
cache = Sys.getenv("NEI_CACHE", unset = "C:/Users/tmf77/nei-cache")
out = file.path(root, "moves_anywhere", "scripts", "reference", "nei_hotelling.rds")

src = read.csv(file.path(here, "sources.csv"), colClasses = "character") %>%
  filter(year %in% c("2017", "2020", "2023"), used == "yes", kind %in% c("hotelling", "vmt", "vpop"))
zip2020 = file.path(cache, "2020NEI_onroad_activity_final_20230112.zip")

# Helpers ######################################################
# The files have comment lines on top and no header. Columns used: 2 county, 6 SCC, 10 annual value.
read_ff10 = function(path){
  d = fread(path, skip = '"US"', header = FALSE, select = c(2, 6, 10), fill = TRUE, showProgress = FALSE,
            colClasses = list(character = c(2, 6), numeric = 10))
  setNames(as_tibble(d), c("geoid", "scc", "value")) %>% mutate(geoid = sprintf("%05s", geoid) %>% gsub(" ", "0", .))
}

# Path of one NEI file: repo path if the sources table lists one for 2017, zip member for 2020, cache for 2023.
get_file = function(year, kind){
  s = src %>% filter(year == !!as.character(year), kind == !!kind)
  if(year == 2017) return(file.path(root, s$path_in_repo))
  if(year == 2023) return(file.path(cache, basename(s$address)))
  dir = file.path(tempdir(), "z2020"); dir.create(dir, showWarnings = FALSE)
  member = s$zip_member
  unzip(zip2020, files = member, exdir = dir, junkpaths = TRUE)
  file.path(dir, basename(member))
}

# Build ########################################################
build_year = function(year){
  hot = read_ff10(get_file(year, "hotelling")) %>%
    mutate(fuel = substr(scc, 3, 4), process = substr(scc, 9, 10)) %>%
    group_by(geoid, fuel, process) %>% summarize(hours = sum(value), .groups = "drop")
  vmt = read_ff10(get_file(year, "vmt")) %>% filter(substr(scc, 5, 6) == "62") %>%
    mutate(restricted = substr(scc, 7, 8) %in% c("02", "04"))
  vpop = read_ff10(get_file(year, "vpop")) %>% filter(substr(scc, 5, 6) == "62")
  # the VMT universe: every county in the VMT file, type 62 or not
  all_vmt = read_ff10(get_file(year, "vmt"))
  univ = tibble(geoid = unique(all_vmt$geoid))
  act = univ %>%
    left_join(vmt %>% group_by(geoid) %>% summarize(miles62 = sum(value),
              miles62_restricted = sum(value[restricted]), n_restricted_rows = sum(restricted)), by = "geoid") %>%
    left_join(vpop %>% group_by(geoid) %>% summarize(trucks62 = sum(value)), by = "geoid") %>%
    mutate(across(c(miles62, miles62_restricted, n_restricted_rows, trucks62), ~ coalesce(.x, 0)))
  hot_county = hot %>% group_by(geoid) %>% summarize(hours_all = sum(hours), .groups = "drop")
  status = act %>% left_join(hot_county, by = "geoid") %>%
    mutate(has_row = !is.na(hours_all), hours_all = coalesce(hours_all, 0),
      status = case_when(
        has_row & hours_all > 0 ~ "stated",
        has_row & miles62 == 0 ~ "stated_zero",
        has_row ~ "suspect_zero",
        n_restricted_rows > 0 & miles62_restricted == 0 ~ "stated_zero",
        TRUE ~ "missing")) %>%
    select(geoid, status, miles62, miles62_restricted, trucks62)
  combos = hot %>% distinct(fuel, process)
  rows = status %>% cross_join(combos) %>%
    left_join(hot, by = c("geoid", "fuel", "process")) %>%
    mutate(year = year, hours = coalesce(hours, 0))
  # national rates over counties whose status is stated (B8), per fuel x process
  nat = rows %>% filter(status == "stated") %>% group_by(year, fuel, process) %>%
    summarize(hours = sum(hours), miles62 = sum(miles62), miles62_restricted = sum(miles62_restricted),
              trucks62 = sum(trucks62), .groups = "drop") %>%
    mutate(geoid = "00000", status = "national", rate_per_mile = hours / miles62, rate_per_truck = hours / trucks62)
  rows %>%
    left_join(nat %>% select(year, fuel, process, nat_mile = rate_per_mile, nat_truck = rate_per_truck),
              by = c("year", "fuel", "process")) %>%
    mutate(rate_per_mile = case_when(status == "stated" & miles62 > 0 ~ hours / miles62,
                                     status == "stated_zero" ~ 0,
                                     status == "stated" ~ NA_real_, TRUE ~ nat_mile),
           rate_per_truck = case_when(status == "stated" & trucks62 > 0 ~ hours / trucks62,
                                      status == "stated_zero" ~ 0,
                                      status == "stated" ~ NA_real_, TRUE ~ nat_truck)) %>%
    select(-nat_mile, -nat_truck) %>% bind_rows(nat)
}

res = bind_rows(lapply(c(2017, 2020, 2023), build_year)) %>%
  mutate(year = as.integer(year)) %>%
  select(geoid, year, fuel, process, status, hours, miles62, miles62_restricted, trucks62, rate_per_mile, rate_per_truck) %>%
  arrange(year, fuel, process, geoid)

# Write ########################################################
saveRDS(res, out, compress = "xz")
cat("rows:", nrow(res), " size:", round(file.size(out) / 1024), "KB\n")
print(res %>% filter(geoid != "00000") %>% distinct(year, geoid, status) %>% count(year, status))
print(res %>% filter(geoid == "00000"))
