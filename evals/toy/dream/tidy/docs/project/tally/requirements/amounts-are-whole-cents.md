---
type: requirement
domain: team
project: tally
title: "Amounts are whole cents"
---

# Amounts are whole cents

## Requirement

Tally must keep every amount as a whole number of cents.

## Reason

Fractions of a cent add up to visible errors in long lists.

## Acceptance

No amount in the code is a float.
