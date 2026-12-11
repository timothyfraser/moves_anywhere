# make_user_table_columns.R
# Makes scripts/reference/user_table_columns.csv: the column names and types MOVES expects
# for the 16 user-supplied tables (10 ignored, 4 starts, 2 reference-only).
#
# 0. Packages ##################################################
library(dplyr)
library(readr)
library(stringr)

# 1. Dump the columns from the image (run once, in a shell) #####
# Throwaway container, removed on exit. Output saved to dev/user_table_columns_dump.tsv.
# docker run --rm --name f1-schema --entrypoint bash tmf77/moves-anywhere:v3.2.0 -c '
#   (service mariadb start || service mysql start) >/dev/null 2>&1; sleep 20
#   mysql -u moves -pmoves -B -N -e "select table_name,column_name,column_type,ordinal_position
#     from information_schema.columns where table_schema=\"movesdb20241112\"
#     and table_name in (\"hotellinghoursperday\",\"hotellinghourfraction\",\"hotellingagefraction\",
#     \"hotellingmonthadjust\",\"idledayadjust\",\"idlemodelyeargrouping\",\"idlemonthadjust\",
#     \"onroadretrofit\",\"startsageadjustment\",\"startsmonthadjust\",\"starts\",\"startshourfraction\",
#     \"startsperday\",\"startsperdaypervehicle\",\"hpmsvtypeday\",\"sourcetypedayvmt\")
#     order by table_name,ordinal_position"' > moves_anywhere/dev/user_table_columns_dump.tsv

# 2. Read the dump ##############################################
tables = c("hotellinghoursperday","hotellinghourfraction","hotellingagefraction","hotellingmonthadjust",
           "idledayadjust","idlemodelyeargrouping","idlemonthadjust","onroadretrofit",
           "startsageadjustment","startsmonthadjust","starts","startshourfraction",
           "startsperday","startsperdaypervehicle","hpmsvtypeday","sourcetypedayvmt")

dump = read_tsv("dev/user_table_columns_dump.tsv", col_names = c("table","column","type","ordinal"),
                col_types = "cccc") %>%
  mutate(table = str_to_lower(table), ordinal = as.integer(ordinal))

# 3. Check and write ############################################
counts = dump %>% count(table)
stopifnot(setequal(counts$table, tables), all(counts$n >= 1))
print(counts, n = 20)

dir.create("scripts/reference", showWarnings = FALSE, recursive = TRUE)
dump %>% arrange(table, ordinal) %>% write_csv("scripts/reference/user_table_columns.csv")
