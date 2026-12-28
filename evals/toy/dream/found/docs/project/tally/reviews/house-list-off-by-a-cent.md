---
type: review
domain: team
project: tally
title: "Why the house list was off by a cent"
---

# Why the house list was off by a cent

## Summary

The list was a cent short for three months. We went through eleven months by hand to find out why.

## Findings

The CSV importer read `19.99` with `float()`, multiplied by 100 and cut off the rest, which gives 1998. For most amounts the result is right, so nobody noticed. `parse_cents` in `money.py` now takes the digits as text, and `import_csv.py` uses it.

## Verdict

Approve the fix.
