# test_nei_hotelling_reference.R ###############################################
#
# What:      Offline test of the NEI hotelling reference table (moves_anywhere/dev/nei/02_build_hotelling.R).
# Does:      Checks nei_hotelling.rds against the numbers measured in docs/APPENDIX_NEI_ACTIVITY_RULES.md B5 and B8:
#            counties per year with a stated row or a missing value, the 217 suspect zeros of 2020, the national
#            all-fuel-and-process rate per mile over stated counties, Harris (48201) and Tompkins (36109) 2020 hours,
#            one row per county x year x fuel x process, rates of suspect and missing rows equal to the national rate,
#            and a file size under 1 MB.
# Note:      The 2020 national rate over stated counties (B8: stated only) is 0.005087; the appendix value 0.00501 came
#            from a wider county set (rows with zero hours but type-62 miles on non-restricted roads only), 1.5% lower.
#            The test pins the stated-only value and requires the appendix value within 2%.
# Called by: Developer tool and run_gate.sh. Run from the repository root: Rscript moves_anywhere/tests/test_nei_hotelling_reference.R
# Reads:     moves_anywhere/scripts/reference/nei_hotelling.rds
# Writes:    nothing
# Exits:     0 and prints PASS; 1 and prints what failed

suppressPackageStartupMessages(library(dplyr))
path = "moves_anywhere/scripts/reference/nei_hotelling.rds"
failures = character(0)
check = function(ok, label){ if(!isTRUE(ok)){ failures <<- c(failures, label) } }
near = function(a, b, rel) isTRUE(abs(a - b) <= rel * abs(b))

if(!file.exists(path)){ cat("FAIL: missing ", path, "\n", sep = ""); quit(status = 1) }
r = readRDS(path)
check(file.size(path) < 1024^2, "file under 1 MB")
check(all(c("geoid", "year", "fuel", "process", "status", "hours", "miles62", "miles62_restricted", "trucks62",
            "rate_per_mile", "rate_per_truck") %in% names(r)), "columns")
check(setequal(unique(r$year), c(2017L, 2020L, 2023L)), "years 2017, 2020, 2023 only")
check(!anyDuplicated(r[c("geoid", "year", "fuel", "process")]), "one row per county x year x fuel x process")
check(all(r$process %in% c("53", "91")), "processes 53 and 91")
check(all(c("02", "03") %in% r$fuel[r$year == 2023]) && !("03" %in% r$fuel[r$year != 2023]), "CNG in 2023 only")

cty = r %>% filter(geoid != "00000") %>% distinct(year, geoid, status)
cnt = function(y, s) sum(cty$year == y & cty$status %in% s)
want = list(`2017` = c(2055, 1167, 0), `2020` = c(2118, 1105, 217), `2023` = c(1826, 1398, 0))
for(y in names(want)){
  yy = as.integer(y)
  # with a row: stated, stated_zero, suspect_zero (a row exists); missing: no row
  check(cnt(yy, c("stated", "stated_zero", "suspect_zero")) == want[[y]][1], paste(y, "counties with a row"))
  check(cnt(yy, "missing") == want[[y]][2], paste(y, "counties missing"))
  check(cnt(yy, "suspect_zero") == want[[y]][3], paste(y, "suspect zeros"))
}

st = r %>% filter(status == "stated")
rate = function(y){ m = st %>% filter(year == y) %>% distinct(geoid, miles62); sum(st$hours[st$year == y]) / sum(m$miles62) }
check(near(rate(2017), 0.00402, 0.01), paste("2017 national rate", rate(2017)))
check(near(rate(2023), 0.00447, 0.01), paste("2023 national rate", rate(2023)))
check(near(rate(2020), 0.005087, 0.005), paste("2020 national rate (stated only)", rate(2020)))
check(near(rate(2020), 0.00501, 0.02), paste("2020 national rate vs appendix", rate(2020)))

h = function(g, y) sum(r$hours[r$geoid == g & r$year == y])
check(near(h("48201", 2020), 15959914, 1e-6), "Harris 2020 hours")
check(near(h("36109", 2020), 19151, 1e-4), "Tompkins 2020 hours")

nat = r %>% filter(geoid == "00000")
fill = r %>% filter(status %in% c("suspect_zero", "missing")) %>%
  left_join(nat %>% select(year, fuel, process, nm = rate_per_mile, nt = rate_per_truck), by = c("year", "fuel", "process"))
check(nrow(fill) > 0 && all(fill$rate_per_mile == fill$nm), "missing and suspect rows carry the national rate per mile")
check(all(fill$rate_per_truck == fill$nt), "missing and suspect rows carry the national rate per truck")
check(all(r$rate_per_mile[r$status == "stated_zero"] == 0), "stated zero rate is 0")
check(all(abs(r$rate_per_mile[r$status == "stated" & r$miles62 > 0] -
             r$hours[r$status == "stated" & r$miles62 > 0] / r$miles62[r$status == "stated" & r$miles62 > 0]) < 1e-12),
      "stated rate is the county's own")

if(length(failures) > 0){ cat("FAIL:\n", paste0(" - ", failures, collapse = "\n"), "\n", sep = ""); quit(status = 1) }
cat("PASS: test_nei_hotelling_reference\n")
