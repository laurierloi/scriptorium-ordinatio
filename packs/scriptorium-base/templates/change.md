---
_template:
  type: change
  description: "What one piece of work changed, why, and how that was checked."
  default_path: "project/{{project}}/changes/{{slug}}.md"
  default_domain_path: "project/general/changes/{{slug}}.md"
  checks:
    required_frontmatter: [refs]
    required_headings: ["## Why", "## What changed", "## Checks", "## Open"]
    min_refs: 1
uri: "{{auto}}"
type: change
domain: "{{domain}}"
project: "{{project}}"
tier: working
title: "{{title}}"
refs: []
---

# {{title}}

## Why

<!-- What asked for this. Put its address in `refs`. -->

## What changed

<!-- Commits, and the decisions someone could disagree with. -->

## Checks

<!-- Commands that were run, and their results. -->

## Open

<!-- What was not checked, and conflicts that a person has to settle. -->
