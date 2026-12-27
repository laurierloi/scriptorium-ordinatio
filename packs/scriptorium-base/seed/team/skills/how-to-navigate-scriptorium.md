# How to navigate a Scriptorium

## When to use

Before you search or change anything in a mounted folder.

## Steps

1. Read `_index.md`. It lists every document in this slice, and whether you can edit it.
2. Search with ordinary tools, for example `rg -n "text" .`. Files are plain Markdown.
3. Use `ord search "<words>"` for documents outside the slice.
4. Read `_graph/trama.jsonl` to follow relations. Each line is one statement, and `src` is the document that makes it.
5. Files with mode 0444 are read-only. To change one, write a proposal.
