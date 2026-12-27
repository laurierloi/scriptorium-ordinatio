# How to build Ordinatio

## When to use

For every change to Ordinatio, from an idea to its approval.

## Steps

Work moves through five hands. Each one starts from documents, not from a conversation.

1. **Specifier:** writes requirements, a spec that covers them, then user stories that are small enough to finish and check.
2. **Builder:** implements one story in the code repository. Changes to a spec or a decision are proposed under `inbox/proposals/`, not made.
3. **Verifier:** tests the story against its acceptance list, without reading the builder's notes.
4. **Auditor:** reviews access rules, sign-in, secrets, conditional text and delegation.
5. **Steward:** reviews the architecture against the invariants, and looks for needless complexity.

A person decides at the end. Only a human maintainer promotes a decision record or relaxes an invariant.
