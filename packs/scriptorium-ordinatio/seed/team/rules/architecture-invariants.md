# Architecture invariants

Every change to Ordinatio is reviewed against INV-01 to INV-11 of the design specification.
Section 2 of the specification also says how each one is verified.

- **INV-01, engine and configuration are separate:** the code contains no domain names, folder conventions, slice definitions, role names, relation predicates or document schemas, also in local mode.
- **INV-02, pure core and parser:** `ordinatio-core` and `ordinatio-parser` do no network, disk or database I/O.
- **INV-03, protocol-agnostic control plane:** `ordinatio-server` and `ordinatio-engine` never expose or track inodes, file descriptors or local paths, only domain-relative virtual paths.
- **INV-04, gateway state stays outside:** the sync state and blob cache of a mounted folder live outside that folder, and `index.sqlite` lives outside synced folders.
- **INV-05, IAM isolation in the database (server):** `scr_runtime` can only read the tables for access, providers and groups. Only `scr_admin` can change them.
- **INV-06, no linking by email (server):** outside logins are keyed on provider and subject, never on an email address.
- **INV-07, private and scoped documents are walled off:** a private document is reachable only by its owner, and by the owner's agents only when `owner_agents_allowed` is set. Scoped documents follow `document_grants`. `no_dream` keeps even shared documents from dreaming, and `model_policy` limits which models may read. Paths never reveal that someone else's document exists.
- **INV-08, ceiling for agents:** agents never hold `admin:*` or `doc:promote_canonical`. Delegation only narrows capabilities, domains, projects, model policy and lifetime, up to `max_delegation_depth`.
- **INV-09, conditional documents do not leak:** they fail closed on parse errors, can be saved only with `doc:read_raw`, ignore code, and keep conditional text out of the graph and the search index.
- **INV-10, crash-safe order of writing in local mode:** scan for secrets and heal, write the blob, append the journal line, commit SQLite, then update `files/`.
- **INV-11, one owner for shared logic:** committing, promoting, expiring and the generated views live once in `ordinatio-engine`, used by local mode and the server alike.

<!-- if: role=builder -->
Builders do not edit the specification, decision records or the verifier's tests.
<!-- endif -->
<!-- if: role IN (auditor, steward) -->
Reviewers name the invariant and the line of code in every finding.
<!-- endif -->

Only a human maintainer may relax an invariant.
