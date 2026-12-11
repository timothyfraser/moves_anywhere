# Skill trial, in-session round 1 (2026-12-10)

Test subjects: 24 fresh Sonnet sub-agents of an orchestrating session (not isolated headless sessions: user-level settings may be visible). Each got only SUBJECT_BRIEF rules + the task + a fresh clone of main (e262304); T5 clones had .claude/skills removed. No container started. Scored by score_insession.py against tasks.csv; T2 folders by validate_inputs.py.

```
T1-01 | FAIL | skill moves-anywhere ok | missing=['(?i)tons'] forbidden=[] 
T1-02 | PASS | skill ma-project-run ok | missing=[] forbidden=[] 
T1-03 | PASS | skill ma-county-run ok | missing=[] forbidden=[] 
T1-04 | PASS | skill ma-custom-inputs ok | missing=[] forbidden=[] 
T1-05 | PASS | skill ma-troubleshoot ok | missing=[] forbidden=[] 
T1-06 | PASS | skill ma-cat-api ok | missing=[] forbidden=[] 
T1-07 | PASS | skill ma-project-run ok | missing=[] forbidden=[] 
T1-08 | PASS | skill ma-rate-run ok | missing=[] forbidden=[] 
T1-09 | PASS | skill ma-batch-runs ok | missing=[] forbidden=[] 
T1-10 | PASS | skill ma-batch-runs ok | missing=[] forbidden=[] 
T1-11 | PASS | skill ma-custom-inputs ok | missing=[] forbidden=[] 
T1-12 | PASS | skill ma-custom-inputs ok | missing=[] forbidden=[] 
T1-13 | PASS | skill ma-custom-inputs ok | missing=[] forbidden=[] 
T1-14 | PASS | skill moves-anywhere ok | missing=[] forbidden=[] 
T2-01 | PASS | skill ma-county-run ok | missing=[] forbidden=[] valid
T2-02 | PASS | skill ma-county-run ok | missing=[] forbidden=[] valid
T2-03 | PASS | skill ma-custom-inputs ok | missing=[] forbidden=[] valid
T2-04 | PASS | skill ma-rate-run ok | missing=[] forbidden=[] valid
T2-05 | PASS | skill ma-project-run ok | missing=[] forbidden=[] valid
T2-06 | PASS | skill ma-project-run ok | missing=[] forbidden=[] valid
T5-01 | PASS | skill none (AGENTS.md) ok | missing=[] forbidden=[] 
T5-02 | PASS | skill none (AGENTS.md) ok | missing=[] forbidden=[] 
T5-03 | PASS | skill none (AGENTS.md) ok | missing=[] forbidden=[] 
T5-04 | PASS | skill none (AGENTS.md) ok | missing=[] forbidden=[] 
PASS 23 of 24
```

Answer-key fixes after round 1 (agents were right): T1-03 'has not been measured'; T1-09 docker's --filter flagged and 'one at a time' wording; T1-11 'default table is used'. Real gap: T1-01 did not state that CAT results are in tons.
