---
type: adr
domain: team
project: tally
title: "Who gets the odd cents"
---

# Who gets the odd cents

Status: accepted

## Context

After a division, some cents remain.

## Decision

They go to those with the largest weights first, because one cent matters least to them.

## Consequences

Every part of Tally that divides an amount follows this.
