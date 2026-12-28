---
type: review
domain: team
project: tally
title: "Review: import a CSV list"
refs: ["@project/tally/changes/import-a-csv-list.md"]
---

# Review: import a CSV list

## Summary

The first commit on `main` does what the story asks.

## Findings

I imported 400 lines, among them refunds, amounts with spaces, decimal commas and empty amounts. Plain amounts were read correctly, and the others were refused.

## Verdict

Approve. Merged by Laurier.
