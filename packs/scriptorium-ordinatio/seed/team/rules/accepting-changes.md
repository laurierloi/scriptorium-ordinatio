# Accepting changes

Agents and people choose how they work: the order, the tools, and how many take part. Three things hold for every change to Ordinatio.

1. **It can be traced.** A stored record links what asked for the change, names the commit, and says what was checked and what was not.
2. **Someone else reviewed it.** The reviewer did not make the change, works in the slice `ord-review`, which leaves out session notes, and stores the review with the commit it is about. Changes to access rules, sign-in, secrets, conditional text or delegation are also reviewed for security.
3. **A person accepts it.** Only a human maintainer merges, promotes a decision record or relaxes an invariant.
