---
name: writing-skills
description: Finds out whether a skill is worth having, then writes it and tests it against having none. Use when asked to add, change, shorten, merge or judge a skill, or when agents keep making the same mistake and someone wants instructions against it. Not for following an existing skill.
---
# Writing skills

Every skill costs attention in every task that loads it, and capable agents need few. Let the evidence decide.

1. **Watch it fail first.** Give a fresh agent a real task without the skill. If it does well, there is nothing to write.
2. **Take the simplest thing that works,** and go one step further only when a test shows that it falls short:
   1. Fix the cause: a clearer command, error message, template, test or access right works even when nobody reads a skill.
   2. A prompt: a sentence or two in the request, or in the role that sends it.
   3. A skill, when different requests need the same knowledge.
   4. A role, when the work needs access rights or a schedule of its own.
3. **Write only what was missing:** the fact, the limit or the reason, not steps that an agent finds by itself. Add one example of a good result.
4. **Make the description decide when it loads.** Say what it does, "Use when" with the situations in the words people use, and what it is not for. Try it on about ten requests, half of them near misses.
5. **Compare.** Run the same tasks with and without it, several times, with fresh agents. Drop each line that changes nothing.

Propose it as `inbox/proposals/<name>/SKILL.md`, with `name` and `description` in the frontmatter. Give the results of the comparison along with it, or say that it is untested. Once it is stored, ask a person to accept it: `ord request "<why>" -- promote <proposal> --to canonical --type skill`.

## Example

Seen: in 3 of 4 runs, agents changed `schema.sql` but not the generated types.

Weak, because agents know this and the description fits everything:

> description: Helps with the database.
> Always be careful with the schema. First read the schema. Then make your change. Then test it.

Better, but a test that fails when the two differ would be better still:

> description: Keeps the generated types in step with the database. Use when changing `schema.sql` or adding a migration. Not for queries.
> After a change to `schema.sql`, run `make types` and commit both. The build does not notice when they differ.
