---
_template:
  type: story
  description: "A user story: one piece of work that a builder can finish and a verifier can check."
  default_domain_path: "project/ordinatio/stories/{{slug}}.md"
  checks:
    required_headings: ["## User story", "## Scope", "## Acceptance"]
uri: "{{auto}}"
type: story
domain: "{{domain}}"
title: "{{title}}"
refs: []
---

# {{title}}

## User story

As a <!-- who -->, I want <!-- what -->, so that <!-- why -->.

## Scope

<!-- What belongs to this story, and what does not. List the requirements it fulfils in `refs`. -->

## Acceptance

<!-- Given a starting point, when something happens, then this is the result. -->
