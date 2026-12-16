---
name: how
description: "Explain how part of the codebase works. Use for \"how does X work\", a walkthrough before you change an area, and placement questions (\"where should this live\", \"which module owns this\", \"is this the right layer\"): architecture, runtime flow, a mental model to work from."
---

# How

The user wants a mental model of an area, not a list of files. Explain it so an experienced
engineer new to the area could start work in it.

If the scope is unclear, state how you read it and go on. The user can redirect.

## 1. Explore

When the area spans more than a few files, launch one read-only `Explore` agent with the user's
question and this brief, so the search does not fill this session's context. For a smaller area,
or with no `Agent` tool, explore yourself with `Read`, `Grep` and `Glob` to the same brief.

> Explain how this area of the codebase works, for an experienced engineer who has not worked in
> it. Read the project's `CLAUDE.md` and `AGENTS.md` first for its conventions, then the code; do
> not guess from names. Cover: what the area is for, its main parts and
> what each owns, how a typical request or call flows through them, where it meets the rest of
> the system, and the conventions a change here must follow. Cite `path:line` for each claim.
> For a placement question, name where the thing should live and why, against the existing
> layering. Change nothing.

## 2. Present

Give the explanation. Light edits for clarity, or to tie it to this conversation, are
fine; do not rewrite it. Say what it did not cover.

Change no file. A change the explanation suggests waits for the user to ask for it. For why the
code is this way, use the `why` skill.
