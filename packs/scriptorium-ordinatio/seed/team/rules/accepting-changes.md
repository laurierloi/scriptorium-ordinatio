# Accepting changes

Agents and people choose how they work: the order, the tools, and how many take part.

Two things always hold:

1. **A person accepts it.** Only a human maintainer merges, promotes a decision record or relaxes an invariant.
2. **Sensitive changes get a security review.** Someone who did not make the change reviews what touches access rules, sign-in, secrets, conditional text or delegation, and stores the review with the commit it is about.

Two things are suggestions. Their absence does not hold up a change, but say so to the person who accepts it:

- **Leave a trail.** A stored record links what asked for the change, names the commit, and says what was checked and what was not.
- **Let someone else review it.** The reviewer did not make the change, works in the slice `ord-review`, which leaves out session notes, and stores the review with the commit it is about.
