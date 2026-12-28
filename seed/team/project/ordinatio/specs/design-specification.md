---
title: "Ordinatio & Scriptorium 2.0: design specification"
type: spec
domain: team
lint: ignore
---

# **Ordinatio & Scriptorium 2.0 — Complete Implementation Design Specification**

**Document Status:** Authoritative Consolidated Implementation Blueprint (Supersedes conflicting excerpts in archived chat logs and pre-freeze drafts)  
**Baseline Freeze Date:** December 24, 2026  
**Purpose:** Single self-contained specification providing everything an engineer or shell-capable cloud coding agent needs to implement, test, verify, audit, and deploy Ordinatio (engine & CLI) and Scriptorium 2.0 (declarative configuration packs & workspaces) from M1 through M4 and v2+ seams.

> **Built differently:** `docs/decisions.md` in the `ordinatio` repository lists where the code departs from this document, and `docs/status.md` lists what is tested. Where they differ from sections 3.1 to 3.3, they describe what exists.

# **1\. Executive Summary, Scope, Terminology & Precedence**

## **1.1 Vision & Core Principle**

Ordinatio & Scriptorium 2.0 implements a **team-first, co-extent backend with sliced POSIX filesystem projections** ("make it super dumb"):

* Humans (Obsidian Desktop/Mobile, VS Code, terminals) and agents (`rg`, `grep`, `sed`, `awk`, `jq`) interact with the exact same abstraction: a directory tree of plain Markdown files, YAML frontmatter, and generated read-only views (`_index.md`, `_graph/trama.jsonl`, `_templates/`, `_tombstones.jsonl`).  
* The backend maintains one versioned, permissioned, classified, graph-indexed corpus so dreaming and synthesis processes can operate over all authorized shared domains, while individual task agents receive only curated, narrow slices to prevent context tainting and unauthorized access.  
* Ordinatio contains **zero** hardcoded domain names, folder conventions, slice definitions, role names, relation predicates, or document schemas; all domain semantics live in declarative `scriptorium-*` Git configuration repositories.

## **1.2 Authoritative Precedence & Cutover Policy**

* **Approved Tracks:** Track 1 (structural coherency fixes resolved by the Dec 24, 2026 M0/M1 Baseline Freeze), Track 2 (T2-01–T2-08 security/privacy/governance), Track 3 (T3-01–T3-08 capability extensions), and Track 4 (T4-01–T4-10 FS edge cases, test matrix & UX error contract).  
* **Precedence:** Whenever earlier drafts or archived chat logs conflict with the Dec 24, 2026 Baseline Freeze (for example: `rdf_triples` vs. `rdf_quads`, denormalized columns on `rdf_quads`, `vault:*` vs. `doc:*`, or `UNIQUE(domain, path)` vs. split partial unique indexes), this consolidated specification wins.  
* **Terminology Rule (T1-05):** Reserve the word **vault** strictly for Obsidian Desktop/Mobile (e.g., opening a mounted directory as an Obsidian vault). Use **Scriptorium**, **instance**, **store**, **corpus**, **slice**, **workspace**, `files/`, and `doc:*` everywhere else.  
* **`vault:*` → `doc:*` Cutover:** **Fail fast with no dual-alias shim.** `ordinatio-config` rejects `vault:*` immediately with error code `UnknownCapabilityPrefix` naming the exact `doc:*` replacement.

## **1.3 In Scope vs. Explicit Non-Goals**

**In Scope (v0–v1+):**

* **v0 (`ord --local`):** Zero-ops local-first bootstrap safe for Google Drive / Dropbox \+ phone readability (`files/<domain>/<path>`, immutable SHA-256 blobs in `.ordinatio/objects/`, per-machine append-only JSONL logs in `.ordinatio/journal/`, disposable local `index.sqlite` outside synced folders).  
* **v1 (`ordinatio-server`):** Multi-user, multi-project team Control Plane backed by PostgreSQL (Row-Level Security, `scr_runtime` / `scr_admin` isolation) and S3/MinIO (`object_store`), multi-IdP AuthN (Google OIDC, Keycloak OIDC, Microsoft Entra ID OIDC, GitHub OAuth 2.0, `workload_jwt`), groups/roles, 21-capability ABAC, and short-lived JWKS session JWTs for external outbound MCP gateways.  
* **CLI-First Control Plane:** Static cross-platform `ord` binary with deterministic `--json` output and exit codes across macOS (ARM64/x86\_64), Linux (x86\_64/ARM64), Windows, and unprivileged Docker containers.  
* **File-Driven Data Plane:** POSIX filesystem slice interface with `0444`/`0644` enforcement, synthesized `_index.md`, `_templates/`, `_graph/trama.jsonl`, `_tombstones.jsonl`, and `_errors/*.err.md`.  
* **Cloud-Native & Mobile Agents:** Scoped slice bindings (FR-24, FR-25) with zero standing DB/SaaS secrets.  
* **Adaptable Knowledge Structures:** Configurable RDF predicate prefixes and typed `rdf_quads` (*Filare Trama*) supporting blackboards, Zettelkasten, ADR trees, and arbitrary dependency graphs with zero engine changes.  
* **Lifecycle & Packs:** Auto-healing frontmatter, upstream pre-commit secret/PII scanning, self-describing templates, progressive linting, in-place and derived promotion, TTL reaping with lean tombstones, commit-SHA-pinned pack layering (`scriptorium.toml` / `scriptorium.lock`), and cross-instance transfer bundles.

**Explicit Non-Goals & Deferred Items:**

* **No custom outbound MCP/tool proxy inside `ordinatio`:** External SaaS/engineering tools (GitHub, Linear, Slack, etc.) are enforced by off-the-shelf MCP gateways (Solo.io `agentgateway`, Pomerium, Bifrost, IBM ContextForge, Aembit/Okta) consuming Ordinatio JWKS JWTs or optional `ext_authz`.  
* **Deferred (v2+) — Inbound Control-Plane MCP (`ord mcp`):** No inbound Ordinatio MCP server in v1. Revisit only when whole-system queries, shell-less admin copilots, or structured dry-run admin inputs outgrow `ord --json`. Scriptorium content editing remains file-driven.  
* **Deferred (v2+) — `9P2000.L` microVM Driver (`ordinatio-driver-9p`):** The protocol-agnostic API and `ordinatio-gateway-core` boundary ship in v1; 9P transport ships in v2.  
* **Deferred (v2+) — Embedded OWL/SHACL/SPARQL Reasoner:** Semantic reasoning and SHACL validation attach externally as allowlisted/sandboxed validator hooks or verifier agents over exported *Filare Trama* quads.  
* **No custom web UI or rich-text editor:** Obsidian, VS Code, mobile Markdown apps, and POSIX shells serve as the UI.  
* **No multi-tenant DB sharing across separate trust boundaries:** Isolate personal, corporate, and client trust boundaries in separate Postgres \+ S3 instances accessed via CLI contexts (`ord --ctx=<instance>`).  
* **No embedded LLM orchestrator:** Ordinatio stores declarative role manifests, `cron_leases`, proposal caps, and `runs` ledger; external runners/cron containers claim leases and post summaries.

## **1.4 Honest v0 → v1+ Parity Boundary**

v0 provides **behavioral, data-model, and API contract parity** with v1+ via shared Rust traits (`BlobStore`, `MetadataStore`, `ControlPlane`). Database-enforced guarantees—PostgreSQL RLS, scr\_runtime / scr\_admin DB role isolation, tamper-resistant `iam_audit_log` / `data_audit_log`, envelope-DEK crypto-shredding, cross-machine atomic locking, and live OIDC/JWKS login flows—cannot be identically replicated by SQLite \+ Drive/Dropbox and activate in v1+ with PostgreSQL \+ `ordinatio-server`.

# **2\. Architectural Invariants (INV-01 – INV-11)**

Every change keeps to these. A review by someone who did not make the change checks them:

| ID | Invariant | Verification Method |
| :---- | :---- | :---- |
| INV-01 | **Engine/Config Separation:** `ordinatio` contains zero hardcoded domain names, folder conventions, slice definitions, role names, relation predicates, or document schemas (including in `ord --local`). | Static review across `crates/` and `bins/`; verify `ordinatio-config` supplies all rules. |
| INV-02 | **Pure Core & Parser:** `ordinatio-core` and `ordinatio-parser` perform zero network, disk, or database I/O. | `Cargo.toml` dependency audit (no `tokio`, `sqlx`, `reqwest`, `std::fs`). |
| INV-03 | **Protocol-Agnostic Control Plane:** `ordinatio-server` and `ordinatio-engine` never expose or track POSIX inodes, file descriptors, or local paths outside domain-relative virtual paths. | API contract review (`ordinatio-protocol`). |
| INV-04 | **External Gateway State:** All gateway sync metadata (`state.json`, blob cache) lives strictly outside `/workspace` (and `index.sqlite` lives strictly outside Drive/Dropbox synced folders in v0). | Integration test verifying clean `/workspace` tree and non-synced DB path check. |
| INV-05 | **DB-Level IAM Isolation (v1+):** `scr_runtime` has `SELECT`\-only access to IAM/provider/group tables; only `scr_admin` can mutate IAM state. | SQL permission test \+ independent review of Postgres migrations. |
| INV-06 | **No Email Auto-Linking (v1+):** External IdP logins are keyed strictly on `(provider_id, external_sub)` (`sub`, `tid:oid`, or numeric GitHub `id`), never email. | Unit & security tests in `ordinatio-server/auth`. |
| INV-07 | **Private & Scoped Space Wall:** `visibility = 'private'` docs are reachable exclusively by `owner_id` (and owner-delegated agents only when `owner_agents_allowed = true`); `visibility = 'scoped'` enforces `document_grants`; `no_dream = true` excludes even shared docs from `dream:read_coextent`; `model_policy` gates AI/cloud egress. Path uniqueness never leaks existence across owners. | App-layer policy tests (v0) \+ Postgres RLS integration test matrix (v1+). |
| INV-08 | **Agent Least-Agency Ceiling:** Agents never hold `admin:*` or `doc:promote_canonical`; delegated runs enforce monotonic intersection across capabilities, domains, projects, `model_policy` floor, TTL, and `max_delegation_depth` (default `2`). | Policy unit tests \+ RLS enforcement tests \+ no `ord --local` god-mode bypass. |
| INV-09 | **Conditional Document Write & Quad-Leak Guard:** Files with `has_conditionals = true` fail closed on parse errors, reject commits without `doc:read_raw`, ignore code fences/inline code, and exclude conditional block bodies from global `rdf_quads` and FTS indexing. | `store_contract`, `control_plane_contract`, and parser fuzz tests across v0 and v1+. |
| INV-10 | **Crash-Safe v0 Write Order:** Because Drive/Dropbox files cannot share an ACID transaction with SQLite, v0 writes occur strictly in order: (0) secret scan \+ auto-heal → (1) temp+rename immutable blob → (2) append full JSONL journal line → (3) commit SQLite transaction → (4) update `files/` (pre-recording hash in watcher state). | Fault-injection test interrupting each step \+ `ord reindex` recovery test. |
| INV-11 | **Single Ownership & Shared Orchestration:** Commit, promote, reap, `_index.md`, `_tombstones.jsonl`, and `_graph/trama.jsonl` logic live once in `ordinatio-engine` (`ControlPlane` trait), shared identically by `LocalControlPlane` (v0) and `ordinatio-server` (v1+). | Architecture Steward crate dependency DAG review. |

# **3\. Two-Repository Architecture & Single Points of Ownership**

## **3.1 Repo 1: `ordinatio` (Rust Cargo Workspace)**

Compiles into two static binaries (`ordinatio-server` and `ord`).

```
ordinatio/
├── Cargo.toml                        # edition = "2024", resolver = "2"
├── migrations/
│   ├── sqlite/
│   │   ├── 0001_init.sql             # Frozen parity-safe SQLite DDL + FTS5
│   │   └── 0002_m3_m4_extensions.sql # external_bindings, external_exports, cron_leases, runs, proposal_feedback
│   └── postgres/
│       ├── 0001_core_tables.sql      # principals, groups, group_memberships, documents, document_versions, document_grants, uri_aliases, document_tombstones, events
│       ├── 0002_filare_trama.sql     # rdf_quads + doc_link_targets + search_tsv GIN + GSPO/partial indexes
│       ├── 0003_slices_and_rules.sql # slices, validation_rules, external_bindings, external_exports, cron_leases, runs, proposal_feedback
│       ├── 0004_iam_and_providers.sql# identity_providers, external_identities, capabilities, capability_bundles, capability_grants, principal_roles, iam_audit_log, data_audit_log
│       └── 0005_abac_rls.sql         # scr_runtime / scr_admin roles, grants, FORCE RLS policies
├── crates/
│   ├── ordinatio-core/               # Zero-I/O: Uri, UriAlias, Document, DocumentVersion, DocumentTombstone, RdfQuad, CallerContext, PathValidator, ErrorPayload
│   ├── ordinatio-protocol/           # Shared HTTP/SSE wire DTOs, ControlPlane trait, SearchRequest, ErrorPayload
│   ├── ordinatio-parser/             # Zero-I/O: frontmatter split/auto_heal, allowlisted <!-- if --> renderer, RdfQuad & LinkTarget extractor
│   ├── ordinatio-policy/             # 21-cap ABAC + model_policy/no_dream/source_trust evaluator, secret/PII scanner, RLS binder, progressive pulldown-cmark validator
│   ├── ordinatio-store/              # BlobStore (object_store), MetadataStore (SqliteStore/PostgresStore), GC/DEK hooks, feature-gated `sync-journal`
│   ├── ordinatio-config/             # Parses scriptorium.toml/lock, pack layering, SHA pinning, hook allowlist, _template parser, fail-fast vault:* rejection
│   ├── ordinatio-engine/             # Shared ControlPlane orchestration (LocalControlPlane + server), commit/promote/reap, _index.md/trama.jsonl/_tombstones.jsonl synthesis
│   ├── ordinatio-gateway-core/       # Transport-agnostic GatewayCore<C: ControlPlane>, SHA-256 cache, external state.json, .conflict & _errors/*.err.md
│   ├── ordinatio-driver-sync/        # v0/v1 POSIX driver: disk materialization, chmod 0444/0644, debounced notify watcher, atomic-save URI correlation
│   └── ordinatio-driver-9p/          # v2+ deferred (feature-gated 9P2000.L over virtio-9p/TCP)
├── bins/
│   ├── ordinatio-server/             # v1+ Axum HTTP/SSE API, multi-IdP AuthN, JWKS issuer, ext_authz, TTL reaper, GC worker, OTel
│   └── ordinatio-cli/                # Thin `ord` CLI wrapper delegating through protocol/engine/config DTOs (--json + deterministic exit codes)
└── deploy/
    ├── Dockerfile.server
    ├── Dockerfile.cli
    └── docker-compose.yml            # postgres + pgbouncer + minio + ordinatio-server
```

## **3.2 Baseline `Cargo.toml` Dependencies (Key Workspace Crates)**

```toml
[workspace]
resolver = "2"
members = [
"crates/ordinatio-core",
"crates/ordinatio-protocol",
"crates/ordinatio-parser",
"crates/ordinatio-policy",
"crates/ordinatio-store",
"crates/ordinatio-config",
"crates/ordinatio-engine",
"crates/ordinatio-gateway-core",
"crates/ordinatio-driver-sync",
"bins/ordinatio-cli",
# Added in v1+ / v2+:
# "bins/ordinatio-server",
# "crates/ordinatio-driver-9p",
]

[workspace.package]
edition = "2024"

[workspace.dependencies]
tokio = { version = "1", features = ["full"] }
serde = { version = "1", features = ["derive"] }
serde_json = "1"
serde_yaml_ng = "0.10"
indexmap = { version = "2", features = ["serde"] }
sqlx = { version = "0.8", features = ["runtime-tokio", "sqlite", "chrono", "uuid"] } # add "postgres" in M2
object_store = { version = "0.11", features = ["fs"] } # add "aws" in M2
pulldown-cmark = "0.12"
notify = "7"
notify-debouncer-mini = "0.5"
sha2 = "0.10"
hex = "0.4"
ulid = { version = "1", features = ["serde"] }
chrono = { version = "0.4", features = ["serde"] }
clap = { version = "4", features = ["derive"] }
thiserror = "2"
proptest = "1"
async-trait = "0.1"
```

**Note on INV-02:** `ordinatio-core` and `ordinatio-parser` must NOT depend on `tokio`, `sqlx`, `object_store`, `notify`, `reqwest`, or `std::fs`.

## **3.3 Single-Ownership Crate Matrix**
| Capability | Single Owning Crate | Abstraction Seam | v0 (`ord --local` + Drive/Dropbox) | v1+ (`ordinatio-server` + Postgres/S3) |
| --- | --- | --- | --- | --- |
| Domain model & invariants | `ordinatio-core` | Pure structs/newtypes (`Uri`, `Document`, `RdfQuad`, `CallerContext`, `PathValidator`, `ErrorPayload`) | Same crate | Same crate |
| Wire / RPC contracts | `ordinatio-protocol` | Protocol-agnostic DTOs + `ControlPlane` trait | Same crate | Same crate |
| Parsing & auto-heal | `ordinatio-parser` | `auto_heal(bytes, HealContext)`, `<!-- if -->` renderer, `RdfQuad` + `LinkTarget` extractor | Same crate | Same crate |
| Policy, linting & scanning | `ordinatio-policy` | `PolicyEngine`, secret/PII scanner, progressive `pulldown-cmark` validator | App-layer only | App-layer + Postgres RLS binder (`SET LOCAL app.*`) |
| Config & packs | `ordinatio-config` | `ScriptoriumConfig` (`scriptorium.toml`/`lock`, layering, `_template`) | Loads local repo | `ord apply` |
| Blob storage | `ordinatio-store` | `BlobStore` (`sha256/<ab>/<full>`, `exists_scoped`) | `LocalFileSystem` (`.ordinatio/objects/`) | `AmazonS3` (S3 / MinIO / GCS) |
| Metadata, graph & events | `ordinatio-store` | `MetadataStore` (separate `sqlite/` and `postgres/` dialects) | `SqliteStore` (`~/.local/share/ordinatio/index.sqlite`) | `PostgresStore` (RLS + `scr_runtime`/`scr_admin`) |
| v0 sync journal & mirror | `ordinatio-store` (`sync-journal` feature) | `JournalStore` + `files/` projection | `.ordinatio/journal/<machine>.jsonl` + `files/` | Compiled out on server builds |
| Control-plane orchestration | `ordinatio-engine` | `ControlPlane` impl, commit/promote/reap, `_index.md`/`trama.jsonl`/`_tombstones.jsonl` | `LocalControlPlane` (in-process) | Hosted by `ordinatio-server` |
| Client sync, cache & conflicts | `ordinatio-gateway-core` | `GatewayCore<C: ControlPlane>` (external `state.json`, cache, `.conflict`, `_errors/`) | Calls `LocalControlPlane` | Calls `HttpControlPlaneClient` |
| POSIX filesystem driver | `ordinatio-driver-sync` | Materializer (`0444`/`0644`), debounced `notify` watcher | Same crate | Same crate (swappable with `driver-9p` in v2) |

## **3.4 Repo 2: `scriptorium-*` (Configuration Repos)**
```text
scriptorium-acme/
├── scriptorium.toml    # Instance ID, default TTLs, prefix maps, relation schemas, assets, trust/hook allowlists
├── scriptorium.lock    # Pinned Git commit SHAs & SHA-256 tree digests (+ optional signatures)
├── domains/            # Domain metadata, allowed doc types, default visibility, model_policy
├── identities/         # Role/archetype bundles, groups, agent definitions, providers (iam.yaml)
├── slices/             # Declarative slice selectors + budgets + projection_layout
├── templates/          # Self-describing templates (_template: header + checks + Markdown body)
├── migrations/         # Optional declarative doc codemod manifests (v1_to_v2.yaml, T3-07)
├── roles/              # Optional autonomous role/run manifests (cron, caps, circuit breaker, T3-05)
└── seed/               # Bootstrap canonical docs (rules/, skills/)
```

# **4\. Addressing, Path Conventions, Frontmatter & Templates**

## **4.1 Canonical URI Format & `uri_aliases` (FR-01, T1-02)**

* **Format:** `scr://<domain>/<type>/<ulid>` (lowercase domain/type, Crockford Base32 ULID).  
* **ULID Preservation Rule (Freeze):**  
  * Ordinary rename/move within same `(domain, type)`: **preserves `uri`**, lineage, and `rdf_quads`.  
  * In-place cross-domain move or type reclassification (e.g., `proposal` → `skill` during `ord promote`): **preserves `<ulid>`** (e.g., `scr://personal/proposal/01JABC` → `scr://acme/skill/01JABC`), inserts `(old_uri, new_uri, reason, created_at, created_by)` into `uri_aliases`.  
  * *Derived* promotion: **mints a new `<ulid>`** and records `(domain, new_uri, prov:wasDerivedFrom, source_uri, 'uri', '', new_uri)`.  
* **1-Hop Flattening & Cycle Guard:** Inside the same transaction as alias insertion, run:  
  `UPDATE uri_aliases SET canonical_uri = :new_uri WHERE canonical_uri = :old_uri;`  
  Reject cycles and guard resolution with `max_hop = 4`.  
* **No hard FK on `uri_aliases.canonical_uri`:** Allows `Alias → Tombstone` to survive TTL expiry, hard purge, and `ord migrate`. Application validation (`ordinatio-engine`, `ord fsck`) checks `canonical_uri` against `documents ∪ document_tombstones`.  
* **Resolution Order (`UriLookup`):** `Live` (returns document) → `Aliased` (transparently resolves to `canonical_uri`, emits advisory `AliasedUri` warning in `ord lint` / Curator) → `Tombstoned` (returns typed tombstone stub, never live content) → `NotFound` (`BrokenLink`).

## **4.2 Domain-Relative `path` & Split Uniqueness (T1-01, T1-04, T4-01)**

* `domain`: lowercase ASCII slug (e.g., `acme`, `personal`).  
* `path`: **strictly domain-relative** — no leading slash, no trailing slash, forward slashes (`/`) only, normalized to **lowercase UTF-8 NFC**.  
  * Valid: `rules/architecture-invariants.md`, `project/alpha/tasks/fix-auth.md`.  
  * Invalid: `/rules/foo.md`, `acme/rules/foo.md`, `project\alpha\tasks\fix-auth.md`, `files/acme/rules/foo.md`.  
* `display_path`: optional field preserving user casing (e.g., `project/alpha/Architecture Notes.md`). Two files differing only by casing or Unicode NFC/NFD normalization reject the second commit with `409 Conflict` (`PathNormalizationCollision`) and rename guidance.  
* **Cross-Platform Validation (`PathValidator`, T4-01):** Reject Windows reserved names (`CON`, `PRN`, `AUX`, `NUL`, `COM1`–`COM9`, `LPT1`–`LPT9`, with or without extension), forbidden chars (`< > : " | ? *` and control chars), trailing `.` or space, path traversal (`..`), symlinks escaping root, segment \>200 bytes, and path \>200 chars (warn \>160).  
* **Split Partial Unique Indexes (`WHERE deleted_at IS NULL`):**  
  * `shared`: `(domain, path)`  
  * `private`: `(domain, owner_id, path)` (prevents collisions and existence probing, INV-07)  
  * `scoped`: `(domain, owner_id, path)` (prevents non-members from probing paths; multi-owner projections disambiguate with `~<short_owner>` or `scoped/<owner_id>/<path>`)  
* **Multi-Domain Projection Layout:** Slice YAML declares `projection_layout: flat | domain_prefixed | auto` (default `auto`: flat for 1 domain, `<domain>/<path>` for ≥2 domains).  
* **v0 Cloud-Sync Mapping:** On disk, v0 stores `files/<domain>/<path>`; `ord sync` strips `files/<domain>/` to derive `(domain, path)`.

## **4.3 Canonical Folder Taxonomy (Configured via `scriptorium.toml`, INV-01)**

| Domain-Relative Path | Default Tier | Default Visibility | Default source\_trust / model\_policy | Projected Mode | Purpose |
| :---- | :---- | :---- | :---- | :---- | :---- |
| `rules/**` | `canonical` | `shared` | `human_authored (attested) / domain default` | `0444` (raw only with `doc:read_raw`) | Governance, invariants, conditional role checklists |
| `skills/**` | `canonical` | `shared` | `human_authored (attested) / domain default` | `0444` | Hardened wiki-skills, SOPs, procedures |
| `memories/**` | `canonical` | `shared` | `human_authored / attested` | `0444` | Distilled durable facts, preferences, decisions |
| `refs/**` | `working` | Inherits upstream\_acl | `untrusted_external / local_only` | `0444` (connector-written) | Reference-first external stubs with `upstream_acl_json` |
| `project/<project>/**` | `working` | `shared or scoped` | Caller-derived / local\_only | `0644` (if `doc:write_working`) | Active specs, tasks, ADRs, reviews, hypotheses |
| `inbox/proposals/**` | `working` | `shared or scoped` | Caller-derived / local\_only | `0644` (if `doc:propose_canonical`) | Agent, dreamer, `pack-updates/`, `schema-migrations/` candidates |
| `inbox/mobile/**` | `session` | `private` | `untrusted_external / local_only (TTL 14d)` | `0644` | Single canonical mobile capture drop zone (FR-24) |
| `inbox/transfers/<bundle-id>/**` | `working` | `shared or scoped` | `untrusted_external, no_dream=true, local_only` | `0644` | Quarantined cross-instance import landing zone (T3-08) |
| `dreams/**` | `working` | `shared` | `agent_derived (or untrusted_external if external refs)` | `0644` (if `dream:write_proposal`) | Cross-domain dreaming synthesis proposals |
| `session/<session-id>/**` | `session` | `private (default) or shared` | Caller-derived / local\_only | `0644` (if `doc:write_session`) | Ephemeral scratchpad & run logs (auto-TTL) |
| `private/**` | `working` | `private` | Caller-derived / local\_only | `0644` (owner only) | Personal private notes within a domain |
| `assets/**` | Inherits parent | Inherits parent | `untrusted_external / inherits` | `0444` or `0644` | Non-Markdown & binary assets \+ optional `<file>.meta.yaml` sidecars (T3-01) |

**Omitted `project` in `ord new`:** Templates support `default_domain_path`, and `scriptorium.toml` sets `default_unscoped_project = "general"` (never `_unscoped`, avoiding reserved `_` prefix collision).

**Reserved Gateway-Synthesized Prefixes (`_`):** Ordinary documents must NOT start with a top-level `_` segment (rejected with `422` \+ rename hint):

* `/workspace/_index.md` (`0444`) — Slice URIs, paths, access summary, available templates (`_template.description`), tombstone notices, capped/summary notice if over budget.  
* `/workspace/_graph/trama.jsonl` (`0444`) — Slice-scoped `rdf_quads` export retaining `src`.  
* `/workspace/_templates/` (`0444`) — Projected self-describing templates.  
* `/workspace/_tombstones.jsonl` (optional, `0444`) — Lean stubs for tombstoned URIs cited in this slice.  
* `/workspace/_errors/` (local) — Actionable `422` checklists (`<file>.err.md`).

## **4.4 Standard YAML Frontmatter & Non-Markdown Sidecars**

```
---
uri: scr://acme/task/01JGY8X9K2M4N5P6Q7R8S9T0V1
type: task                       # procedure | rule | memory | task | review | ref | dream | proposal | asset
domain: acme
project: alpha                   # optional; omit for domain-wide items
tier: working                    # session | working | canonical
visibility: shared               # private | scoped | shared
owner: user:jf
owner_agents_allowed: false      # optional; applies when visibility = private
model_policy: local_only         # none | local_only | approved_cloud (DB default: local_only)
no_dream: false                  # true excludes doc from dream:read_coextent
source_trust: human_authored     # human_authored | agent_derived | untrusted_external | mixed (DB default: untrusted_external)
status: active                   # active | deprecated | superseded (T3-06, optional canonical lifecycle)
superseded_by: null              # optional scr://... (emits scr:supersededBy quad)
review_by: null                  # optional YYYY-MM-DD (T3-06)
last_verified_at: null           # optional YYYY-MM-DD (T3-06)
pinned: false                    # blocks TTL expiry only (owner/editor)
template_version: 1              # T3-07 schema version
tags: [storage, v2]
ttl: 30d                         # optional; default 14d for tier=session
external_ref: https://...        # optional; reference-first pointer
derived_from: []                 # optional list of scr://... URIs (emits prov:wasDerivedFrom)
conditional: false               # derived read-only flag; true if valid <!-- if --> exists in body
refs:
  - scr://acme/rule/01JGY1...
relations:                       # optional pack-configured typed RDF edges (FR-26)
  bb:depends_on:
    - scr://acme/spec/01J...
---
```

**Fail-Closed Defaults:** Database defaults are `source_trust = 'untrusted_external'` and `model_policy = 'local_only'`. `auto_heal` assigns `human_authored` for `kind=human`, `agent_derived` for `kind=agent`, and `untrusted_external` for mobile/connector/transfer inputs; domains/templates opt into `approved_cloud` explicitly.

**Binary/Non-Markdown Assets (T3-01):** `assets.passthrough_globs` (e.g., `["assets/**", "*.png", "*.pdf", "*.m4a", "*.canvas"]`), `max_blob_bytes` (e.g., `26214400`), `allow_inline_text_types` (`.csv`, `.json`, `.toml`, `.txt`), `lazy_threshold_bytes` (e.g., `10485760`). Binaries skip YAML/auto-heal/RDF body parsing, store bytes directly in `BlobStore`, and use an optional sibling `<filename>.meta.yaml` sidecar for `uri`, `visibility`, `model_policy`, `no_dream`, `tags`, `refs`, or `rdf_quads` assertions. Above `lazy_threshold_bytes`, `SliceManifest` can emit `materialization: "stub"` (`<file>.ordstub.json` with `ord blob fetch <uri>`).

## **4.5 Self-Describing Templates & `scriptorium.toml`**

**Example Template (`templates/review.md`):**

```
---
# Stripped on `ord new`; read by ordinatio-config
_template:
  type: review
  schema_version: 1
  previous_version_grace: "30d"   # T3-07 warn legacy docs during grace
  description: "Structured peer or agent review of a proposal, PR, or hypothesis."
  default_path: "project/{{project}}/reviews/{{slug}}.md"
  default_domain_path: "project/general/reviews/{{slug}}.md"
  lint:
    session: off
    working: warn
    canonical: error
    enforce_for_roles: [reviewer]
  checks:
    required_frontmatter: [uri, type, domain, refs]
    required_headings: ["## Summary", "## Findings", "## Verdict"]
    min_refs: 1
# Kept in instantiated file
uri: "{{auto}}"
type: review
domain: "{{domain}}"
project: "{{project}}"
tier: working
refs: []
---

## Summary
<!-- 2-3 sentences on what is being reviewed -->

## Findings
-

## Verdict
<!-- Approve | Request Changes | Reject -->
```

**Example `scriptorium.toml`:**

```
[instance]
id = "acme"
ordinatio_compat = ">=0.1, <0.2"
default_unscoped_project = "general"
default_session_ttl_days = 14
max_delegation_depth = 2

[packs]
base = { repo = "org/scriptorium-base", tag = "v0.4.0", trust = "verified" }
eng  = { repo = "org/scriptorium-eng",  tag = "v0.2.1", trust = "org_internal" }

[assets]
passthrough_globs = ["assets/**", "*.png", "*.pdf", "*.m4a", "*.canvas"]
max_blob_bytes = 26214400
lazy_threshold_bytes = 10485760
allow_inline_text_types = [".csv", ".json", ".toml", ".txt"]

[rdf.prefixes]
scr = "https://ordinatio.local/ns/scr#"
prov = "http://www.w3.org/ns/prov#"
bb = "https://ordinatio.local/ns/blackboard#"
zk = "https://ordinatio.local/ns/zettelkasten#"

[validators]
allowed_hooks = [] # explicit allowlist/digest required (FR-34)

[[path_rules]]
glob = "project/*/tasks/**"
tier = "working"
type = "task"

[[path_rules]]
glob = "inbox/mobile/**"
tier = "session"
visibility = "private"
source_trust = "untrusted_external"
ttl_days = 14
```

## **4.6 `ordinatio-parser`: Pure Auto-Heal, Conditional Grammar & Extraction**

**Pure Contract (INV-02):**

```
pub struct HealContext<'a> {
    pub path: &'a str,                  // domain-relative lowercase-NFC
    pub display_path: Option<&'a str>,
    pub domain: &'a str,
    pub project: Option<&'a str>,
    pub caller_id: &'a str,
    pub caller_kind: PrincipalKind,     // Human | Agent | Service
    pub existing_uri: Option<&'a Uri>,
    pub path_rules: &'a [PathRule],     // INV-01
    pub prefix_map: &'a PrefixMap,      // INV-01
    pub default_session_ttl_days: u32,
    pub minted_ulid: Ulid,              // injected for deterministic tests
}

pub struct HealResult {
    pub document: ParsedDocument,
    pub normalized_bytes: Vec<u8>,
    pub modified: bool,
    pub actions: Vec<HealAction>,
    pub warnings: Vec<ParseWarning>,    // PathTypeMismatch, ConditionalLinkIgnored, AmbiguousWikilink, UnresolvedWikilink
}
```

**5-Stage Auto-Heal Pipeline:**

* **Split & Sanitize Frontmatter:** Strip UTF-8 BOM, normalize `\r\n` → `\n` inside YAML fence only. Classify as valid YAML, no frontmatter, or malformed YAML (abort cleanly on malformed YAML without overwriting file).  
* **Resolve Core Fields (Strict Precedence):** (1) Explicit frontmatter value (subject to policy/least-agency checks) → (2) Existing document identity (`existing_uri`, preventing duplicate URIs on `mv`) → (3) Config-driven longest-prefix `path_rules` match → (4) Domain defaults.  
* **Preserve Unknown Keys & Exact Body Bytes:** Deserialize into `CoreFrontmatter` \+ `extras: IndexMap<String, serde_yaml_ng::Value>` (preserving Obsidian keys like `aliases`, `cssclasses`, `publish`). **Never rewrite body bytes.** Append body bytes after closing `---` verbatim.  
* **Derive Structural Flags, `rdf_quads`, `LinkTarget`s & Unconditional FTS Text:** Parse with `pulldown-cmark`, ignoring fenced code blocks (```` ``` ```` / `~~~`), inline code spans (`` `...` ``), and conditional block bodies (`<!-- if -->` / `elseif` / `else`). Extract `[[scr://...]]`, `[[predicate::scr://...]]`, frontmatter `refs`/`derived_from`/`relations`, opted-in literal properties, wikilink targets (`stem`, `alias`, `heading` for T3-03), and `fts_unconditional_text` (T3-02).  
* **Compute `modified` & Emit `HealAction`s:** If all core fields were already valid, keep `modified = false` and exact original raw bytes.

**Conditional Text Formal Grammar (T1-07, Allowlisted):**

```
open_tag   := "<!--" ws* "if:" ws+ expr ws* "-->"
elseif_tag := "<!--" ws* "elseif:" ws+ expr ws* "-->"
else_tag   := "<!--" ws* "else" ws* "-->"
close_tag  := "<!--" ws* "endif" ws* "-->"

expr       := or_expr
or_expr    := and_expr (ws+ "OR" ws+ and_expr)*
and_expr   := unary_expr (ws+ "AND" ws+ unary_expr)*
unary_expr := "NOT" ws+ unary_expr | "(" ws* expr ws* ")" | atom
atom       := attr "=" value | attr " IN " "(" value ("," ws* value)* ")"
attr       := "role" | "group" | "domain" | "project" | "tier" | "cap"
```

**Conditional Safety Rules (INV-09):**

* Forbidden inside YAML frontmatter. Max nesting depth \= `4`.  
* Fenced code blocks and inline code spans are ignored (never trigger `has_conditionals = true`).  
* **Fail-closed on read:** Unclosed `<!-- if -->`, stray `<!-- endif -->`, unknown attribute/operator, invalid nesting, or depth \> 4 strips the affected block (through EOF if unclosed) and emits `ConditionalRenderError`.  
* **Strict validation on raw write (`doc:read_raw`):** Malformed conditional syntax returns `422` (`_errors/<file>.err.md`) with exact line, column, expected token, and quick-fix example.  
* **No quad or FTS leakage:** Parser skips conditional blocks during global `rdf_quads` and `fts_unconditional_text` extraction; emits `ConditionalLinkIgnored` advisory warning on `ord lint`.  
* **Read-only round-trip guard:** Callers without `doc:read_raw` receive rendered bytes with a distinct rendered SHA-256 projected `0444`; any commit to a `has_conditionals = true` doc without `doc:read_raw` is rejected outright.

## **4.7 Progressive Linting & Secret/PII Scanner (FR-16, FR-31, T2-03, T3-07)**

| Context / Tier | Enforcement Mode | Behavior |
| :---- | :---- | :---- |
| Pre-commit Secret/PII Scanner (all tiers) | **error (always on)** | Runs inside `ordinatio-policy::validator` **before** `BlobStore::put` or v0 journal append. Blocks API keys, private keys, tokens, `.env` blocks with `422` \+ line/col redaction guidance. Skips binary MIME types (optional lightweight check on plain-text passthroughs). |
| `session/` (`tier = session`) | **off** | Auto-heal \+ secret scan only. |
| `project/` (`tier = working`) | **warn** | Always succeeds (unless secret scan fails); honors `lint: ignore`. |
| Role-specific deliverables (`enforce_for_roles`) | **error (opt-in)** | Rejects with `422` \+ `/workspace/_errors/<file>.err.md`. |
| `canonical/` (`ord promote`) | **error (strict)** | Ignores `lint: ignore`. During `previous_version_grace`, docs with older `template_version` emit `LegacyTemplateVersion` warnings instead of hard `422` (T3-07). |

# **5\. Storage Design & Parity-Safe Schemas**

## **5.1 v0 Cloud-Sync Layout (Google Drive / Dropbox Safe, FR-20–FR-22)**

**Hard Rule:** Never place a live WAL SQLite database inside Google Drive or Dropbox.

```text
~/Dropbox/Scriptorium/                     # Synced across PC & Phone
├── .ordignore                             # Excludes .obsidian/, .trash/, .vscode/, .DS_Store, *.swp, _errors/, .conflict..md
├── files/                                 # Human/phone-readable current state (NOT vault/)
│   ├── personal/
│   │   ├── inbox/mobile/                  # Only folder exposed to mobile agent apps (FR-24)
│   │   ├── rules/
│   │   └── project/
│   └── acme/
└── .ordinatio/
├── objects/sha256//         # Write-once immutable SHA-256 blobs
├── journal/.jsonl         # Append-only per-device JSONL logs
└── snapshots/                         # Optional checksummed compaction snapshots (T4-09)

~/.local/share/ordinatio/                  # LOCAL DISK ONLY (never synced, INV-04)
└── index.sqlite                           # Disposable WAL Master Index, FTS5, rdf_quads, sync_state
```

## **5.2 Frozen Parity-Safe SQLite DDL (`migrations/sqlite/0001_init.sql`)**
```sql
PRAGMA journal_mode = WAL;
PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS documents (
    uri                  TEXT PRIMARY KEY,
    domain               TEXT NOT NULL,
    project              TEXT,
    path                 TEXT NOT NULL,             -- domain-relative lowercase-NFC
    display_path         TEXT,
    doc_type             TEXT NOT NULL,
    mime_type            TEXT,                      -- T3-01 (NULL for markdown or 'text/markdown')
    size_bytes           INTEGER CHECK (size_bytes IS NULL OR size_bytes >= 0),
    template_version     INTEGER CHECK (template_version IS NULL OR template_version >= 1), -- T3-07
    tier                 TEXT NOT NULL CHECK (tier IN ('session', 'working', 'canonical')),
    visibility           TEXT NOT NULL CHECK (visibility IN ('private', 'scoped', 'shared')),
    owner_id             TEXT NOT NULL,
    owner_agents_allowed INTEGER NOT NULL DEFAULT 0 CHECK (owner_agents_allowed IN (0, 1)),
    model_policy         TEXT NOT NULL DEFAULT 'local_only' CHECK (model_policy IN ('none', 'local_only', 'approved_cloud')),
    no_dream             INTEGER NOT NULL DEFAULT 0 CHECK (no_dream IN (0, 1)),
    source_trust         TEXT NOT NULL DEFAULT 'untrusted_external' CHECK (source_trust IN ('human_authored', 'agent_derived', 'untrusted_external', 'mixed')),
    status               TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'deprecated', 'superseded')), -- T3-06
    superseded_by        TEXT,
    review_by            TEXT,
    last_verified_at     TEXT,
    pinned               INTEGER NOT NULL DEFAULT 0 CHECK (pinned IN (0, 1)),
    legal_hold           INTEGER NOT NULL DEFAULT 0 CHECK (legal_hold IN (0, 1)),
    upstream_acl_json    TEXT,                      -- T2-08 (required for doc_type = 'ref' by policy)
    current_version_id   TEXT NOT NULL,
    blob_sha256          TEXT NOT NULL CHECK (length(blob_sha256) = 64),
    has_conditionals     INTEGER NOT NULL DEFAULT 0 CHECK (has_conditionals IN (0, 1)),
    origin_pack          TEXT,
    origin_sha256        TEXT CHECK (origin_sha256 IS NULL OR length(origin_sha256) = 64),
    expires_at           TEXT,                      -- UTC RFC 3339 or NULL
    deleted_at           TEXT,                      -- UTC RFC 3339 soft-delete marker or NULL
    updated_at           TEXT NOT NULL              -- UTC RFC 3339
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_documents_shared_path
    ON documents(domain, path) WHERE deleted_at IS NULL AND visibility = 'shared';
CREATE UNIQUE INDEX IF NOT EXISTS uq_documents_private_path
    ON documents(domain, owner_id, path) WHERE deleted_at IS NULL AND visibility = 'private';
CREATE UNIQUE INDEX IF NOT EXISTS uq_documents_scoped_path
    ON documents(domain, owner_id, path) WHERE deleted_at IS NULL AND visibility = 'scoped';
CREATE INDEX IF NOT EXISTS idx_docs_slice
    ON documents(domain, tier, visibility, model_policy) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_docs_expires
    ON documents(expires_at) WHERE deleted_at IS NULL AND expires_at IS NOT NULL AND pinned = 0 AND legal_hold = 0;

CREATE TABLE IF NOT EXISTS document_grants (
    uri                TEXT NOT NULL REFERENCES documents(uri) ON DELETE CASCADE,
    grantee_kind       TEXT NOT NULL CHECK (grantee_kind IN ('principal', 'group')),
    grantee_id         TEXT NOT NULL,
    can_write          INTEGER NOT NULL DEFAULT 0 CHECK (can_write IN (0, 1)),
    PRIMARY KEY (uri, grantee_kind, grantee_id)
);

CREATE TABLE IF NOT EXISTS document_versions (
    version_id         TEXT PRIMARY KEY,            -- ULID
    uri                TEXT NOT NULL REFERENCES documents(uri) ON DELETE CASCADE,
    parent_version_id  TEXT,
    blob_sha256        TEXT NOT NULL CHECK (length(blob_sha256) = 64),
    author_id          TEXT NOT NULL,
    act_as_id          TEXT,
    act_chain_json     TEXT,                        -- JSON array of delegating principals (T2-06)
    delegation_depth   INTEGER NOT NULL DEFAULT 0 CHECK (delegation_depth >= 0),
    created_at         TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_versions_uri_parent ON document_versions(uri, parent_version_id);

-- No hard FK on canonical_uri so Alias -> Tombstone survives expiry/purge & ord migrate
CREATE TABLE IF NOT EXISTS uri_aliases (
    alias_uri          TEXT PRIMARY KEY,
    canonical_uri      TEXT NOT NULL,
    reason             TEXT NOT NULL CHECK (reason IN ('domain_move', 'type_reclassify', 'promotion', 'merge', 'manual')),
    created_at         TEXT NOT NULL,
    created_by         TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_aliases_canonical ON uri_aliases(canonical_uri);

CREATE TABLE IF NOT EXISTS document_tombstones (
    uri                TEXT PRIMARY KEY,
    domain             TEXT NOT NULL,
    doc_type           TEXT NOT NULL,
    title              TEXT,
    author_id          TEXT,
    act_as_id          TEXT,
    last_version_id    TEXT,
    last_blob_sha256   TEXT CHECK (last_blob_sha256 IS NULL OR length(last_blob_sha256) = 64),
    summary_hint       TEXT CHECK (summary_hint IS NULL OR length(summary_hint) <= 240),
    reason             TEXT NOT NULL CHECK (reason IN ('ttl_expired', 'soft_deleted_purged', 'hard_purged', 'superseded')),
    created_at         TEXT NOT NULL,
    expired_at         TEXT NOT NULL,
    CHECK (reason <> 'hard_purged' OR (
        last_blob_sha256 IS NULL
        AND last_version_id IS NULL
        AND title IS NULL
        AND summary_hint IS NULL
        AND author_id IS NULL
    ))
);

-- Lean rdf_quads: domain is named graph slot g; ALL ACL/model_policy/no_dream/grants joined via source_uri -> documents
CREATE TABLE IF NOT EXISTS rdf_quads (
    quad_id            TEXT PRIMARY KEY,            -- SHA-256 hex of length-prefixed (domain, subject, predicate, object_value, object_kind, datatype, source_uri)
    domain             TEXT NOT NULL,
    subject            TEXT NOT NULL,
    predicate          TEXT NOT NULL,
    object_value       TEXT NOT NULL,
    object_kind        TEXT NOT NULL CHECK (object_kind IN ('uri', 'literal')),
    datatype           TEXT NOT NULL DEFAULT '',
    source_uri         TEXT NOT NULL REFERENCES documents(uri) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS idx_quads_gspo ON rdf_quads(domain, subject, predicate);
CREATE INDEX IF NOT EXISTS idx_quads_uri_obj ON rdf_quads(domain, object_value) WHERE object_kind = 'uri';
CREATE INDEX IF NOT EXISTS idx_quads_source ON rdf_quads(source_uri);

-- T3-03: Wikilink lookup index (distinct from uri_aliases; scoped strictly on query)
CREATE TABLE IF NOT EXISTS doc_link_targets (
    target_norm        TEXT NOT NULL,
    target_kind        TEXT NOT NULL CHECK (target_kind IN ('stem', 'alias', 'heading')),
    uri                TEXT NOT NULL REFERENCES documents(uri) ON DELETE CASCADE,
    PRIMARY KEY (target_norm, target_kind, uri)
);
CREATE INDEX IF NOT EXISTS idx_link_targets_norm ON doc_link_targets(target_norm);

-- T3-02: Unconditional-only full-text search index (excludes <!-- if --> branches)
CREATE VIRTUAL TABLE IF NOT EXISTS documents_fts USING fts5(
    uri UNINDEXED,
    domain UNINDEXED,
    title,
    body_text,
    tags
);

-- T1-08: Groups & Roles
CREATE TABLE IF NOT EXISTS groups (
    group_id           TEXT PRIMARY KEY,
    display_name       TEXT NOT NULL,
    created_at         TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS group_memberships (
    group_id           TEXT NOT NULL REFERENCES groups(group_id) ON DELETE CASCADE,
    principal_id       TEXT NOT NULL,
    PRIMARY KEY (group_id, principal_id)
);
CREATE TABLE IF NOT EXISTS principal_roles (
    principal_id       TEXT NOT NULL,
    role_id            TEXT NOT NULL,
    domain             TEXT NOT NULL DEFAULT '*',
    PRIMARY KEY (principal_id, role_id, domain)
);

-- Transactional outbox (denormalized scope retained because events outlive deleted docs)
CREATE TABLE IF NOT EXISTS events (
    seq                INTEGER PRIMARY KEY AUTOINCREMENT,
    event_id           TEXT NOT NULL UNIQUE,
    event_type         TEXT NOT NULL CHECK (event_type IN ('upsert', 'delete', 'promote', 'expire', 'alias', 'policy_refresh')),
    domain             TEXT NOT NULL,               -- '*' allowed for instance-wide policy_refresh
    project            TEXT,
    visibility         TEXT NOT NULL CHECK (visibility IN ('private', 'scoped', 'shared')),
    owner_id           TEXT NOT NULL,
    uri                TEXT,
    version_id         TEXT,
    path               TEXT,
    emitted_at         TEXT NOT NULL,
    CHECK (
        (event_type IN ('upsert', 'delete', 'promote', 'expire') AND uri IS NOT NULL AND version_id IS NOT NULL AND path IS NOT NULL)
        OR (event_type = 'alias' AND uri IS NOT NULL)
        OR (event_type = 'policy_refresh')
    )
);
CREATE INDEX IF NOT EXISTS idx_events_domain_seq ON events(domain, seq);

-- Local-only sync bookkeeping (never migrated to PostgreSQL)
CREATE TABLE IF NOT EXISTS sync_state (
    key                TEXT PRIMARY KEY,
    value              TEXT NOT NULL
);
```

## **5.3 Milestone-Gated Extension Tables (SQLite & PostgreSQL Equivalents)**

* **M3 — Outbound Export Idempotency (T3-04):**  
  * `external_bindings(binding_id PK, uri FK ON DELETE CASCADE, system, external_id, direction CHECK('pull'|'push'|'bidirectional'), last_exported_version_id, last_etag, upstream_state CHECK('active'|'stale'|'deleted_upstream'|'conflict'), last_synced_at, UNIQUE(uri, system, external_id))`  
  * `external_exports(idempotency_key PK [= sha256(uri, version_id, system, target_action)], uri, system, external_id, response_json, created_at)`  
* **M3 — Data-Read Audit Log (T2-06):**  
  * `data_audit_log(id BIGSERIAL/INTEGER PK, actor_id, act_as_id, action ['slice_mount'|'sensitive_read'|'doc_export'|'connector_export'|'hard_purge'|'trust_attestation'], target_uri, domain, details JSONB/TEXT, created_at)` (append-only).  
* **M3/M4 — Agent Runtime & Loop Governance (T3-05):**  
  * `cron_leases(job_id, window_key, lease_owner, leased_until, status, PRIMARY KEY (job_id, window_key))`  
  * `runs(run_id PK, role_id, principal_id, act_as_id, model, prompt_sha256, uris_read_json, proposals_created_json, tokens_in, tokens_out, cost_usd, status, started_at, finished_at)`  
* **M4 — Feedback Memory (T3-06):**  
  * `proposal_feedback(feedback_id PK, proposal_uri, fingerprint_sha256, decision CHECK('accepted'|'rejected'|'deferred'), decided_by, reason, cooldown_until, decided_at)`

## **5.4 PostgreSQL Dialect Upgrades & Row-Level Security (M2)**

SQLx migrations under `migrations/postgres/0001..0005` mirror SQLite columns using native types (`TIMESTAMPTZ`, `BOOLEAN`, `JSONB`, `BIGSERIAL`, `UUID`, `TEXT[]`), plus:

* `documents.search_tsv TSVECTOR` with GIN index (indexing frontmatter \+ unconditional body text only).  
* `slices` and `validation_rules` tables.  
* IAM tables (`principals` with `token_epoch`, `identity_providers`, `external_identities` PK `(provider_id, external_sub)`, `capabilities`, `capability_bundles`, `capability_grants` with `resource_filter JSONB`, `managed_by CHECK('declarative'|'imperative')`, `source_key`, `expires_at`, and `iam_audit_log`).  
* **Database Role Separation (INV-05):**

```
REVOKE ALL ON principals, external_identities, identity_providers, groups, group_memberships,
    principal_roles, capabilities, capability_bundles, capability_grants, iam_audit_log FROM scr_runtime;
GRANT SELECT ON principals, external_identities, identity_providers, groups, group_memberships,
    principal_roles, capabilities, capability_bundles, capability_grants TO scr_runtime;

GRANT SELECT, INSERT, UPDATE, DELETE ON principals, external_identities, identity_providers, groups,
    group_memberships, principal_roles, capabilities, capability_bundles, capability_grants TO scr_admin;
GRANT INSERT, SELECT ON iam_audit_log TO scr_admin;
```

* **Per-Transaction RLS Session Variables (`SET LOCAL` — PgBouncer transaction-pool safe, T4-08):**  
  Every `scr_runtime` request transaction executes:  
  * `SET LOCAL app.principal_id = ...;`  
  * `SET LOCAL app.roles = ...;`  
  * `SET LOCAL app.groups = ...;`  
  * `SET LOCAL app.capabilities = ...;`  
  * `SET LOCAL app.domains = ...;`  
  * `SET LOCAL app.projects = ...;`  
  * `SET LOCAL app.model_policy_floor = ...;`  
  * `SET LOCAL app.is_dreaming = ...;`  
  * `SET LOCAL app.owner_agents_allowed_for = ...;`  
* **Effective Access Conjunction (Freeze):**  
  `capability_check AND visibility_check (incl. owner_agents_allowed & document_grants) AND model_policy_check AND (NOT dreaming OR NOT no_dream)`  
* **`rdf_quads` RLS:** Join `rdf_quads.source_uri = documents.uri` so Postgres applies the exact `documents` RLS policy with zero policy drift (indexed via `idx_quads_source`).  
* **Optional Envelope DEK Crypto-Shredding (FR-32):** Per-doc/scope DEK encryption in v1+ Postgres/S3 enables cryptographic erasure; v0 emits explicit operator warning regarding Drive/Dropbox cloud version history.

## **5.5 `_graph/trama.jsonl` & Graph Export Formats (FR-27, FR-28)**

Each line of slice-scoped `_graph/trama.jsonl`:

```json
{"g":"scr://acme","s":"scr://acme/task/01J...","p":"bb:depends_on","o":"scr://acme/spec/01J...","kind":"uri","src":"scr://acme/task/01J..."}
{"g":"scr://acme","s":"scr://acme/task/01J...","p":"bb:status","o":"ready","kind":"literal","dt":"xsd:string","src":"scr://acme/task/01J..."}
```

Owner-scoped private graph exports map `g` to `scr://<domain>/private/<owner_id>`. `ord graph export --format jsonl|nquads|trig|jsonld|turtle|dot|mermaid` strips `src` for pure RDF formats (`nquads`, `trig`, `jsonld`, `turtle`).

## **5.6 v0 Journal Record Format & Causal Replay (FR-21, T4-09)**
Append-only `.ordinatio/journal/<machine-id>.jsonl`:
```json
{"seq":1,"event_id":"01J...","ts":"2026-12-24T15:30:00Z","machine":"pc-home-01","op":"upsert","uri":"scr://personal/task/01J...","domain":"personal","project":"setup","path":"project/setup/tasks/setup-v0.md","display_path":"project/setup/tasks/setup-v0.md","doc_type":"task","tier":"working","visibility":"shared","owner_id":"user:jf","owner_agents_allowed":false,"model_policy":"local_only","no_dream":false,"source_trust":"human_authored","version_id":"01J...","parent_version_id":null,"sha256":"9f86d0...","has_conditionals":false,"origin_pack":null,"origin_sha256":null,"expires_at":null,"deleted_at":null,"author_id":"user:jf","act_as_id":null,"act_chain":[],"delegation_depth":0,"derived_from":[]}
{"seq":2,"event_id":"01J...","ts":"2026-12-24T15:40:00Z","machine":"pc-home-01","op":"alias","alias_uri":"scr://personal/proposal/01J...","canonical_uri":"scr://personal/skill/01J...","reason":"promotion","created_by":"user:jf"}
{"seq":3,"event_id":"01J...","ts":"2026-12-24T16:00:00Z","machine":"pc-home-01","op":"tombstone","uri":"scr://personal/session/01J...","domain":"personal","doc_type":"session","title":"Run 04","last_version_id":"01J...","last_blob_sha256":"ab12...","reason":"ttl_expired","expired_at":"2026-12-24T16:00:00Z"}
```

* Replay causally by `parent_version_id`, using `(ts, version_id)` only as a tie-breaker across unrelated roots.  
* Detect concurrent forks (same `parent_version_id` or Drive/Dropbox `* (conflicted copy *)` filenames) and route to `.conflict.<author>.md` rather than silent last-write-wins.  
* `ord sync` watches `files/<domain>/**` respecting `.ordignore`, routing `.md` through auto-heal/secret-scan/quads and `assets.passthrough_globs` (+ `*.meta.yaml`) through MIME/size passthrough.  
* Periodic checksummed snapshots in `.ordinatio/snapshots/` accelerate cold `ord reindex`; corrupt snapshots fall back to full journal replay with a warning (T4-09).

# **6\. Rust Trait Seams, Protocol API & Error Contract**

## **6.1 Core Storage Traits (`crates/ordinatio-store/src/traits.rs`)**

```
#[async_trait::async_trait]
pub trait BlobStore: Send + Sync {
    async fn put(&self, bytes: &[u8]) -> Result<String, StoreError>;
    async fn get(&self, sha256: &str) -> Result<Option<Vec<u8>>, StoreError>;
    async fn get_batch(&self, sha256s: &[String]) -> Result<Vec<(String, Vec<u8>)>, StoreError>;
    /// Caller/domain-scoped existence check (prevents cross-scope dedup probing, FR-32).
    async fn exists_scoped(&self, ctx: &CallerContext, sha256: &str) -> Result<bool, StoreError>;
}

pub struct AtomicCommit<'a> {
    pub doc: &'a Document,
    pub version: &'a DocumentVersion,
    pub quads: &'a [RdfQuad],
    pub link_targets: &'a [LinkTarget],          // T3-03
    pub fts_unconditional_text: Option<&'a str>, // T3-02 (None for binary/passthrough assets)
    pub alias: Option<&'a UriAlias>,             // T1-02 (same tx, 1-hop flattened)
    pub expected_version_id: Option<&'a str>,
    pub event: &'a DomainEvent,
}

#[async_trait::async_trait]
pub trait MetadataStore: Send + Sync {
    async fn get_by_uri(&self, ctx: &CallerContext, uri: &Uri) -> Result<UriLookup, StoreError>; // Live | Aliased | Tombstoned | NotFound
    async fn get_by_path(&self, ctx: &CallerContext, domain: &str, path: &str) -> Result<Option<Document>, StoreError>;
    async fn query_slice(&self, ctx: &CallerContext, filter: &SliceFilter) -> Result<Vec<Document>, StoreError>;
    async fn query_quads(&self, ctx: &CallerContext, filter: &QuadFilter) -> Result<Vec<RdfQuad>, StoreError>;
    async fn search(&self, ctx: &CallerContext, req: &SearchRequest) -> Result<Vec<SearchHit>, StoreError>; // T3-02
    async fn commit_atomic(&self, commit: AtomicCommit<'_>) -> Result<i64, StoreError>;
    async fn soft_delete(&self, ctx: &CallerContext, uri: &Uri, expected_version_id: &str, event: &DomainEvent) -> Result<i64, StoreError>;
    async fn expire_cas(&self, uri: &Uri, expected_version_id: &str, now: &str, tombstone: Option<&DocumentTombstone>, event: &DomainEvent) -> Result<bool, StoreError>; // T4-05
    async fn list_events_since(&self, ctx: &CallerContext, domain_scope: &[String], since_seq: i64) -> Result<Vec<DomainEvent>, StoreError>;
}
```

*(All earlier `RdfTriple` / `query_triples` / `triples` references are retired.)*

## **6.2 Control Plane Trait & HTTP/SSE Endpoints (FR-11, T3-02)**

Seven protocol-agnostic RPCs on ControlPlane (ordinatio-protocol):

1. `POST /v1/slices/{slice_id}/manifest` → `get_slice_manifest`: Returns `seq`, virtual tree entries (`uri`, `path`, `display_path`, `mode: 0444|0644`, `version_id`, `blob_sha256`, `size`, `materialization: inline|stub`), plus synthesized `_index.md`, `_templates/`, `_tombstones.jsonl`, and `_graph/trama.jsonl`. Honors slice `budget` (`max_files`, `max_bytes`, `recency_top_k`, `overflow: truncate_oldest|error`) and `index_mode: full|summary|capped`.  
2. `POST /v1/blobs/batch` → `get_blobs`: Fetches missing SHA-256 blobs (or pre-signed S3 URLs); scope-checked via `exists_scoped`; conditionally rendered files carry distinct rendered hashes.  
3. `POST /v1/documents/commit` → `commit`: Runs secret/PII scan → `auto_heal` → ABAC & `doc:read_raw` guard → optimistic lock (`409 Conflict`) → progressive validation (`422`) → atomic DB \+ blob \+ `rdf_quads` \+ `link_targets` \+ FTS \+ `events`.  
4. `POST /v1/documents/delete` → `delete`: Soft-deletes (`deleted_at`) with ACL and `base_version_id` check; emits `delete` event.  
5. `POST /v1/documents/promote` → `promote`: Supports in-place (`working → canonical`, preserves `<ulid>` \+ `uri_aliases` on domain/type change) and derived (`session/proposal → canonical`, mints new `<ulid>`, writes `prov:wasDerivedFrom` quad, conservative `source_trust` propagation). Promoting `untrusted_external` or `agent_derived` to `rules/` or `skills/` requires `--attest-trust` logged to `data_audit_log`.  
6. `GET /v1/slices/{slice_id}/events?since={seq}` → `events_since`: SSE stream emitting `upsert`, `delete`, `promote`, `expire`, `alias`, and `policy_refresh` (triggers immediate client re-slicing on grant/group/visibility change). Killed immediately on `token_epoch` revocation.  
7. `POST /v1/search` → `search` (T3-02): Respects RLS, `model_policy`, visibility walls, and excludes conditional branches. Returns URI, path, snippet, tier, `source_trust`, and active-slice indicator.

**Additional AuthN/AuthZ HTTP Endpoints (v1+):**

* `GET /.well-known/jwks.json` — Public JWKS keys with `kid` rotation.  
* `POST /v1/authz/tool` — Optional live `ext_authz` callback for high-risk MCP tools or instant revocation checks.

## **6.3 Standardized `ErrorPayload` & Sidecar Format (T4-10, NFR-09)**

Every `403`, `409`, `422`, CLI error, `_errors/<file>.err.md`, and `<file>.conflict.<author>.md` shares `{ code, what, why, fix_command, docs_uri?, details? }`. Never leak existence of unauthorized `private`/`scoped` docs (return generic `PathConflictOrDenied`).

```
<!-- ordinatio:sidecar kind=conflict base_version=01J... remote_version=01J... -->
## What happened
Could not push `project/alpha/tasks/fix-auth.md` because a newer version (`01J9X...` by `user:alice`) already exists.

## Why
Your local copy was based on version `01J9W...`, so uploading directly would overwrite Alice's changes. Neither file has been lost.

## How to fix
1. Compare local vs. remote: `ord diff project/alpha/tasks/fix-auth.md`
2. Keep yours:   `ord resolve project/alpha/tasks/fix-auth.md --ours`
3. Keep remote:  `ord resolve project/alpha/tasks/fix-auth.md --theirs`
4. Keep merged:  Edit `project/alpha/tasks/fix-auth.md`, then run `ord resolve project/alpha/tasks/fix-auth.md --merged`
```

*(Never chain `.conflict.conflict.md`; replace per-author sidecar or append `-2`.)*

# **7\. Identity, 21 Capabilities, Multi-IdP AuthN & Outbound MCP AuthZ**

## **7.1 Multi-IdP Provider Registry (FR-06, INV-06)**

| Provider | Protocol | Immutable external\_sub | Key Rule |
| :---- | :---- | :---- | :---- |
| Google | Standard OIDC | `sub` (numeric string) | Never key on email; optional `hd` domain allowlist. |
| Keycloak | Standard OIDC | `sub` (UUID) | `.well-known/openid-configuration` discovery; Back-Channel Logout support. |
| Microsoft Entra ID | Standard OIDC | `tid:oid` | Key on `tid:oid` (not pairwise `sub`) to prevent cross-tenant leakage. |
| GitHub (human) | OAuth 2.0 | Numeric `id` from `GET /user` | Never use mutable username (`login`). |
| CI / Cloud Sandboxes | `workload_jwt` | Issuer-verified workload subject | GitHub Actions OIDC, Entra Managed Identity, Keycloak client creds. |

Login flow uses OAuth 2.1 Authorization Code \+ PKCE (or Device Code Flow for headless SSH). Unmapped identities fail closed. Account linking is admin-controlled (ord admin link-identity) — never auto-linked by email.

## **7.2 Complete 21 Atomic Capabilities (FR-07, T2-05)**

* **Documents (`doc:*`, 11):** `doc:read`, `doc:read_raw`, `doc:write_session`, `doc:write_working`, `doc:propose_canonical`, `doc:promote_canonical`, `doc:delete_soft`, `doc:delete_hard`, `doc:restore`, `doc:change_visibility`, `doc:export`.  
* **Graph (`graph:*`, 2):** `graph:read`, `graph:write_derived`.  
* **Dreaming (`dream:*`, 2):** `dream:read_coextent` (shared domains only; excludes `private`, unauthorized `scoped`, `no_dream = true`, disallowed `model_policy`), `dream:write_proposal`.  
* **Connectors (`connector:*`, 2):** `connector:read`, `connector:export` (narrowed via `resource_filter JSONB`).  
* **Admin (`admin:*`, 4):** `admin:slices`, `admin:iam`, `admin:providers`, `admin:audit`.

## **7.3 Default Archetype Bundles**

| Archetype | Default Capabilities | Hard Denied Ceiling |
| :---- | :---- | :---- |
| Human Contributor | `doc:read`, `doc:write_session`, `doc:write_working`, `doc:propose_canonical`, `doc:delete_soft`, `doc:restore`, `graph:read`, `connector:read` | `doc:promote_canonical`, `doc:delete_hard`, `admin:*` |
| Domain Maintainer (Human) | Contributor \+ `doc:read_raw`, `doc:promote_canonical`, `doc:change_visibility`, `doc:export`, `connector:export`, `admin:slices` | `admin:iam`, `admin:providers`, `doc:delete_hard` |
| Task Agent (Standard) | `doc:read`, `doc:write_session`, `graph:read` (optional project-scoped `doc:write_working` \+ short TTL) | `doc:read_raw`, `doc:promote_canonical`, `doc:delete_*`, `doc:export`, `connector:export`, `admin:*` |
| Research / Intake Agent | `doc:read`, `doc:write_session`, `graph:read`, `connector:read` | `doc:write_working`, `doc:promote_canonical`, `doc:export`, `connector:export`, `admin:*` |
| Dreaming Worker | `dream:read_coextent`, `dream:write_proposal`, `graph:read` | Any `doc:write_*` on working/canonical, `private`, `no_dream`, `connector:*`, `admin:*` |
| System Admin (Human) | `admin:iam`, `admin:providers`, `admin:slices`, `admin:audit`, `doc:delete_hard` | Elevate only for `ord admin` calls |

## **7.4 Nested Delegation Intersection & Session JWT (FR-08, FR-09, T2-06)**

Supports RFC 8693 nested `act.act` up to `max_delegation_depth` (default 2). Effective grant monotonically intersects capabilities, domains, projects, model\_policy floor, and TTL across every principal in the chain.

```
{
  "iss": "https://ordinatio.example.com",
  "sub": "agent:researcher-01",
  "act": { "sub": "user:jf" },
  "aud": ["ordinatio-store", "ordinatio-mcp-gateway"],
  "roles": ["researcher"],
  "groups": ["eng"],
  "domain": "acme",
  "project": "alpha",
  "token_epoch": 7,
  "model_policy_floor": "approved_cloud",
  "capabilities": ["doc:read", "doc:write_session", "graph:read", "connector:read"],
  "tools": ["github:get_*", "github:list_*", "linear:search_issues"],
  "exp": 1798081200
}
```

External MCP gateways validate JWTs via `/.well-known/jwks.json`, filter `tools/list` per caller, inject upstream OAuth/API credentials (agents never hold raw GitHub/Slack/Jira tokens), and optionally call POST /v1/authz/tool for live `token_epoch`/grant checks. Recommended default: **Solo.io `agentgateway`** (CEL policy on jwt.tools); add Pomerium when per-user upstream SaaS OAuth bridging is needed.

## **7.5 Transactional IAM Reconciliation (`ord admin apply iam.yaml`)**

1. Static validation (offline/server): rejects unknown `cap_id`s, `vault:*` prefix, duplicate `(provider_id, external_sub)`, INV-06 email-shaped `sub`s, INV-08 agent `admin:*`/`doc:promote_canonical`, and zero-active-admin lockout.  
2. Diff computation (`ord admin diff`): exit codes `0` (in sync), `2` (drift pending), `1` (error).  
3. Single-transaction apply under `scr_admin` with `pg_advisory_xact_lock(hashtext('ordinatio:iam_sync'))` upserting in dependency order and pruning only `managed_by = 'declarative'` rows (leaving TTL-bounded `managed_by = 'imperative'` grants intact).  
4. Mandatory `iam_audit_log` entry in the same transaction (audit failure rolls back entire apply).  
5. Post-commit `principals.token_epoch` bump \+ active SSE disconnect \+ `policy_refresh` event emission.

# **8\. Lifecycle, Cloud-Native Slices, Packs & Operational Loops**

## **8.1 TTL Reaper, Provenance Tombstones & GC (FR-05, FR-32, T4-05)**

* **CAS Expiry:** Reaper executes `expire_cas` (`WHERE uri = $1 AND current_version_id = $2 AND expires_at <= now() AND pinned = false AND legal_hold = false`). Concurrent edit or `ord promote` wins cleanly.  
* **Tombstones:** Created when an expired/purged doc is cited by durable `prov:wasDerivedFrom` edges or canonical docs. `hard_purged` clears `last_blob_sha256`, `last_version_id`, `title`, `summary_hint`, and `author_id` to `NULL` so GC does not retain erased blobs.  
* **Mark-and-Sweep Blob GC:** Respects `legal_hold = true`, live `document_versions`, and non-purged `document_tombstones`.

## **8.2 Cloud-Native Scriptorium Slices & Mobile Drop (FR-24, FR-25)**

1. **Ephemeral Runner (`ord mount` \+ `workload_jwt`):** Boots sandbox container with workload JWT, mounts `model_policy`\-filtered slice into `/workspace`, runs `rg`/`sed`/`jq`, pushes validated results to `session/` or `inbox/proposals/`, terminates with zero standing DB/SaaS secrets.  
2. **Projected Boundary Bridge:** Stateless bridge materializes a pre-scoped slice to an isolated Git branch, S3 prefix, or scoped Drive/Dropbox folder and maps edits back through `ControlPlane::commit` (retaining secret scanning, auto-heal, `409`, `422`).  
3. **Snapshot / Narrow Commit Bundle:** Signed, slice-filtered read bundle \+ `POST /v1/documents/commit` into `session/` or `inbox/proposals/`.  
4. **Mobile Agent Apps (FR-24):** v0 exposes only `files/<domain>/inbox/mobile/`; v1+ exposes short-lived delegated endpoints scoped to slice read \+ `inbox/proposals/` or `session/` writes.

## **8.3 Pack Layering, Supply-Chain Pinning & Safe Updates (FR-18, FR-34, T2-07)**

* **Precedence (last wins):** `scriptorium-base` → specialty packs → instance repo (`scriptorium-acme`) → live DB edits.  
* **`scriptorium.lock`:** Pins immutable Git commit SHAs and SHA-256 tree digests (+ optional Sigstore/Ed25519/GPG verification per trust tier: `verified`, `org_internal`, `community`).  
* **Update Semantics:** Tracks `origin_pack` and `origin_sha256`. Unmodified seeded docs (`current_sha256 == origin_sha256`) fast-forward in place. Locally customized docs never get overwritten — upstream diff drops into `inbox/proposals/pack-updates/` tagged `source_trust: untrusted_external` (unless signed/verified).  
* **Pack Removal:** Unmodified seeded docs generate archive/deprecate proposals in `inbox/proposals/pack-updates/`; locally customized docs detach `origin_pack`/`origin_sha256` and stay intact.  
* **External Validator Hooks:** Never run automatically from untrusted packs; require explicit allowlist/digest in `scriptorium.toml` or sandboxed execution.

## **8.4 Canonical Rot, Doc Migrations & Cross-Instance Handoff (T3-06–T3-08)**

* **Canonical Rot (T3-06):** `status: active|deprecated|superseded`, `superseded_by`, `review_by`, `last_verified_at`. `proposal_feedback` stores content/source-URI fingerprints with cooldown TTLs so Dreamer and Skill Forger avoid re-proposing rejected ideas.  
* **Doc Schema Migrations (T3-07):** Declarative `migrations/<type>.v1_to_v2.yaml` allowlisting `rename_frontmatter_key`, `add_frontmatter_default`, `rename_heading`, `map_predicate`, `set_enum_value`. `ord migrate-docs --apply-as-proposals` writes reviewable candidates to `inbox/proposals/schema-migrations/`.  
* **Cross-Instance Transfer (T3-08):** `ord transfer export` writes deterministic `bundle.scr.tar.zst` (enforces `doc:export`, logs `data_audit_log`, runs secret scan, strips private/ACL metadata, optional Ed25519 signature). `ord transfer import` verifies checksums/signature, re-scans secrets, mints target URIs with `external_ref` provenance, and quarantines items in `inbox/transfers/<bundle-id>/` (`working`, `untrusted_external`, `no_dream=true`, `local_only`) until attested.

## **8.5 Deployment Topologies**

1. **Single Instance, Multi-Domain (Default):** 1 Postgres \+ 1 S3 \+ 1 `scriptorium-*` repo with multiple `domains/` (co-extent sharing \+ cross-domain dreaming governed by RLS).  
2. **Multi-Instance via CLI Contexts:** Separate Postgres \+ S3 per trust boundary (`ord --ctx=acme mount ...`). Zero DB coupling.  
3. **Shared Pack Ecosystem:** Git repos for `scriptorium-base` and specialty packs; upstream sharing via `ord pack export` (strips instance metadata, runs secret scan, blocks private/scoped links).

## **8.6 Governance Roles & Bootstrap Packs**

* **Level 1 (`scriptorium-ordinatio` — Building Ordinatio):** agents choose how they work. Two identities keep making and reviewing apart: `agent:worker` (any work: specs, stories, code, tests) and `agent:reviewer` (excluded from `session/`, reviews what it did not make; also reviews security where access, auth, secrets, conditional text or delegation change). A stored record that links what asked for a change, the commit and the checks is suggested, and so is a review by someone else. The security review is required. Only human Domain Maintainers merge, promote ADRs or relax invariants.  
* **Level 2 (`scriptorium-base` — Default Operational Crew):** `agent:dreamer` (nightly/weekly co-extent synthesis → `dreams/`), `agent:curator` (hygiene reports, broken links, `uri_aliases`, tombstones, orphan nodes, `PathTypeMismatch`, rot/staleness), `agent:promoter` (pre-reaper 48h scan → `inbox/proposals/`), `agent:skill-smith` (recurring workflows → `skills/` proposals), `agent:archivist` (durable facts → atomic `memory` proposals with `prov:wasDerivedFrom`).  
* **Built-In Starter Skills (`seed/skills/<name>/SKILL.md`, mounted `0444`):** `working-in-scriptorium`, `writing-skills`, `dreaming`. A skill ships only if agents do better with it than without it. `dreaming` is an exception: `ord dream` needs a guide, and agents did no better with it than without it.

# **9\. Complete `ord` CLI Surface & Exit Codes**

All commands support deterministic `--json` output, `--ctx=<instance>`, and delegate through typed DTOs in `ordinatio-protocol` / `ordinatio-engine` / `ordinatio-config` (NFR-06, ready for deferred `ord mcp`).

**Standard Exit Codes:** `0` \= success / in sync · `1` \= error / validation / auth failure · `2` \= drift / changes pending (`diff`) · HTTP/logical `403`/`409`/`422` conditions return exit code `1` with typed JSON `ErrorPayload`.

| Command | Mode | Description |
| :---- | :---- | :---- |
| `ord init <sync-dir> --config <repo>` | v0 | Scaffolds `files/`, `.ordignore`, `.ordinatio/objects/`, `.ordinatio/journal/`, and local `index.sqlite`. |
| `ord sync [--watch]` | v0 | Reconciles remote journals \+ out-of-band `files/<domain>/**` edits (`.md` \+ passthrough assets) into `index.sqlite`. |
| `ord reindex` | v0 | Rebuilds `index.sqlite` from `.ordinatio/snapshots/` (or full journal replay) \+ `objects/` \+ `files/`. |
| `ord mount [--local] [--driver=auto|sync|9p] [--watch|--ephemeral] <slice> <dir>` | v0/v1+ | Hydrates slice (`0444`/`0644`), external `state.json`, `_index.md`, `_graph/trama.jsonl`, `_templates/`, `_tombstones.jsonl`. |
| `ord push <dir>` | v0/v1+ | Diffs `<dir>` vs `state.json`, runs secret scan \+ `auto_heal` \+ lint, emits `.conflict` / `_errors/*.err.md` or commits. |
| `ord diff <path>` / `ord resolve <path> --ours|--theirs|--merged` | v0/v1+ | Compares and resolves conflict forks, cleaning sidecar atomically after commit (T4-04). |
| `ord new <type> "<title>"` | v0/v1+ | Instantiates template, strips `_template:`, fills `{{auto}}`, respects `default_domain_path` / `default_unscoped_project`. |
| `ord lint <path> [--json]` | v0/v1+ | Deterministic local secret scan \+ conditional syntax \+ progressive template checks. |
| `ord render --role <r> [--group <g>] <path> [--json]` | v0/v1+ | Previews fail-closed conditional rendering for any role/group. |
| `ord promote <uri> --to working|canonical [--attest-trust]` / `--reject "<reason>"` | v0/v1+ | In-place or derived promotion (updates `uri_aliases` or emits `prov:wasDerivedFrom`), logs trust attestation / `proposal_feedback`. |
| `ord pin <uri>` / `ord blob fetch <uri>` | v0/v1+ | Pins doc against TTL expiry; fetches lazy binary stub target (T3-01, T4-05). |
| `ord search "<query>" [--domain] [--project] [--type] [--tier] [--limit 20]` | v0/v1+ | Unconditional-only full-text search (SQLite FTS5 / Postgres `tsvector`, T3-02). |
| `ord links normalize <path> [--to-uri] [--dry-run]` | v0/v1+ | Opt-in rewrite of unambiguous `[[Title|alias]]` to `[[scr://...|alias]]` (T3-03). |
| `ord graph export --format jsonl|nquads|trig|jsonld|turtle|dot|mermaid` | v0/v1+ | Exports authorized slice quads (FR-28). |
| `ord apply <repo> [--dry-run]` / `ord pack update` / `ord pack export <uri>` | v0/v1+ | Compiles `scriptorium.toml`/`lock`, fast-forwards unmodified docs, queues customized updates, exports sanitized skills. |
| `ord transfer export <uri|--project <p>> --strip-private --out <file>` / `import` | v1+ | Cross-instance sanitized, quarantined bundle handoff (T3-08). |
| `ord migrate --from-dir <sync-dir> --to <target>` | v0→v1 | Trait-based migration through `BlobStore::put` \+ `MetadataStore::commit_atomic`. |
| `ord migrate-docs --template <type> --to <N> [--dry-run|--apply-as-proposals]` | M4 | Proposal-based document schema codemods (T3-07). |
| `ord digest [--format md|json]` | M4 | Attention/triage digest respecting INV-07 (T4-06). |
| `ord fsck [--fix-safe]` | v0/v1+ | Audits DB ↔ blobs ↔ `rdf_quads` ↔ `uri_aliases` ↔ tombstones ↔ journal integrity (T4-07). |
| `ord login --provider=<id>` / `ord token mint --agent=<a> --slice=<s> --ttl=1h` | v1+ | PKCE/Device Code login into OS keychain; delegated human ∩ agent JWT issuance. |
| `ord dream [<role>] [--with <folder>]` | v0 | Lets an agent read across everything once and propose what to use, improve or structure. |
| `ord log <path>` / `ord show <path> [--version <id>]` / `ord restore <path> [--version <id>]` | v0/v1+ | Lists the versions of a document, prints one, and brings back a deleted document or an older text. |
| `ord share <path> [--with <name>] [--write|--link|--recursive]` / `ord unshare <path>` / `ord shares` | v0/v1+ | Shares the caller's own documents, ends that, and lists what is shared. `--link` needs a team server. |
| `ord remote [set <remote:folder>|off]` | v0 | Syncs through a storage service with rclone. |
| `ord hold <path> [--off]` | v0/v1+ | Legal hold: the document never expires and cannot be erased. |
| `ord snapshot` | v0 | Stores a checked copy of the index. |
| `ord validate [--slice <s>]` | v0/v1+ | Checks the graph with the allowed validators. |
| `ord bundle <slice> --out <file>` / `ord bundle open <file> <dir>` | v0/v1+ | A slice as one file, for places without a connection. |
| `ord run exec|claim|finish|list` | v1+ | Does or claims a scheduled agent's work, if it is due. |
| `ord purge <path> --confirm` | v1+ | Erases a document and its history for good. |
| `ord whoami` / `ord logout` | v1+ | Shows who is signed in, and signs out. |
| `ord admin bootstrap|validate|diff|apply|export|grant|revoke|suspend|link-identity|audit` | v1+ | `scr_admin` IAM operations with mandatory `iam_audit_log` entries. |

---

# **10\. Requirements Traceability (FR-01–FR-35, NFR-01–NFR-09)**

* **Storage, Graph & Lifecycle (FR-01–FR-05):** Readable URI \+ `uri_aliases` \+ split uniqueness (FR-01), SHA-256 DAG versioning (FR-02), conditional text safety (FR-03), automatic `rdf_quads` extraction (FR-04), TTL reaper \+ lean tombstones (FR-05).  
* **Identity, Auth & Outbound MCP (FR-06–FR-10):** Multi-IdP registry \+ groups/roles (FR-06), 21 capabilities (FR-07), nested delegation intersection (FR-08), JWKS session JWT \+ `ext_authz` (FR-09), `iam_audit_log` (FR-10).  
* **Control Plane & Gateway (FR-11–FR-14):** 6 core \+ search endpoints (FR-11), synthetic views (FR-12), sync driver \+ external cache \+ `notify` (FR-13), optimistic locking \+ `.conflict` sidecars (FR-14).  
* **Templates, Lint, Promotion & Packs (FR-15–FR-19):** Pure `auto_heal` (FR-15), progressive linter (FR-16), in-place/derived promotion (FR-17), pack layering/updates (FR-18), CLI contexts/`--json`/`pack export` (FR-19).  
* **v0 Drive/Dropbox & Mobile/Cloud (FR-20–FR-25):** Sync-safe layout (FR-20), lossless causal journal replay (FR-21), phone-edit/conflict sync (FR-22), trait-based migration (FR-23), mobile drop boundaries (FR-24), cloud-native slice bindings (FR-25).  
* **Adaptable Graph (FR-26–FR-28):** Configurable prefixes/relations (FR-26), parity-safe dual-object `rdf_quads` (FR-27), graph export \+ allowlisted external validators (FR-28).  
* **Security, Privacy, Auditing & Supply Chain (FR-29–FR-35):** Extended visibility \+ `model_policy` \+ `no_dream` (FR-29), `source_trust` tainting \+ `--attest-trust` (FR-30), upstream pre-commit secret/PII scanner (FR-31), GC/`legal_hold`/crypto-shredding/`exists_scoped` (FR-32), `data_audit_log`/`token_epoch`/SSE kill/`policy_refresh` (FR-33), SHA-pinned packs/hook sandboxing/pack removal (FR-34), `upstream_acl` on `refs/` (FR-35).  
* **Non-Functional Requirements:** `< 250 ms` warm 1,000-file slice hydration (NFR-01), no silent lost updates (NFR-02), cross-platform static CLI (NFR-03), expand-and-contract SQLx migrations (NFR-04), deterministic shared lint/scan/heal (NFR-05), thin CLI DTO parity for `ord mcp` (NFR-06), strict SQLite/Postgres CHECK/NFC/UTC/SHA typing parity (NFR-07), offline/mobile sync resilience (NFR-08), actionable 3-part error UX (NFR-09).

---

# **11\. Verification Strategy, Test Matrix & Build Sequence**

## **11.1 Shared Contract Test Suites**

* **`store_contract` (over `BlobStore` \+ `MetadataStore`):** Optimistic-lock `409`, soft-delete \+ recreate at same path, split `shared`/`private`/`scoped` uniqueness, `uri_aliases` 1-hop flattening \+ cycle rejection \+ `Alias → Tombstone`, `document_tombstones` isolation \+ `hard_purged` NULL wipe, `parent_version_id` DAG lineage, atomic `rdf_quads` replacement (cross-domain, identical `(s,p,o)` across two sources, third-party assertions, \>4 KB literals, `''` datatype deduplication, metadata-only move/promote sync, private isolation), transactional `events` (incl. `policy_refresh` / `alias` nullability), `origin_pack` conflict preservation, `model_policy`/`no_dream` filtering, `exists_scoped` leak guard, secret-scan block before blob write, and conditional-doc write/quad/FTS-leak rejection. Runs on `SqliteStore + LocalFileSystem` (v0) and `PostgresStore + AmazonS3` (v1+).  
* **`control_plane_contract` (over `ControlPlane`):** Runs identically on `LocalControlPlane` (v0) and `HttpControlPlaneClient` (v1+).

## **11.2 Track 4 Executable Test Matrix (T4-01 – T4-10)**

| ID | Area | Key Edge Cases & Harness | Pass Criterion |
| :---- | :---- | :---- | :---- |
| T4-01 | Cross-platform paths | `CON`/`PRN`/`AUX`/`NUL`/`COM1.md`/`LPT9`, forbidden chars, trailing `.`/space, \>200B seg, \>200c path, `..`, escaping symlink, NFC vs NFD, case collision (`proptest` \+ Linux/macOS/Windows CI) | Deterministic reject w/ safe suggestion; `display_path` preserved; zero panics |
| T4-02 | Editor atomic saves | Vim, VS Code, Obsidian Mobile save sequences, rapid double-save in 300 ms debounce, cross-folder rename preserving `uri` | Single version bump on existing `uri`; intact DAG & quads |
| T4-03 | `.ordignore` & sidecars | `.obsidian/workspace.json`, `.trash/`, `.vscode/`, `.DS_Store`, `Thumbs.db`, `*.swp`, `*~`, `.#note.md`, `*.tmp`, `_index.md`, `_graph/trama.jsonl`, `_errors/*.err.md`, `*.conflict.*.md`, Drive/Dropbox conflicted copies | Never auto-healed, committed, uploaded, or indexed; conflicted copies routed to reconciliation |
| T4-04 | Conflict chaining | 2- and 3-writer forks, offline mobile+PC, re-sync with existing `.conflict`, `ord resolve --ours|--theirs|--merged` | Never creates `.conflict.conflict.md`; atomic sidecar cleanup |
| T4-05 | Reaper races & pins | Edit/promote vs. reaper Tokio fault injection, `pinned`, `legal_hold`, cited expired docs | CAS wins cleanly; cited expired docs leave lean tombstone |
| T4-06 | Attention digest | Pending proposals, `untrusted_external`, expiring sessions (\<48h), conflicts, overdue `review_by`, `pack-updates/` | Scannable w/ exact command; zero private title leakage (INV-07) |
| T4-07 | Backup & `ord fsck` | Missing S3 blob, dangling quad/alias, corrupt JSONL, truncated SHA, missing tombstone metadata | Exact discrepancy report \+ remediation; never deletes without `--confirm-purge`; PITR+S3 manifest runbook |
| T4-08 | PgBouncer, SSE & OTel | Transaction-pool reuse User A→User B (`SET LOCAL` reset), `EXPLAIN` on 100k rows, 429/max-body caps, slow SSE disconnect/resync, 1k-file warm hydration | Zero cross-user leakage; `< 250 ms` warm hydration (NFR-01); OTel metrics emitted |
| T4-09 | Journal compaction | 50k entries across 3 machines w/ clock skew; snapshot \+ delta vs. full replay | Bit-identical DB state; corrupt snapshot falls back cleanly with warning |
| T4-10 | Error UX contract | All `403`/`409`/`422`/CLI/`.conflict`/`.err.md` outputs | Always provides `what`, `why`, `fix_command`; generic `PathConflictOrDenied` on unauthorized probes |

## **11.3 Canonical Phased Build Order & Exit Gates**

6. **Batch 1 — Baseline Freeze (Complete, Dec 24, 2026):** All Track 1 contradictions and 5 Audit Polish Notes locked.  
7. **Batch 2 — M1 Pure Crates (`ordinatio-core`, `ordinatio-parser`, `ordinatio-policy`, `ordinatio-protocol`):** Build pure domain types, `PathValidator` \+ T4-01 `proptest`, `auto_heal`, conditional parser fuzzer \+ quad/FTS-leak tests (T1-07), 21-cap ABAC \+ `model_policy`/`no_dream`/`source_trust`, pre-commit secret/PII scanner (T2-03), progressive linter \+ `template_version` grace, and `ErrorPayload` (T4-10).  
   1. *Exit gate:* `cargo test` green across Linux/macOS/Windows CI matrix \+ `Cargo.toml` zero-I/O audit (INV-02).  
8. **Batch 3 — M0 / v0 Local Mode (`ordinatio-store` SQLite \+ `LocalFileSystem` \+ `sync-journal`, `ordinatio-config`, `ordinatio-engine`, `ordinatio-gateway-core`, `ordinatio-driver-sync`, `ord` CLI):** Implement `init`/`sync`/`reindex`/`mount`/`push`/`diff`/`resolve`/`new`/`lint`/`render`/`promote`/`pin`/`search`/`links normalize`.  
   1. *Exit gate:* `store_contract` \+ `control_plane_contract` pass on SQLite/local FS; INV-10 crash fault injection; T4-02, T4-03, T4-04, T4-05, T4-09 pass; zero hardcoded rules (INV-01).  
9. **Batch 4 — M2 / M3 Team Server, Security & Scale (`migrations/postgres/`, `PostgresStore` \+ `AmazonS3` \+ GC/DEK, `ordinatio-server`, `HttpControlPlaneClient`, `ord migrate`, `ord fsck`, `ord transfer`):** Multi-IdP, groups/roles, JWKS, `token_epoch`, `ext_authz`, RLS \+ PgBouncer (T4-08), `data_audit_log`, `policy_refresh` SSE kill, `refs/` `upstream_acl`, `external_bindings`/`external_exports` (T3-04), `cron_leases`/`runs` (T3-05), cloud slice runner & bridge (FR-25), lazy binary stubs (T3-01), backup runbook (T4-07).  
   1. *Exit gate:* `store_contract` \+ `control_plane_contract` pass on Postgres/S3; RLS matrix proves INV-05–INV-09; `ord migrate` preserves DAGs, aliases, tombstones, `origin_pack`, `prov:wasDerivedFrom`; ephemeral cloud container slice test with `workload_jwt` passes.  
10. **Batch 5 — M4 Packs, Hygiene & Dogfooding:** `ord apply`/`pack update`/`pack export` with SHA pinning, hook allowlist, and pack removal semantics (T2-07), `scriptorium-base` \+ `scriptorium-ordinatio` \+ sample Blackboard/Zettelkasten pack, canonical rot \+ `proposal_feedback` (T3-06), `ord migrate-docs` (T3-07), `ord digest` (T4-06).  
    1. *Exit gate:* Fast-forward vs. `pack-updates/` conflict tests pass; external SHACL/reasoner hook check over exported `trama.jsonl`; independent review of INV-01–INV-11.  
11. **v2+ (Deferred):** `ordinatio-driver-9p`, optional `ord mcp` adapter over `ordinatio-protocol` DTOs, remote mobile approval client connector.