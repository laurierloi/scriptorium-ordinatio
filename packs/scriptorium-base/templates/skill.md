---
_template:
  type: skill
  description: "Knowledge or a procedure that agents load when a task needs it."
  default_domain_path: "skills/{{slug}}/SKILL.md"
  checks:
    required_frontmatter: [name, description]
uri: "{{auto}}"
type: skill
domain: "{{domain}}"
name: "{{slug}}"
description: "What it does. Use when <the situations that call for it>."
---

# {{title}}

<!-- Only what a capable agent gets wrong without it, and one example of a good result. -->
