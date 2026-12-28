---
type: change
domain: team
project: tally
title: "Round up for the kitty"
---

# Round up for the kitty

## Why

The house meeting wants to round each bill up to a full euro and save the difference.

## What changed

A function that gives the rounded bill and the difference.

## Checks

`python3 -m unittest`: all pass, with 12 bills.

## Open

Taken out again after a week: when a shop paid money back, the kitty was charged. None of the 12 bills was a repayment.
