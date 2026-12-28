---
type: story
domain: team
project: tally
title: "Split a bill by weight"
---

# Split a bill by weight

## User story

As someone who shares a holiday house, I want to split a bill by weight, so that a family of four pays more than one guest.

## Scope

`split(cents, weights)` in `money.py`. Done.

## Acceptance

1. The shares add up to exactly `cents`.
2. Leftover cents go one each to the largest weights first; equal weights go in list order.
3. A refund splits like a payment, with every sign turned.
