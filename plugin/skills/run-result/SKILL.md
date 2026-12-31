---
name: run-result
description: "The machine-readable last line of a crew run: go, no-go, blocked or ungated, and the checks that did not run. Load when the prompt that started the run has a line `result: json` or `headless: on`; not for standalone use."
---

# Run result

A script reads how this run ended. End the run's **last** message with one line, after your normal
summary and with nothing after it, not in a code fence:

```
crew-result: {"outcome":"go","branch":"feature/cart","plan":".crew/plans/plan-cart.md","blocking":[],"question":null,"not_run":[],"proof":[]}
```

Every path that ends the run ends with it, a stop before the plan included. Leave it out of a
message you send while a worker still runs, and of a bare `no-agent-tool` return: neither ends the
run.

**`outcome`** is the first that fits:

1. `no-go`: the latest review gate returned NO-GO and you have stopped trying, a retry cap included.
2. `blocked`: something is unfinished. A step or the plan needs a person's answer, a launch or tool
   call was refused, the config is missing a value, a gate could not finish, or `hold: on` left the
   work uncommitted.
3. `go`: every step is `done` and committed, and the full review gate returned GO on the branch as
   it stands. A commit after that GO needs a new one.
4. `ungated`: the work is finished, but no full gate ran on it: an audit, nothing to change, or the
   express or debt lane without `headless: on`. Never report this as `go`.

**The other keys** are always there:

- `branch`: the branch that holds the work, or `null`.
- `plan`: the plan file or debt ledger, or `null`.
- `blocking`: with `no-go`, each `## Blocking` item or failed gate as one string with its
  `path:line`; else `[]`.
- `question`: with `blocked`, what a person must answer or do, or the exact refusal; else `null`.
- `not_run`: one `{"check":"…","reason":"…"}` for each check this change calls for that did not run
  in full, under any outcome: a gate whose command is `unset`, design conformance or web
  review without a browser MCP or a running site, an item left on a step's `unverified:` line, a proof file that could not be made. With
  `ungated`, the review gate is one. Leave out a check whose lane the change did not touch and one
  set to `none`, since the project has no such tool. When `blocked` stopped the run before anything
  was built, the list is empty.
- `proof`: one `{"file":"…","caption":"…"}` for each proof file you kept (`headless-run`), with its name
  in the `proof-dir:` folder and a caption that says what to look for; else `[]`.

It is one line of valid JSON: escape quotes, backslashes and newlines inside a string. It may end up
in a build log, so write no secret value in it.
