# MOVES Anywhere: notes for AI agents

Read this first. Then load one skill, the front door: [`moves-anywhere`](.claude/skills/moves-anywhere/SKILL.md).
It reads the user's request and loads the other skills for you; you do not pick among them yourself. Every fact
has one home, listed at the end; link to it, do not copy it.

- [Do you need to run MOVES yourself?](#do-you-need-to-run-moves-yourself)
- [The repository](#the-repository)
- [Four kinds of run, and the skill for each](#four-kinds-of-run-and-the-skill-for-each)
- [Rules](#rules)
- [Where each fact lives](#where-each-fact-lives)

## What MOVES Anywhere is

MOVES is EPA's model of emissions from cars, trucks and buses (the current model is MOVES5).

MOVES Anywhere runs MOVES in one Docker container on Windows, Mac or Linux: county totals, county emission
rates, or road links for one hour (project runs, beta).

You give a few settings and any input tables you have; the image fills in the rest from county data and
MOVES defaults, then writes results, a run manifest and a replication kit.

CAT (Climate Action in Transportation, Cornell) runs this same image for you on its website.

## Do you need to run MOVES yourself?

Usually not. Start here, in this order, for a planner with no input tables:

1. **Order the run in CAT.** Sign in, then [New order](https://cat-apps.com/orders/new) (county or project).
   CAT runs MOVES Anywhere and keeps the results. Project orders: [the CAT guide](https://cat-apps.com/docs/project-runs).
2. **Get tables without a run.** CAT's [data API](https://cat-apps.com/cat-public/__docs__/) gives stored
   results; the [Adapt API](https://cat-apps.com/cat-adapt/__docs__/) gives the default input tables for any
   county, with no key. Skill: [`ma-cat-api`](.claude/skills/ma-cat-api/SKILL.md).
3. **An API key** is one click on the [account page](https://cat-apps.com/account).
4. **Run it yourself** for more control: the image is on [Docker Hub](https://hub.docker.com/r/tmf77/moves-anywhere)
   as `tmf77/moves-anywhere:v3`. Follow the [README quick start](README.md#quick-start).

The front-door skill makes this choice and every later one: [`moves-anywhere`](.claude/skills/moves-anywhere/SKILL.md).

## The repository

| Path | What is there |
|---|---|
| [`README.md`](README.md) | The quick start (CI runs it for real on each pull request) |
| [`moves_anywhere/`](moves_anywhere/) | The image: `Dockerfile`, `run.sh`, `run.ps1`, the pipeline in `scripts/` |
| [`moves_anywhere/inputs_project/`](moves_anywhere/inputs_project/) | A worked project run (Tompkins County, NY) |
| [`catr/`](catr/) | The R package: write run files (`custom_rs`), read results |
| [`docs/`](docs/README.md) | The guides; start at the index |
| [`templates/`](templates/) | Blank input tables with two example rows each |
| [`examples/`](examples/) | Finished example runs made by `v3.2.0`, inputs and results |
| [`.claude/skills/`](.claude/skills/) | The skills: one front door (`moves-anywhere`) and the seven it loads |
| [`tests/`](tests/) | Checks for these files (`tests/test_agent_files.sh`) |

## Four kinds of run, and the skill for each

| Run | You give | You get | Skill |
|---|---|---|---|
| County totals | a run file, `parameters.json`, any tables you have | `data.csv` | [`ma-county-run`](.claude/skills/ma-county-run/SKILL.md) |
| County emission rates | a run file made with `.rate = TRUE` | the rate tables | [`ma-rate-run`](.claude/skills/ma-rate-run/SKILL.md) |
| Project, your own links | `link.csv` and `parameters.json` | `linkdata.csv` | [`ma-project-run`](.claude/skills/ma-project-run/SKILL.md) |
| Project for a place | `parameters.json` with a `place` box | built links and `linkdata.csv` | [`ma-project-run`](.claude/skills/ma-project-run/SKILL.md) |

"Where does my data go?": [`ma-custom-inputs`](.claude/skills/ma-custom-inputs/SKILL.md). A run failed or looks
wrong: [`ma-troubleshoot`](.claude/skills/ma-troubleshoot/SKILL.md). Many runs (counties, years, scenarios):
[`ma-batch-runs`](.claude/skills/ma-batch-runs/SKILL.md).

## Rules

- **Never invent a flag, key or column.** `run.sh` takes a folder and three options; `parameters.json` keys
  are listed in the guides. If it is not written there, it does not exist.
- **One hour per project run.** A day is 24 runs.
- **State and national runs are not supported.** They fail, or give totals far too low. Use counties.
- **The New York fuel tables in the image are intentional.** Do not replace them or call them wrong.
- **Results are estimates.** Project runs are for screening, research and teaching, not regulatory hot-spot
  analysis (see the README).
- **In 3.2.0, eight kinds of user table have no effect:** the four starts tables and four of the five hotelling
  tables. The run still finishes. Check [`docs/input_tables.csv`](docs/input_tables.csv), column `user_file_used`, before you tell a user
  their table was used.
- Name the image by its tag (`v3`, `v3.2.0`). The digest lives only in [`docs/PINS_v3.md`](docs/PINS_v3.md).
- Every web address you give a user must be in [`docs/links.csv`](docs/links.csv).
- **CAT links are path addresses** (`https://cat-apps.com/about`), never `#/`. The `#/` form only works on the Posit Connect host agents test against; never copy it into a file. Before every commit: `git diff --cached -U0 | grep -nE '^\+.*(cat-apps\.com|/cat(-dev)?)/#/'` must print nothing; `tests/test_agent_files.sh` also fails on `cat-apps.com/#/`.

## Where each fact lives

| Fact | Its one home |
|---|---|
| Which input tables are accepted, their columns, whether a user's file is used | [`docs/input_tables.csv`](docs/input_tables.csv) |
| Link-table templates | [`templates/project/`](templates/project/) |
| Image tags and digest | [`docs/PINS_v3.md`](docs/PINS_v3.md) |
| Run commands | [`README.md` quick start](README.md#quick-start) |
| Public web addresses | [`docs/links.csv`](docs/links.csv) |
| Failure messages and fixes | [`docs/README_troubleshooting.md`](docs/README_troubleshooting.md) |
| Example runs | [`examples/`](examples/) |
| What a replication kit is and how to rerun one | [`docs/REPLICATION_KIT.md`](docs/REPLICATION_KIT.md) |
| How NEI activity data fills vehicle counts, VMT and hotelling | [`docs/APPENDIX_NEI_ACTIVITY_RULES.md`](docs/APPENDIX_NEI_ACTIVITY_RULES.md) |
| Every `parameters.json` key (county) | [`docs/README_county_runs.md`](docs/README_county_runs.md) |
| Pollutant IDs and names (98 is CO2 equivalent) | [Pollutant IDs](docs/README_county_runs.md#pollutant-ids) |
| Asking `custom_rs()` for fewer pollutants | [Asking for fewer pollutants](docs/README_county_runs.md#asking-for-fewer-pollutants) |
| Vehicle (source), fuel and road type IDs and names | [Vehicle, fuel and road type IDs](docs/README_county_runs.md#vehicle-fuel-and-road-type-ids) |
| Which years a county run takes | [Which years](docs/README_county_runs.md#which-years) |
| The Adapt API's routes (one per table) | [`ma-cat-api`](.claude/skills/ma-cat-api/SKILL.md#cats-adapt-api-default-input-tables-for-any-county) |
| How to find a county's FIPS code | [Finding a county's FIPS code](docs/README_county_runs.md#finding-a-countys-fips-code) |
| Drawing a place box on a map (CAT only) | [Drawing the box](docs/README_link_sources.md#drawing-the-box) |
| Every `parameters.json` key (project), link tables | [`docs/README_project_scale.md`](docs/README_project_scale.md) |
| What the run manifest says | [`docs/RUN_MANIFEST.md`](docs/RUN_MANIFEST.md) |
| Running many runs: ledger, resume rules, combining | [`ma-batch-runs`](.claude/skills/ma-batch-runs/SKILL.md) |
