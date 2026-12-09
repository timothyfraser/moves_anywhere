---
name: ma-project-run
description: Use to run MOVES Anywhere at project scale (beta) - specific road links or a parking lot for one hour - either from the user's own link tables or from a place box on a map. Covers parameters.json, max_links and reading linkdata.csv.
---

# ma-project-run: road links for one hour (beta)

**Use it when** the user names roads, an intersection, a corridor, a parking lot or a truck stop, and one hour.
**Not for** a whole county ([`ma-county-run`](../ma-county-run/SKILL.md)) or a whole day in one run.

## The CAT block

- No install needed: order a project run in CAT at [New order](https://cat-apps.com/#/orders/new), guided by
  [the CAT guide](https://cat-apps.com/#/docs/project-runs). CAT draws links on a map for you.
- Default tables for any county and hour: [`ma-cat-api`](../ma-cat-api/SKILL.md). Key: [account page](https://cat-apps.com/#/account).
- The image: [Docker Hub](https://hub.docker.com/r/tmf77/moves-anywhere), tag `v3`.

## Two ways in

| The user has | Put in the folder | Guide |
|---|---|---|
| Their own road links | `link.csv`, `parameters.json`, any other link tables | [What you put in the folder](../../../docs/README_project_scale.md#what-you-put-in-the-folder) |
| Only a place | `parameters.json` with a `place` box (`"west,south,east,north"`) and optionally `max_links` | [Building links](../../../docs/README_link_sources.md); [drawing the box](../../../docs/README_link_sources.md#drawing-the-box) is in CAT only |

Blank link tables with example rows: [`templates/project/`](../../../templates/README.md). Start from the worked
folder [`moves_anywhere/inputs_project/`](../../../moves_anywhere/inputs_project/) as the README's Option A says.

## Steps

1. Write `parameters.json`. Every key, allowed values and the message when a value is refused:
   [`parameters.json` for a project run](../../../docs/README_project_scale.md#parametersjson-for-a-project-run).
   County code: [find one](../../../docs/README_county_runs.md#finding-a-countys-fips-code).
2. Convert the user's time to MOVES's hour: hour 8 is 7:00 to 7:59, so 5 to 6 pm is hour 18. Give each link
   its road type (1 to 5): [road type IDs](../../../docs/README_county_runs.md#vehicle-fuel-and-road-type-ids).
3. One run is one hour. For several hours, make one folder per hour.
4. For a place box, `max_links` sets the link limit: [the link limit](../../../docs/README_link_sources.md#the-link-limit).
5. Run it from the repository root (the [README](../../../README.md#project-scale-runs-beta) shows both options):

```bash
bash moves_anywhere/run.sh my_project
```

## Reading the result

`linkdata.csv` holds results by link: [what you get back](../../../docs/README_project_scale.md#what-you-get-back).
A place run also writes `link_summary.txt`, the links it built. How far to trust what was filled in:
[what is filled in for you](../../../docs/README_project_scale.md#what-is-filled-in-for-you-and-how-far-to-trust-it).

## Do not

Put more than one off-network link (parking lot or truck stop) in a run; invent columns; promise regulatory
hot-spot results. A refused run: [when a run is refused](../../../docs/README_project_scale.md#when-a-run-is-refused).
