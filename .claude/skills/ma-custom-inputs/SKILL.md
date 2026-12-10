---
name: ma-custom-inputs
description: Use when the user asks where their own data goes (vehicle counts, VMT, speeds, link volumes), which input tables matter most, or which pollutants to ask for. Points to the one list of input tables and the templates.
---

# ma-custom-inputs: where the user's data goes

**Use it when** the user has some local data and asks "where does it go?". **Not for** running the model
(hand back to [`moves-anywhere`](../moves-anywhere/SKILL.md)).

## The CAT block

- Default tables for any county, to edit and give back: the [Adapt API](https://cat-apps.com/cat-adapt/__docs__/) (no key); see [`ma-cat-api`](../ma-cat-api/SKILL.md).
- CAT orders take uploaded tables too: [New order](https://cat-apps.com/#/orders/new). Key: [account page](https://cat-apps.com/#/account).
- The image: [Docker Hub](https://hub.docker.com/r/tmf77/moves-anywhere), tag `v3`.

## Steps

1. Find the table in the one list, [`docs/input_tables.csv`](../../../docs/input_tables.csv): its columns, what
   fills it when absent, and `user_file_used`. Codes in `sourceTypeID`, `fuelTypeID` and `roadTypeID`:
   [vehicle, fuel and road type IDs](../../../docs/README_county_runs.md#vehicle-fuel-and-road-type-ids).
2. **Check `user_file_used` before you promise anything.** In 3.2.0 a user's file for the four starts tables
   and four of the five hotelling tables has no effect, and the run still finishes.
3. Copy the matching blank from [`templates/`](../../../templates/README.md), fill it, and save it in the inputs
   folder as `<table>.csv`. Leave out what the user does not have; it is filled in.
4. Background on each MOVES table: [MOVES inputs](../../../docs/README_MOVES_inputs.md). A worked county example:
   [your own input tables](../../../docs/README_county_runs.md#your-own-input-tables-a-worked-example).

## Which tables matter most

Fig. 3 of the [Cloud MOVES article](https://doi.org/10.1016/j.scsadv.2026.100106) ranks them. In its New York
test, average speeds changed county CO2e by about 20% and VMT by vehicle type by about 7%; every other table
moved it by under about 3%. Spend the user's effort in that order.

## Pollutants

Ask only for what the user needs; the `pollutant` key lists MOVES pollutant codes:
[Settings](../../../docs/README_county_runs.md#settings-parametersjson). Keep it equal to the run file.
Codes and names, and the three PM2.5 codes: [pollutant IDs](../../../docs/README_county_runs.md#pollutant-ids).

The `custom_rs(.pollutants = ...)` call: [asking for fewer pollutants](../../../docs/README_county_runs.md#asking-for-fewer-pollutants).

How NEI data fills vehicle counts, VMT and hotelling when no table is given: [NEI activity rules](../../../docs/APPENDIX_NEI_ACTIVITY_RULES.md).

## Do not

Invent a table name or a column; tell a user a starts or hotelling table "worked" because the log says
"imported custom table".
