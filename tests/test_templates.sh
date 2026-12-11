#!/usr/bin/env bash
# test_templates.sh ###########################################################
#
# What:      Check that each template CSV has the MOVES column names the image reads.
# Does:      Compares the header of every file in templates/project/ and templates/county/ with the
#            expected column list below, and, when docs/input_tables.csv exists, with its
#            required_columns for the same table. Checks that each file has two data rows (county)
#            or at least one (project), and that the project files are the ones named in
#            templates/README.md.
# Called by: run by hand from the repository root: bash tests/test_templates.sh
# Exits:     0 and prints PASS, or 1 and prints what failed
###############################################################################
set -u
fail=0
bad() { echo "FAIL: $1"; fail=1; }

# folder/table=header (MOVES spelling, in file order)
expected="project/link=linkID,roadTypeID,linkLength,linkVolume,linkAvgSpeed,linkAvgGrade,linkDescription
project/offnetworklink=sourceTypeID,vehiclePopulation,startFraction,extendedIdleFraction,parkedVehicleFraction
project/driveschedulesecondlink=linkID,secondID,speed,grade
project/linksourcetypehour=linkID,sourceTypeID,sourceTypeHourFraction
project/opmodedistribution=sourceTypeID,hourDayID,linkID,polProcessID,opModeID,opModeFraction
county/sourcetypeyear=yearID,sourceTypeID,sourceTypePopulation
county/sourcetypeyearvmt=yearID,sourceTypeID,VMT
county/avgspeeddistribution=sourceTypeID,roadTypeID,hourDayID,avgSpeedBinID,avgSpeedFraction
county/roadtypedistribution=sourceTypeID,roadTypeID,roadTypeVMTFraction
county/sourcetypeagedistribution=sourceTypeID,yearID,ageID,ageFraction
county/hotellinghoursperday=yearID,zoneID,dayID,hotellingHoursPerDay
county/hotellinghourfraction=zoneID,dayID,hourID,hourFraction
county/hotellingagefraction=zoneID,ageID,ageFraction
county/hotellingmonthadjust=zoneID,monthID,monthAdjustment
county/idledayadjust=sourceTypeID,dayID,idleDayAdjust
county/idlemodelyeargrouping=sourceTypeID,minModelYearID,maxModelYearID,totalIdleFraction
county/idlemonthadjust=sourceTypeID,monthID,idleMonthAdjust
county/onroadretrofit=pollutantID,processID,fuelTypeID,sourceTypeID,retrofitYearID,beginModelYearID,endModelYearID,cumFractionRetrofit,retrofitEffectiveFraction
county/startsageadjustment=sourceTypeID,ageID,ageAdjustment
county/startsmonthadjust=monthID,sourceTypeID,monthAdjustment
county/hpmsvtypeday=yearID,monthID,dayID,HPMSVtypeID,VMT
county/sourcetypedayvmt=yearID,monthID,dayID,sourceTypeID,VMT
county/starts=hourDayID,monthID,yearID,ageID,zoneID,sourceTypeID,starts,StartsCV,isUserInput
county/startshourfraction=dayID,hourID,sourceTypeID,allocationFraction
county/startsperday=dayID,sourceTypeID,startsPerDay
county/startsperdaypervehicle=dayID,sourceTypeID,startsPerDayPerVehicle"

while IFS='=' read -r path header; do
  f="templates/${path}.csv"
  table="${path#*/}"
  [ -f "$f" ] || { bad "$f is missing"; continue; }
  got=$(head -n 1 "$f" | tr -d '\r')
  [ "$got" = "$header" ] || bad "$f header is '$got', expected '$header'"
  rows=$(( $(grep -c . "$f") - 1 ))
  case "$path" in
    county/*) [ "$rows" -eq 2 ] || bad "$f has $rows data rows, expected 2" ;;
    *) [ "$rows" -ge 1 ] || bad "$f has no data rows" ;;
  esac
  grep -q "$table.csv" templates/README.md 2>/dev/null || bad "templates/README.md does not mention $table.csv"
  # The single home for required columns, once docs/input_tables.csv exists
  if [ -f docs/input_tables.csv ]; then
    python3 -I - "$table" "$got" <<'PY' || bad "$f header does not contain the required_columns of docs/input_tables.csv"
import csv, re, sys
table, header = sys.argv[1], [c.lower() for c in sys.argv[2].split(",")]
rows = list(csv.DictReader(open("docs/input_tables.csv", encoding="utf-8")))
hit = [r for r in rows if r.get("table", "").lower() == table]
if not hit or "required_columns" not in hit[0]:
    sys.exit(0)   # table not listed there, or another layout: nothing to compare
req = re.sub(r"\([^)]*\)", " ", hit[0]["required_columns"])   # words in (...) are optional columns
need = [c.lower() for c in re.split(r"[;| ,]+", req) if c]
sys.exit(0 if all(c in header for c in need) else 1)
PY
  fi
done <<< "$expected"

[ "$fail" -eq 0 ] && echo "PASS"
exit "$fail"
