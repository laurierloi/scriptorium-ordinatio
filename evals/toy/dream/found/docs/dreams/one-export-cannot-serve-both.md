---
type: dream
domain: team
title: "One export cannot meet both requirements for lists"
proposes: improve
---

# One export cannot meet both requirements for lists

## Observation

One requirement asks for semicolons in an exported list and another for commas. The export has no setting for it, so one of them is always broken.

## Evidence

- "Lists open in a spreadsheet" asks for semicolons, and "Lists go to the tax tool" for commas.
- `export.py` writes semicolons. I read it and did not run it.

## Suggestion

Laurier decides whether the export gets a choice of separator. Then one task adds it.

## Limits

I did not try the tax tool.
