---
# Stripped by `ord new`
_template:
  type: review
  schema_version: 1
  previous_version_grace: "30d"
  description: "Structured peer or agent review of a proposal or document."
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
uri: "{{auto}}"
type: review
domain: "{{domain}}"
project: "{{project}}"
tier: working
refs: []
---

# {{title}}

## Summary

## Findings

## Verdict
