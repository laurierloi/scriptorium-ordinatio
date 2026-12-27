## User story

As someone who shares a holiday house, I want to split a bill by weight, so that a family of four pays more than one guest.

## Scope

A function `split(cents, weights)` in `money.py` that returns a list of whole cents, one per weight. No command line and no currencies.

## Acceptance

1. The shares add up to exactly `cents`.
2. Each share is first rounded down. Leftover cents go one each to the largest weights first; equal weights go in list order.
3. A weight of 0 gets 0.
4. A refund splits like a payment: `split(-100, w)` is `split(100, w)` with every sign turned.
