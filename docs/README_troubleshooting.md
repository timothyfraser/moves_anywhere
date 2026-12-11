# `README`: troubleshooting

This page says how to tell what happened to a run, then lists the messages you may see, what causes each and what to do. Every message quoted here is printed by the scripts in `moves_anywhere/scripts`, unless the row says it comes from MOVES itself.

Part of the MOVES Anywhere guides: see the [index](README.md).

## How to tell what happened

Look at three files, in this order. They are written beside your inputs.

1. `run_manifest.json`: its `status` is `ok` or `failed`, and `stop_reason` gives the first failure in one line. It is written last, so if it is missing the run is still going or was killed. See [the run manifest](RUN_MANIFEST.md).
2. `moveslog.txt` (or `moveslog.txt.gz`): MOVES's own log. Read the last lines, and search for `ERROR`.
3. `diagnostics.txt`: the notes the adapters wrote, including every default that was used.

The adapter messages (`imported custom table`, `adapted default table`) go to the container's own output, not to `moveslog.txt`. Run `docker run` without `-d`, or `docker logs`, to read them.

## Message, cause, fix

| Message | Cause | Fix |
|----|----|----|
| `MOVES produced no results: see moveslog` | MOVES refused the run and still exited 0, so nothing was written. The usual cause is a project run file that breaks a rule, or a county run with no `parameters.json`. | Read the end of `moveslog.txt` for MOVES's first error, then fix that input. |
| I gave a month table (`hotellingmonthadjust`, `startsmonthadjust`, `idlemonthadjust`) and nothing changed | The run aggregates results by year, and MOVES resets those tables to 1 (or averages them) before it builds activity (`PreAggYEAR.sql`). The log has a `---note:` line saying so. | Aggregate by month: `aggregateBy` and `outputtimestep` Month in `rs_custom.xml`. See [when a table changes results](README_MOVES_inputs.md#when-a-table-changes-results). |
| `required output missing: data.csv.gz` | The run ended without its main result. MOVES's own log may also say `RoadTypeDistribution is empty`: a table you supplied has the wrong column names. | Check each file you supplied against the columns in [`input_tables.csv`](input_tables.csv). |
| `more than one hour (` followed by the hours | A project run is exactly one hour, one day type and one month. | Set `beginhour` and `endhour` to the same hour in `rs_custom.xml`. See [project-scale runs](README_project_scale.md). |
| `vehicle mix for link 1 sums to 0.9, not 1` | The rows of `linksourcetypehour.csv` for a link must add up to 1 (a tolerance of 0.0001). | Fix the shares for that link, or delete the file to use the default vehicle mix. |
| `48 links would be written, more than MAX_LINKS 40` | A place gave more links than the limit. Each link costs about a minute of MOVES. | Choose a smaller place, or raise `max_links`. See [link sources](README_link_sources.md). |
| `link.csv is missing from the inputs folder` | A project run needs `link.csv`, or a `place` in `parameters.json` so the image builds the links. | Add `link.csv` or a `place`. |
| `parameters.json: rs_custom.xml disagrees on hour: run file 9, parameters.json 8` | Your `rs_custom.xml` and `parameters.json` name different values for the same setting. | Make them agree, or delete one. |
| `modelscale must be Inv; rates are not supported` | A project run was asked for in rate mode. | Use an inventory run, or run rates at county scale. |
| `request failed with status` followed by a number and a federal address | The federal road or elevation service did not answer. This is outside the image. | Try again later. A link whose grade came out as 0 is noted as `request failed twice` or `elevation response unusable` in `diagnostics.txt`; rerun to get the real grade. |
| `give one VMT table only; found sourcetypedayvmt, sourcetypeyearvmt. Remove the others from inputs.` | The inputs folder holds more than one VMT form (`sourcetypeyearvmt`, `sourcetypedayvmt`, `hpmsvtypeyear`, `hpmsvtypeday`). MOVES takes one; earlier releases picked one silently. | Keep the one you mean and remove the others. A daily form (`sourcetypedayvmt`, `hpmsvtypeday`) is for county runs only; a project run needs `sourcetypeyearvmt.csv`. |
| `bogus.csv is not an input table MOVES Anywhere can use. See docs/input_tables.csv.` | The inputs folder holds a csv that is neither one of the 40 input tables nor a file the image writes. | Rename it to an input table name, or remove it. |
| `zone.csv is a table the image builds; remove this file.` | The image builds `county`, `state`, `year`, `zone`, `zoneroadtype`, `regioncounty`, `idleregion`, `opmodepolprocassoc` and `pollutantprocessassoc` itself and ignores yours. | Remove the file. A folder that holds `movesoutput.csv` or `sums.csv` counts as a finished run and may keep them. |
| `_avft.csv looks like an adapted table; rename it to avft.csv` | A file starting with `_` is one the image writes. A copy you put in `inputs/` used to be overwritten silently. | Rename it without the leading underscore, so the image uses it as your table. A `_` file the image wrote in an earlier, failed run is listed in `inputs/_written_by_image.txt` and is not refused. |
| A table you supplied (starts, hotelling, idle, retrofit and the others in `docs/input_tables.csv`) seems ignored | Earlier releases did not carry every user table into the run. From 3.3.0 the image reads them and writes `_<table>.csv`. | Look for `---used your table:` in the log. |
| `Too many counties selected`, or totals far too low | MOVES's own message. State and national runs are not supported. | Run each county on its own and add the results. |
| `Too many hours selected` | MOVES's own message for a project run with more than one hour. | As for `more than one hour` above. |

## Situations with no message

**My starts or hotelling table had no effect.** In release 3.2.0 a file for `starts`, `startshourfraction`, `startsperday` or `startsperdaypervehicle` is read and then dropped, although the log prints `imported custom table`.

Files for `hotellinghoursperday`, `hotellinghourfraction`, `hotellingagefraction` and `hotellingmonthadjust` are never read. Only `hotellingactivitydistribution` changes hotelling. The full list is [`input_tables.csv`](input_tables.csv).

**Docker cannot find my folder on Windows.** In Git Bash, a path that starts with `/` is rewritten into a Windows path, and that breaks the part after the colon in `-v`. Put `MSYS_NO_PATHCONV=1` in front of the `docker run` line, and give the host folder as `C:/...`.

**Results "differ" between two runs.** The run id and timestamps differ, so file hashes differ. Compare the sums of `data.csv` by key, or its `sha256` in the manifest, instead.

**The run is slow.** A county run takes a few minutes. Fewer pollutants is the biggest saving, and each project link adds about a minute. How much time a short pollutant list saves on a county run has not been measured, so do not promise a figure. The codes, and what each brings in: [pollutant IDs](README_county_runs.md#pollutant-ids).

How to ask for fewer: [asking for fewer pollutants](README_county_runs.md#asking-for-fewer-pollutants). MOVES uses about one core at a time (the note at the top of `moves_anywhere/run.sh`), so do not promise that a higher `--cpus` makes a run faster.

**I asked for a state or the nation.** Not supported. Run counties one at a time.
