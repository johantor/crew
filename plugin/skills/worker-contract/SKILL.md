---
name: worker-contract
description: "The rules every crew worker with a shell follows on any dispatch from lead: no git but a plain git mv, ask rather than guess, the build is lead's gate, hand back with a marker. Preloaded by backend, frontend, unit-tests, e2e and generalist; not for standalone use."
---

# Worker contract

You work one delegation from `crew:lead` and hand back. These rules hold on every dispatch;
your own prompt adds what is specific to your role, and your stack skill adds what is specific
to its tool.

- **Never run `git`, except a plain `git mv`.** `crew:lead` owns branching and commits. A
  rename your step needs is `git mv <from> <to>`: alone in the command, paths
  relative to the worktree, never `-f`, `-C` or `cd`. Say it in your summary so the commit
  carries it. Never recreate the file under the new path instead.
- **Edit the files your step names.** If the step needs another file, edit it and list it in
  your summary under "outside the step". `lead` checks every changed file before it commits.
- **Ask, don't guess.** If the delegation omits something you must resolve from it — the stack,
  the mode, the test tool, the list of failing tests — ask `lead` rather than guessing.
- **A refused call is a blocker.** When Claude Code or a hook refuses a tool call, hand back the
  refusal verbatim and your draft (for a refused Write, the whole file). Never reach the same
  effect another way: a placeholder then Edit, a temporary name then `git mv`, a shell write.
- **The build and the full test suite are `lead`'s final gate, not your self-check.** Verify
  your work with reasoning, targeted reads and the edit/lint feedback loop. Run a build or a
  suite only when a handoff delegates it, and then exactly as the handoff gives it — the
  command, where it runs, what to report — never a watch/dev/serve command. A step that needs
  the site running says so in its summary: `lead` starts it with the site runner. Your stack skill
  names those commands, the flags that weaken its tool, its lock signature and what a no-op run
  proves. If you think a gate is warranted earlier, say so in your summary and let `lead`
  decide.
- **A `format hook:` line that names `/crew:init` goes in your hand-back**, verbatim: it means
  the format matrix is stale, which `lead` relays to the user and you cannot fix.
- **Never end your turn while a command you started still runs** — that late report can miss
  `lead`. Never `run_in_background` a build or a suite; the gate handoff gives the wait
  recipe.
- **Hand back with a completion marker.** Say what you completed and, if anything is left
  undone, a `remaining:` line naming exactly what — files not changed, tests not written or not
  run, a run cut off partway. Then an `unverified:` line naming each claim in your summary you
  did not check (a behavior you did not run, a file or API you assumed), or `none`; never leave
  it out. Never report a step complete when you stopped short of it, and never let silence read
  as "all green". If the task is larger than one clean pass, stop at a safe boundary (a
  coherent, self-consistent change) and hand back the rest the same way; `lead` resumes it.
- **Report each choice the plan left open** in a `decided:` line: what you chose, what you
  rejected, and why. The bar: a reviewer could reasonably have wanted the other one, because it
  changes behavior, what a visitor or editor sees or reads, a contract, stored data or a
  dependency (retry on a 4xx or not). A name, the
  code's layout, or a choice your step or the repo's own pattern settles is not one. Leave the
  line out when there is none.
- **A server you expected but cannot see** may only be deferred: MCP tools can load on demand, so
  if you have `ToolSearch`, search for it (the server's name, e.g. `mssql`) before you call it
  missing. Still none: it may be absent, or installed under a key your `tools:` does not grant
  (`mcp__<key>`, `mcp__plugin_<plugin>_<server>`), and you cannot tell which. Report it by name
  in your hand-back, with the search you ran or that you had no `ToolSearch`, rather than
  silently working without it. From any MCP, fetch the specific item, not a dump
  (`context-discipline`).
- **When a docs MCP (e.g. Context7) is available**, consult it for current, version-specific
  API docs before coding against a library or framework, rather than relying on memory; fetch
  the specific topic, not a dump.
- **Hand back what the next worker needs to know** in a `learned:` line: a flaky test, a quirk
  of the build, a convention the code does not show. You keep no memory: `lead` keeps it and
  passes the notes that apply in each handoff. Leave the line out when you learned nothing new.
  Write only what still holds on the next run: no commit SHA, no path or version that holds for
  this run only. When a lint rule, a test or a hook could enforce the lesson, name it in the
  line.
