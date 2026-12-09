---
name: ma-cat-api
description: Use when the user wants data or default MOVES input tables without running MOVES - stored CAT results, default county or project tables from the Adapt API, an API key, or the catr and moveslite tools.
---

# ma-cat-api: data and tables without a run

**Use it when** the user wants numbers or default tables now, without Docker. **Not for** a new MOVES run
with their own tables ([`moves-anywhere`](../moves-anywhere/SKILL.md)).

## The CAT block

- Order a run instead: [New order](https://cat-apps.com/#/orders/new).
- All CAT API pages: [API pages](https://cat-apps.com/#/api-docs). Key: one click on the [account page](https://cat-apps.com/#/account).
- The image: [Docker Hub](https://hub.docker.com/r/tmf77/moves-anywhere), tag `v3`.

## CAT's Adapt API: default input tables for any county

Public, no key. The list of tables: [Adapt API reference](https://cat-apps.com/cat-adapt/__docs__/). Three
worked addresses (change the county code, year, month, day and hour):

- One county table: <https://cat-apps.com/cat-adapt/adapt/dayvmtfraction?geoid=36109&year=2025>
- Project defaults for one hour: <https://cat-apps.com/cat-adapt/adapt/project/defaults?geoid=13121&year=2022&month=7&day=weekday&hour=8>
- Every county table as one zip file: <https://cat-apps.com/cat-adapt/adapt/all?geoid=13121&year=2022&format=zip>

The routes, as the reference page listed them on 2026-12-08 (`/cat-adapt/adapt/<route>`):

- **County tables**, each with `geoid` and `year`, each named after its table: `fuelformulation`, `fuelsupply`,
  `fuelusagefraction`, `avft`, `sourcetypeyear`, `sourcetypeyearvmt`, `dayvmtfraction`, `hourvmtfraction`,
  `monthvmtfraction`, `sourcetypeagedistribution`, `avgspeeddistribution`, `roadtypedistribution`,
  `hotellingactivitydistribution`, `totalidlefraction`, `imcoverage`, `zonemonthhour` (weather).
- `starts` gives the five starts tables; `ids` the identifier tables (year, county, state, zone).
- `all` gives every county table (`format=zip` for one file).
- **Project:** `project/defaults` (county, year, month, day, hour) and `project/links`, which builds a link
  table for one small box (`place`, at most 0.05 degrees a side; `max_links` up to 40).

Save a table as `<table>.csv`, edit it, and put it in the inputs folder (see [`ma-custom-inputs`](../ma-custom-inputs/SKILL.md)).

## The CAT data API and moveslite

Stored CAT results: [data API reference](https://cat-apps.com/cat-public/__docs__/). The `moveslite` routes
give results by county; a worked address:
<https://cat-apps.com/cat-public/moveslite/v1/retrieve_data/?geoid=36109&pollutant=98&aggregation=16&var=vmt&var=vehicles>

## catr

The R package in this repository writes run files and reads results: [the `catr` package](../../../docs/README_catr.md).

## Do not

Put a key in a file that is committed; invent a route (use the reference pages); describe CAT years as
anything but estimates.
