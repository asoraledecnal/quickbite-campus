---
name: survey-analysis
description: Recompute QuickBite Campus survey results from a Google Form / Sheets export and update docs/market-validation.md. Use when new responses come in or vendor surveys are digitized.
---

# Survey analysis

## Steps

1. Get the raw export (CSV from the Google Form responses sheet).
2. Filter out respondents not from Alangilan Campus.
3. Compute counts and percentages per question with a script (`scripts/survey_stats.py`). Show the denominator.
4. Update the table in `docs/market-validation.md` and the summary in `README.md`.
5. For vendor surveys (small sample), report counts ("2 of 2 vendors"), not percentages.

## Rules

- Numbers come from the data only. Never estimate or round in a misleading way.
- Keep personal information out of the repo; commit only aggregated results.
