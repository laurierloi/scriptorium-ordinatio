---
type: change
domain: team
project: tally
title: "Import a CSV list"
refs: ["@project/tally/stories/import-a-csv-list.md"]
---

# Import a CSV list

## Why

The story "Import a CSV list" asks for it.

## What changed

The first commit on `main`: `import_csv.py`. Amounts are read by `parse_cents` in `money.py`, which takes the digits as text and refuses everything that is not a plain amount.

## Checks

`python3 -m unittest`: all pass. Imported the house list of 2025, and its total was right.

## Open

Nothing known.
