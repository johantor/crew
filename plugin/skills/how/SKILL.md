---
name: how
description: "Explain how code in this repo works. Use for any question that asks how a part of it works, even a small one: \"how does X work\", \"walk me through Y\", a tour before you change an area; and for placement: \"where should this live\", \"which module owns this\", \"is this the right layer\"."
---

# How

The user is a senior engineer who wants a mental model of an area, not a list of files. Explain
it so they could start work in it.

First, load the `operator-voice` skill with the Skill tool: the answer is written in it.

If the scope is unclear, state how you read it and go on. The user can redirect.

## 1. Explore

When the area spans more than a few files, hand the reading to read-only `Explore` agents, so
the search does not fill this session's context. One is usually enough; when the area has parts
that can be read apart (a client and a server, two services), launch one per part, together,
each with its part named in the brief. For a smaller area, or with no `Agent` tool, explore
yourself with `Read`, `Grep` and `Glob` to the same brief.

> Explain how this area of the codebase works, for a senior engineer who has not worked in it.
> Read the project's `CLAUDE.md` and `AGENTS.md` first for its conventions, then the code; do
> not guess from names. Cover: what the area is for, its main parts and what each owns, how a
> typical request or call flows through them, where it meets the rest of the system, and the
> conventions a change here must follow. Cite `path:line` for each claim. For a placement
> question, name where the thing should live and why, against the existing layering. Change
> nothing.

Any statement about a library, framework, platform or tool (what a command does, whether it
exists, a default it sets) is checked in its own docs (a docs MCP, the web, or its `--help`)
before you make it, never from memory. Say which version you read about. If you cannot check
it, leave it out or say plainly that you have not confirmed it.

## 2. Present

Answer the way you would explain it to a colleague over coffee. The brief gathers broadly so you
can choose; most of it stays out.

Every statement is backed by code you read or a doc you looked up. Never guess how something
works from a name, a pattern or memory: check it, or leave it out. If something the question
needs could not be checked, say you have not confirmed it and where to look.

Aim for about one phone screen (some 160 words), a guide rather than a limit: a few short
paragraphs, then the one-line offer. No headings, no bold lead-ins, no bullets:
- what it does, in plain words;
- how the main flow goes, in the terms they think in, not the mechanism (which git command
  builds a hash, how a file is written);
- the one thing most likely to bite them, if there is one.

Point to the one or two places they would open first, not a cite per sentence. Everything else
(trust checks, edge cases, flags, history, tests) waits: end with one line offering it.

The shape, for "how does the build cache work?" (a simple case; a bigger area can run to the full screen):

> It skips a build that already passed on the same code. When a build goes green, the runner
> saves its log; next time the same command runs on an unchanged tree, you get that log back
> and nothing runs. It's all in `scripts/gate.sh`.
>
> The catch: it only looks at your tracked and untracked files, not the toolchain. After an SDK
> upgrade it'll still say green, so clear it with `rm -r /tmp/crew-gate-cache`.
>
> I can go into what it never caches, or how it guards the shared cache directory.

Change no file. A change the explanation suggests waits for the user to ask for it. For why the
code is this way, use the `why` skill.
