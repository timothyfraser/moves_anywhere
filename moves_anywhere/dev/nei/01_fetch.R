# 01_fetch.R
#
# What:      Developer script, step 1 of the NEI hotelling work (tasks G1 to G3).
# Does:      Reads sources.csv; for each file with no path_in_repo, makes sure a copy with the listed sha256 is in
#            the cache folder, downloading only what is missing or wrong. Files that already live in the repo
#            (path_in_repo set) are checked against their sha256 and never downloaded.
# Reads:     moves_anywhere/dev/nei/sources.csv; env NEI_CACHE (default C:/Users/tmf77/nei-cache)
# Writes:    the cache folder only. Prints the number of bytes downloaded.
# Run:       Rscript moves_anywhere/dev/nei/01_fetch.R   (from the repository root)

library(dplyr)
library(readr)
library(digest)

# Paths ########################################################
args = commandArgs(trailingOnly = FALSE)
here = dirname(sub("^--file=", "", grep("^--file=", args, value = TRUE)[1]))
root = normalizePath(file.path(here, "..", "..", ".."), winslash = "/")
cache = Sys.getenv("NEI_CACHE", unset = "C:/Users/tmf77/nei-cache")
dir.create(cache, showWarnings = FALSE, recursive = TRUE)

# Helpers ######################################################
sha = function(path) digest(path, algo = "sha256", file = TRUE)

# Check each source ############################################
src = read_csv(file.path(here, "sources.csv"), col_types = cols(.default = "c")) %>%
  mutate(bytes = as.numeric(bytes))

downloaded = 0
for (i in seq_len(nrow(src))) {
  s = src[i, ]
  label = paste(s$year, s$kind)
  if (!is.na(s$path_in_repo) && nzchar(s$path_in_repo)) {
    p = file.path(root, s$path_in_repo)
    state = if (!file.exists(p)) "MISSING in repo" else if (sha(p) == s$sha256) "in repo, sha ok" else "in repo, sha DIFFERS"
    cat(sprintf("%-16s %s\n", label, state))
    next
  }
  p = file.path(cache, basename(s$address))
  if (file.exists(p) && sha(p) == s$sha256) {
    cat(sprintf("%-16s cached, sha ok, skipped\n", label))
    next
  }
  cat(sprintf("%-16s downloading %s\n", label, s$address))
  download.file(s$address, p, mode = "wb", quiet = TRUE)
  if (sha(p) != s$sha256) stop("sha256 differs after download: ", p)
  downloaded = downloaded + file.size(p)
}
cat(sprintf("bytes downloaded: %.0f\n", downloaded))
