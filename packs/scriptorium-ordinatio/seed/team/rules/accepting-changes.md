# Accepting changes

Agents and people choose how they work: the order, the tools, and how many take part.

One thing always holds: **a person accepts it.** Only a human maintainer merges, promotes a decision record or relaxes an invariant.

Two things are suggestions. Do them where they are worth the effort, and do not hold up or report a change because they are missing:

- **Leave a trail.** A stored record links what asked for the change, names the commit, and says what was checked and what was not.
- **Let someone else review it.** The reviewer did not make the change, works in the slice `ord-review`, which leaves out session notes, and stores the review with the commit it is about. This helps most with access rules, sign-in, secrets, conditional text and delegation.
