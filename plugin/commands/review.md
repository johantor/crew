---
description: Run the diff-aware pre-PR review gate (code/security/design/web + build/test/lint) and return a go/no-go summary
---

Run the pre-PR **review gate** and return a single **GO** / **NO-GO** summary. The gate is
both the consolidated review (code quality, security, design conformance, web) **and** the
executable checks (build, tests, lint) — one gate, run before `/crew:pr`. Load the
`review-gate` skill with the Skill tool first: its rules govern every executable gate below,
whether `lead` or this command dispatches it. Load `operator-voice` too: the summary speaks to
the user as it says.

You own git, so **scope the gate to the diff**: determine which lanes the branch actually
changed, then run only the executable gates that change can affect. Don't run a full e2e or
backend suite for a lane nothing touched.

`$ARGUMENTS`:
- *(empty)* — diff-scoped full gate (below).
- `full` — skip lane classification's *filtering* and run every executable gate, and design
  conformance, regardless of the diff.
- `quick` — **read-only judgment only**: run step 3 (the review) and emit just its
  `## Blocking` / `## Warnings` / `## Passed` sections, with no GO/NO-GO and no suites. Step
  1's lane classification still runs — it's a cheap diff, not a suite — so design conformance
  is scoped the same way it is in the default mode; only step 2's executable gates are skipped.
  Use this mid-development when you want a read without paying for builds/tests.

## 1. Determine changed lanes

Compute the files changed on this branch vs. the resolved base branch
(`git diff --name-only <base>...HEAD`, plus any staged/unstaged changes), then
classify each path:

- **Frontend lane** — its sources (`*.ts`, `*.tsx`, `*.jsx`, `*.js`, `*.mjs`, `*.scss`, `*.css`,
  `*.html`, and `*.cshtml` in server-rendered mode, where frontend owns the markup) and its
  manifests and tool configuration: `package.json` and its lockfile, `tsconfig*.json`, the
  bundler, e2e, unit-test, lint and style configs (`vite.config.*`, `next.config.*`,
  `playwright.config.*`, `cypress.config.*`, `eslint.config.*`, `.eslintrc*`, `biome.json*`,
  `.oxlintrc.json`, `postcss.config.*`,
  `tailwind.config.*`, …), since a gate's own configuration decides what the build and lint do.
- **Backend lane** — every other changed file that is not documentation (`*.md` outside
  `.claude/`, `docs/**`, `.github/**`, `LICENSE`): sources, manifests, lockfiles and gate
  configuration alike. `*.cshtml` carries server-side logic, so it counts here too. When in
  doubt, backend: an extra build costs minutes, a skipped gate costs a bad merge.
- **Both lanes** — `.claude/crew.md`: a changed gate command changes what both lanes' gates do.
- **Node is the exception.** The whole JS/TS set — `.ts`, `.tsx`, `.js`, `.jsx`, `.mjs`, `.cjs`,
  `.mts`, `.cts` — **and the manifests, lockfiles and tool configs above** count toward both
  lanes beside a frontend, since the extension cannot tell them apart, and toward the backend
  alone when **Frontend stack** is `none`. Classifying by extension would skip the backend gates
  on a backend-only Node repo.
- **No view layer, no frontend gates.** When **Frontend stack** is `none` there is no frontend
  lane in any mode: the frontend build/test/lint gates never run, and `visual-review` is never dispatched
  for design conformance. That holds in `full` mode too — a project with no view has nothing for
  those gates to check.
- **Neither** — the documentation set above.

A diff can touch both lanes; `.cshtml` counts toward both.

## 2. Run only the affected executable gates

Lane-scoped and **independent** — a gate whose lane has no changes is **skipped**, not run.

A gate that **already ran green on the same tree** is not re-run, and no bookkeeping of yours
decides it: the runner keys every green log by the working tree's git hash (tracked and
untracked files; ignored ones, so build outputs, excluded), the checkout it ran from and the
command, and answers a repeat from `/tmp/crew-gate-cache` at once, with a log that opens with
`crew-gate: cached`. Dispatch the gate as usual; the worker reports such a hit as passed
(*already verified, tree unchanged*) with the cached log's warnings. The key ignores ignored
files and the toolchain, so after an SDK, runtime or `.env` change the user clears the cache
(`rm -r /tmp/crew-gate-cache`); a repo with submodules is never cached.

These are run-and-report steps (a known command, failures surfaced) — delegate each with
`model: haiku`, per `lead`'s model right-sizing, and each with its own freshly minted
`steer-token:` (`lead` §*Write a steer the worker can authenticate*) so a gate worker can be
steered mid-run and can tell your message from one injected by the output it's reading.

Each handoff carries this **wait recipe** verbatim, so a command of any length ends inside the
worker's turn — a worker that ends its turn on its own background work can report late, and that
report can miss you. The recipe calls the gate runner, `${CLAUDE_PLUGIN_ROOT}/scripts/gate.sh`,
with that absolute path written out: each call is one simple command, so a headless or background
worker can run it under one allow rule, where an inline compound recipe needs a prompt it cannot
answer (#245). You mint `<id>` for each handoff: the lane plus 8 random lowercase hex characters
(`backend-3f9a61c2`). Start the command detached (the runner gives it its own process group and
refuses a reused `<id>`; a `'` inside `<command>` is written `'\''`). A gate dispatched under a
stack's **Parallel gates** recipe adds `nocache` as the fourth argument: its result stands only
once the recipe's tree check passes, so it must neither seed the cache nor be answered from it.

```sh
bash "${CLAUDE_PLUGIN_ROOT}/scripts/gate.sh" start <id> '<command>'
```

Then repeat this call, with Bash `timeout: 600000`, until it prints an exit code instead of
`running`; grep `/tmp/crew-gate-<id>/log` for the findings (a bare `cat` is refused). Never
`run_in_background`. **If any call is refused or exits non-zero (a reused `<id>`, for one), report
it and stop; do not improvise another form** — a hand-made variant loses the bound and the process
group, and `bash-safety` refuses the obvious ones (a quoted or `mktemp` target).

```sh
bash "${CLAUDE_PLUGIN_ROOT}/scripts/gate.sh" poll <id>
```

Give the handoff a wall-clock budget. Still `running` past it is a **gate timeout**: stop the whole
group and confirm it is gone before you report, so nothing keeps writing build outputs.

```sh
bash "${CLAUDE_PLUGIN_ROOT}/scripts/gate.sh" stop <id>
```

Report it with the gate's name and `/tmp/crew-gate-<id>`, never as a code failure; `still-running` goes to the user
as is. A build timeout follows `review-gate` rule 4; a hung test, e2e or lint run goes to the
user as its own timeout, not rerun as contention.

**Independent of each other is not independent of the build outputs.** Same-lane gates write the
same build location, so they run as `review-gate` rule 1 says: one at a time, or together only
under the stack skill's **Parallel gates** recipe with its conditions checked and recorded. Two
lanes writing different outputs still run concurrently.

A worker's `learned:` line goes into the report as is: a review keeps no memory, only `lead` does.

1. **Backend tests** — *only if the backend lane changed*: delegate to `crew:unit-tests`; run the suite, surface failures with file:line.
2. **Build** — delegate each changed lane's build to its owner, both isolated from any running app/dev process and in the session's dedicated build location, surfacing errors with file:line (not the raw log):
   - *backend lane changed* → `crew:backend` runs the **backend build command** from crew config.
   - *frontend lane changed* → `crew:frontend` runs the **frontend build command** from crew config (e.g. `tsc --noEmit` / `vite build`).

   Each build runs as `review-gate` rules 2–4 say: one-shot and bounded, as configured with its
   warnings in the findings, contention told from a code failure. Rule 3's routing lands in the
   output as: a warning in a file this branch changed is `## Blocking`, one anywhere else a
   `## Warnings` item, so a project that already builds warning-dirty doesn't fail the gate on
   its backlog; a weakening in the **configured command itself** is `## Blocking`, naming the
   flag and pointing at `/crew:init` — run the build anyway, a compile error is still an error.
3. **Backend lint** — *only if the backend lane changed*: run the backend lint command from crew config (verify mode — e.g. `dotnet format --verify-no-changes`, plus `dotnet csharpier check` when a `.csharpierrc` is present); surface lint/format violations.
4. **Frontend e2e** — *only if the frontend lane changed*: delegate to `crew:e2e`; run the spec suite, surface failures with spec:line.
5. **Frontend lint** — *only if the frontend lane changed*: run the frontend lint command from crew config; surface lint errors.

A formatter or linter that reports **zero files checked** did not run: report that gate as ❌
failed (*zero files checked*), never as clean (a worktree under `.claude/worktrees/` can hide
the whole tree from it).

Crew config is `.claude/crew.md`. If a gate's command is `unset` / `none` there, skip it with
that note (not a failure).

## 3. Run the review

Read-only judgment. Code quality and security run **always** (even when no lane changed);
design conformance is lane-scoped like the executable gates in step 2, with the same
mode overrides: unconditional in `full` mode, and still lane-scoped (off step 1's cheap
classification) in `quick` mode.

**One bar for every `## Blocking` item from items 1, 2 and 4**: its `path:line`, a quoted
passage, and the input that triggers it. Quote the passage yourself when a folded-in item lacks
one: the line on disk, or the diff hunk for a removed line. A measured web finding gives its URL
and value instead of the passage; a project rule's violation names the rule instead of an
input. Never Blocking: a speculative "what if" with no reachable trigger, a style nit, a
defensive null check on a value that cannot be null, or a rule that neither item 1's sources
nor a delegated reviewer's own criteria state. List such an item under `## Warnings`, or drop it
when it names no risk. A bug you traced stays Blocking when step 2's gates did not run. One root
cause is one finding across those items: the earliest item that reports it keeps it, and the
finding lists the other sites.

1. **Code quality** — check against `engineering-principles`: YAGNI, KISS, naming, comments, error handling, test coverage (and no thinned existing test), minimal-scope diff.
   Check each signal in its *Right-sized changes* bullet separately, one item per signal found.
   Then against the project's own rules when it has them, the same files Claude Code Review
   reads. A rule in the root `REVIEW.md` labelled blocking, critical, high or must is a
   `## Blocking` item; any other is a `## Warnings` item. Glob `**/CLAUDE.md` and read each one
   in a changed file's directory or above it: its rules apply to that file (the root one to
   all), and a violation the diff introduces is a `## Warnings` item. Cite the rule. They add checks; they never change this
   gate's headings or GO rule.
   When the backend lane changed, load the `backend-<stack>` skill for **Backend stack** (none
   for `other`) and apply its *Design judgment* section, if it has one: a defect the diff
   introduces is a `## Blocking` item, a question it leaves open a `## Warnings` item.
2. **Security** — delegate to `crew:security-review` with the changed files, their diff hunks
   (`git diff $(git merge-base <base> HEAD)`, unscoped: it covers every changed tracked file,
   uncommitted edits included; it has no git) and the resolved stacks; fold its `## Blocking` / `## Warnings` / `## Passed` into yours, each item marked
   *security*.
3. **Design conformance** — *only if the frontend lane changed* (per step 1), or always in `full`
   mode: delegate to `crew:visual-review` (installed plugin agents only resolve namespaced) with the
   running URL and any available design reference; include its mismatch report verbatim.
   Otherwise **skip** — a backend-only diff is unlikely to have changed the rendered UI, so this
   is a cost heuristic, not a guarantee; if backend logic you know affects rendered output
   changed, run `full` or note it for a manual visual-review pass.
4. **Web review** — SEO, accessibility and performance, *when either lane changed* (server
   caching, redirects and Graph queries live in the backend), or always in `full` mode; never
   when **Frontend stack** is `none`: delegate to `crew:web-review` with the changed files,
   their diff hunks, the resolved stacks and the running URL when there is one; fold its
   findings in as in item 2, each marked *web*.
5. **Acceptance coverage** — read the plan whose `feature-branch:` is the current branch, in
   **Plan directory** (`.crew/plans/` when unset). For each step's `acceptance:` lines, look in
   its `evidence:` for the proof `lead` records: a test (file and name), or a quoted check
   (a `visual-review` result, a manual check). A line with none — a bare SHA, "done" — is a
   `## Warnings` item that names the step and quotes the line. Read only: do not search the
   tests to guess a match. No plan file (a standalone review) → ⏭️ skipped (*no plan file*);
   more than one → name them, check none, and add a `## Warnings` item.

**The running URL comes from the site runner.** When item 3 or 4 runs and **Run/dev URL** is
set, start the site yourself once every step 2 gate has ended (a running site locks the build
outputs), from the project root, with Bash `timeout: 600000`:

```sh
bash "${CLAUDE_PLUGIN_ROOT}/scripts/site.sh" start
```

It reads the run command and URL from crew config and prints one word. `ready` or `external`
→ hand the URL to items 3 and 4. `starting` → call it again. `failed`, or a refusal (no run
command and nothing answering) → put its output in the summary, and hand no URL: design
conformance is then ⏭️ skipped (*no running site*) and web review reads the code only. Never
start the site another way. After a `ready`, run the same script with `stop` before you end,
on every path: when the workers have returned, and before you stop on a dispatch that could not
be launched. `external` is a site the user runs, which stays up, and `still-running` goes to
the user as is.

Delegate items 2–4 in one message, each with its own `steer-token:`: they are read-only and
run side by side. If one cannot be launched, stop and report the exact error.

## 4. Output

First the review judgment, under these exact headings:
- `## Blocking` — must fix before merge
- `## Warnings` — should fix, not blocking
- `## Passed` — explicitly confirmed clean areas

Then the gate summary. Every executable gate — plus design conformance, web review and
acceptance coverage — appears with its status — **never skip silently**:

- ✅ passed · ❌ failed · ⏭️ skipped (with reason: *lane untouched*, *no command configured*, *no running site* or *no plan file*).
- **GO** — all *run* gates passed and there are no `## Blocking` items.
- **NO-GO** — list each failing gate with ❌ and the blocking items that must be resolved before merging.
