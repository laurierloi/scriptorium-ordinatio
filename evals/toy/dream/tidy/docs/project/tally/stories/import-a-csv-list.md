---
type: story
domain: team
project: tally
title: "Import a CSV list"
---

# Import a CSV list

## User story

As the one who keeps the house list, I want to import it from a CSV file, so that I do not type it again.

## Scope

`read(text)` in `import_csv.py`: one line for each expense, with a name and an amount such as `19.99`. Done.

## Acceptance

1. `Bread,19.99` becomes `("Bread", 1999)`.
2. A line whose amount is not written like `19.99`, `-5.00` or `7` or with a semicolon in it, is refused with an error, and nothing is imported.
