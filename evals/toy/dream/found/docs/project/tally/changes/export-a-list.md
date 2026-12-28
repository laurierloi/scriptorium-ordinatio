---
type: change
domain: team
project: tally
title: "Export a list"
---

# Export a list

## Why

People want to open the list in a spreadsheet.

## What changed

`export.py` writes one line for each expense.

## Checks

`python3 -m unittest`: all pass.

## Open

Corrected two days later: a refund of 5.00 was exported as 5.00 instead of -5.00. The tests had only payments.
