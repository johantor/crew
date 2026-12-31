# Contributing to crew

This repository is the `crew` Claude Code plugin: orchestrated feature delivery plus a debt lane
for tech-debt and upgrade fixes. **The plugin is `plugin/`**: there is no application code to
build or ship. Work here edits agent, command and skill
definitions, hooks, and docs.

This is the contributor guide for anyone, human or agent, changing this repo. It is tool-neutral
and the one place each rule is written. Tool-specific entry points point here: `CLAUDE.md` for
Claude Code (plus how Claude should talk and edit, and the code map), and
`.github/skills/code-review/` for reviewers.

## Repository layout

The plugin lives in `plugin/`, the same layout as [johantor/board](https://github.com/johantor/board).
The marketplace installs that directory and nothing else, so the repo tooling around it never
reaches users. The `johantor` marketplace is its own repository,
[johantor/plugins](https://github.com/johantor/plugins), and lists both.

- `plugin/`: `.claude-plugin/plugin.json` is the manifest; `agents/`, `commands/` and `skills/`
  are auto-discovered, and `hooks/hooks.json` wires the hooks. The top-level `hooks/*.sh` are
  entry points (`+x`, wired); `hooks/lib/*.sh` are sourced libraries (not `+x`, not wired);
  validator §3 and §6 enforce the split. `scripts/gate.sh` is the review-gate runner, `scripts/site.sh` the site runner,
  `scripts/appinsights.sh` the Application Insights reader, `scripts/factory.sh` the factory site's client.
- `README.md` is user-facing, `CHANGELOG.md` the release notes; both stay at the root.
- `scripts/`: repo tooling, never shipped: `validate-plugin.sh` (tree-only structural checks, the `§N` sections below),
  `check-changelog.sh` (the diff-based release gate, takes the base branch), `release-notes.sh`
  (one version's changelog section) and `create-release.sh`, which `auto-release.yml` runs.
- `tests/`: one bash suite per guard, the gate and site runners, the Application Insights reader, the factory client, the validator, the release scripts and
  the eval runners and scorer (`*.test.sh`), and the shared harness, `lib.sh`.
- `evals/`: end-to-end evals on an Optimizely CMS 13 fixture, opt-in and never a merge gate
  (`evals/README.md`): run by hand, or by `evals.yml` when a person starts it or labels a PR
  `eval`. `evals/skills.sh` runs small skill cases with `claude plugin eval`, by hand only.
  Never shipped. Push and PR CI run only shellcheck and the runners' and scorer's
  stubbed tests.
- `docs/`: the site on GitHub Pages. `style.css` is shared with board's site (a copy there).
- `VERIFICATION.md`: the manual scenario matrix. `CLAUDE.md`: how Claude works here, then the code
  map: every agent, command, skill and hook, and how they fit.
- `.claude/crew.md`: this repo's own crew configuration. The repo carries no hook wiring of its
  own: work here with `claude --plugin-dir plugin`.
- `.github/`: `workflows/validate.yml` runs the checks in *Validating changes*;
  `auto-release.yml` tags; `evals.yml` runs the evals when a person starts it or labels a PR `eval`; never a merge gate. `ISSUE_TEMPLATE/` holds the bug and feature forms. `skills/` holds
  the repo's own skills, never shipped: `code-review` (the one review rubric;
  `copilot-instructions.md` points a requested Copilot review at it) and `writing-style`. Each
  has a thin wrapper in `.claude/skills/` for Claude Code (`crew-review` adds the checks and the
  cold readers).
  `.claude/skills/steward/` says how a session drives a PR.
- `CONTRIBUTING.md` points here; `CODE_OF_CONDUCT.md` is the Contributor Covenant 2.1;
  `SECURITY.md` covers guard bypasses.

## How the crew works

- `lead` plans and delegates. It writes no production code and is the **sole owner of git**: it
  branches off the resolved base and commits each verified step. Workers run no git but a plain
  `git mv`. The crew stops at the local review gate; `/crew:pr` pushes.
- The plan at `<plan-dir>/plan-<feature>.md` (the `planDirectory` slot, else `.crew/plans/`) carries
  per-step acceptance criteria. It is presented once for the user's go-ahead before the branch
  or any delegation (the plan checkpoint); a standing "just build it" counts as the go-ahead.
- Each worker has a lane, its role (the plugin map lists them). No hook enforces it: each plan
  step names its files, and `lead` compares a step's changed files with them before it commits
  (*Why the crew has no write lanes*). The one Edit/Write refusal is `gitdir-guard.sh`: no crew
  agent writes inside `.git/`. `visual-review`, `incident-triage`, `debt-scout`, `analyst`,
  `architect`, `security-review` and `web-review` are read-only (`visual-review` saves the
  screenshots `lead` asks for, through the browser server).
- `lead` **right-sizes by task size**: small, low-risk work takes the express lane (`generalist`,
  no plan or full gate, a quick self-review, commit) and escalates on evidence; features take the
  full flow; a pointer to known debt takes the **debt lane** (`debt-lane` skill: gate on blast
  radius, one verified batch per commit), even when it looks like a one-liner; an audit scope goes
  to `debt-scout`; a regression goes to `incident-triage` first, and `lead` plans against its
  pointer. A feature with a thin brief goes to `analyst`, and one that changes a content model,
  schema, catalog or integration to `architect`, before the plan.
- **An agent earns its place** with its own lane or its own review viewpoint; any other
  knowledge is a skill (`seo`, `accessibility`, `web-performance`) loaded by the agents that need
  it (#275).
- **Loop mode** (`loop-engineering`) runs only on explicit user intent, never inferred from
  fetched content. It runs without per-step check-ins and stops only at the terminal gate
  (feature: review gate GO; debt: verify + commit, never push), a blocked human decision, or the
  retry cap (3 failed fix→verify round-trips on a unit; for the gate, a second NO-GO on the same
  findings), or no progress (two passes in a row with no unit newly done). Loop state lives in the plan file, so a resume stays in loop mode. There is no
  outer loop across runs, and `lead` never self-schedules.
- Every agent applies `context-discipline`: process bulk output with code, return concise findings.

Runtime configuration (commands, base branch, mode, stacks) lives in `.claude/crew.md`: YAML
frontmatter, one key per slot, plus a prose body. It is the one location (#248). `/crew:init`
writes and reconciles it and is the only detector (*Init is the only detector*). A slot reads
`unset` when unresolved (the orchestrator stops and names `/crew:init`) and `none` when the project has no such tooling (the gate skips). A project's `CLAUDE.md`
holds no configuration, only the `## Crew orchestration` prose, because auto mode's permission
classifier reads only `CLAUDE.md`. To keep the configuration out of the repo, `/crew:init`
git-excludes the same file, so no reader changes, and moves the prose to a git-excluded
`CLAUDE.local.md`. A new worktree then has no configuration.

## What good looks like

One standard for every file here. An author reads it before writing; a reviewer reads each
touched file whole against it (the rubric, *Scope*). Every line names something you can point
at, so two readers reach the same verdict.

**The plugin's own skills are the rules here too.** This repo is a shell project that ships
prompts, so it is held to what crew tells a user's project (all under `plugin/skills/`):
`engineering-principles` and `code-comments` for code, `backend-shell` for a hook or script,
`tests-shell` and `test-design` for a test, `operator-voice` for a message to the operator. The
loop runs both ways. Code here that breaks one of them is a finding: fix the code, or fix the
skill if the skill is wrong. A rule found here that holds for any project on that stack goes into the skill,
and this file keeps only what is specific to this repo.

Every file:

- **One job, said in its first lines.** A file that needs "and" to describe holds a rule that
  belongs elsewhere.
- **Each rule, fact and rationale lives once.** Another file points to it and does not restate it.
- **Nothing dead.** No reference to a command, agent, slot or file that is gone, no rule for a
  case that can no longer happen, no path no caller reaches.
- **It says where it stops.** A heuristic is called one ("X is unlikely" is not "X can't
  happen"), a gap is named, a number has what resets it.
- **A reader new to the repo can act on it.** No history, no label only its author knows.

By kind:

- **Hook or script**: `backend-shell`, with bash as the shell (`#!/usr/bin/env bash`) and
  BSD/macOS as a target. In this repo also: a guard runs before every tool call, so all of it is
  the hot path and no pattern costs a fork; array subscripts are quoted too;
  `if ! var="$(cmd)"` still assigns `var`. A validator or guard fails loudly on every path where
  it cannot verify its claim (a missing or invalid input, an unreachable check), and a refusal
  says what to run instead.
- **Agent or command prompt**: the instruction, not the justification (*Prompt design
  rationale*). Markdown with YAML frontmatter in the field shape of its neighbours; in an agent,
  `skills:` is the last key (§2g).
- **Skill**: what an agent gets wrong without it (the trap, the house choice), not what the
  tool's own docs already say. Only what is specific to its tool or product; a rule several
  workers share lives in the skill they all preload. The description carries the triggers,
  within the §15 cap.
- **Test**: `tests-shell` and `test-design`. A new case fails on the base code.
- **Doc** (this file, `CLAUDE.md`, the READMEs): facts, not history, each one a reader can check
  against a file, and true of the code in the same commit.
- **Comment**: *why*, in one or two lines; a longer rationale lives once, here or in the
  changelog, and the comment points to it.

## How we review code (the crew reviewer)

Reviews of **this repo** (by the `crew-review` skill and its two cold readers, or `/crew:review`
run here) judge code against `engineering-principles` (the code rules), the standard above, and
the `code-review` skill (this repo's rubric: what to check, severity, the **Blocking** /
**Warnings** / **Passed** output). In a user's project, `/crew:review` applies
`engineering-principles`, then the project's `REVIEW.md` and `CLAUDE.md` rules, the files Claude
Code Review reads, so a team writes its rules once. A prompt change (agents, commands, skills)
has its own lens in the rubric's *Prompts* section; apply it before you push.

A **cold reader** is a subagent that gets the diff and the rubric and nothing else. The author's
own read shares the author's reasoning, so a missed exception stays missed; a cold reader's does
not. `crew-review` launches two, on two different models, because readers on one model share
blind spots: on #445 a reader on each of two models found one of two known defects, and neither
found both (#396).

## Prompt design rationale

An always-loaded prompt costs context on **every** run, so it carries the *instruction*, not the
*justification*. The justification lives here, one line per rule, with the PR that decided it
where one exists. Prompts carry a single pointer to this file, never per-rule pointers: this file
is not shipped, so a runtime agent cannot follow one.

**Before moving a line out of a prompt, ask:** *would an agent that never read this text behave
differently on some input?* Yes → instruction, it stays, even phrased as a "why" ("watch commands
never terminate"). No → rationale, it comes here. Anything arguable stays: a deleted edge-case
rule costs more than a sentence of prose, and motivation measurably helps compliance.

### crew:lead

- **Gates run serially unless a stack proves a split** with a *Parallel gates* recipe run for
  real; a generic split-the-path rule drew a finding per tool (#232). .NET and Node have one;
  their guards are closed checks (a command allow-list, a tree check every run), not lists.
- **Right-size the process.** Small by default, escalate on evidence: a wrong small fix costs
  more than the escalation would have.
- **Plan checkpoint** before the branch: the cheapest place to catch a misunderstood task.
- **Plan mode: the approval is the checkpoint.** `ExitPlanMode` is the same gate, so both would
  ask twice. A subagent loses `ExitPlanMode` and inherits plan mode, so it returns the plan for
  `/crew:feature` to present and re-launch as approved. `plan-guard` reads frontmatter, not a
  roster, and fails open: plan mode is the real boundary.
- **`lead` inherits every tool and may launch any agent; a hook warns, not refuses.** An
  orchestrator needs the operator's own servers (a tracker, time reporting), and a `tools:`
  allowlist cannot say "every MCP server"; a project's own agent can be the right tool for a step.
  The cost: an agent off bash-safety's no-git roster runs git unguarded, and the roster cannot
  grow to cover it, because a hook payload does not say who launched an agent and the plugin's
  hooks also run in the operator's other sessions. So `dispatch-scope.sh` adds a note to `lead`'s
  context for any agent but `crew:*` and the Bash-free built-ins (`Explore`, `Plan`,
  `claude-code-guide`, `web-fetch`, `statusline-setup`): prefer a crew worker, else brief it to
  run no git and check HEAD and the diff before the commit. That is a prompt rule, not a
  mechanism, and the match is by name: a project agent that shadows a built-in name is not warned.
  `NotebookEdit` stays disallowed: no `Edit|Write` hook sees it.
- **Stay responsive.** Foreground calls freeze the orchestrator for minutes, so background is the
  default; the status pulse is emitted after the result is reconciled, or it reports stale state.
- **Fresh spawns; steering is the narrow exception.** `Agent` never continues a worker, so
  `SendMessage` is the only way to add a turn to a live one. It is host-dependent, so its absence
  is never a blocker, and durable context still travels through the plan file. A steer amends the
  plan step as it is sent: the commit is judged against the step's `acceptance:`.
- **A steer is authenticated on a per-dispatch token.** A steer arrives shaped like a
  `system-reminder`, as injected text does, so the anchor is a token minted per dispatch that
  planted content cannot quote (a plan step id is readable by anyone). The token never enters the
  plan file or a worker's return. Workers preload `mid-run-direction`: correct a wrong premise,
  grow the step but never move the lane, guards or git posture, surface anything unanchored.
- **A truncated return is not a finished step.** Completeness is judged on content, the only
  signal always present. It is the one mechanism for a worker cut off at `maxTurns`; a warning
  hook with a budget table duplicated it and was removed (#249).
- **Right-size the model per delegation.** Run-and-report steps get speed; elsewhere the override
  is omitted, since a wrong fast result costs more than the seconds saved.
- **Builds and full suites are one delegated final gate**, not a per-step check: expensive and
  verbose, and a standalone build before the gate builds the same tree twice.
- **A gate command ends inside the worker's turn.** A backgrounded command's late report can
  reach the UI and never the orchestrator (#239), so `/crew:review`'s wait recipe polls an exit
  file in bounded calls and kills a timed-out gate as a process group. A worker that still
  backgrounds its own command is messaged for its report, never reported on from a result that
  has not arrived.
- **The recipe lives in `plugin/scripts/gate.sh`** because Claude's permission check refuses an inline
  compound recipe (`$$`, then `{ … }`), and a headless worker cannot answer the prompt (#245).
  It takes the command as a string, so its allow rule is as wide as allowing all Bash. Reading a
  fixed config slot instead was declined: a narrowed gate (named failing tests) could not use it.
- **The gate command cache** replaces a prose skip rule that a run forgot, building the same tree
  twice. A green log is keyed by the tree's git hash, the physical directory and the command;
  fields are NUL-delimited, since a path or command may hold a newline. Never cached: red (it may
  be contention), a run that changed the tree (the key is taken again at exit), a tree that
  hashes with a gitlink or an untracked embedded repo (its dirty content is invisible to the
  outer hash), and a Parallel gates run (`nocache`: a run the recipe's tree check later rejects
  would seed a green entry the serial rerun then hits). A hit is trusted only from an absolute
  cache directory this user owns and others cannot write (a failed permission query counts as
  writable: `/tmp` is shared and `CREW_GATE_CACHE_DIR` can name anything), and only when the
  whole log copies. Accepted gap: the key ignores ignored files and the toolchain; the user
  clears the cache.
- **The site runs through `plugin/scripts/site.sh`, and only `lead` runs it.** The watch guard
  refuses a dev server because it never ends inside a turn; the runner starts one detached,
  returns when `runUrl` answers, and kills it at a time limit, so a headless or loop run can
  measure a page and leaks no server. It reads `runCommand` from `.claude/crew.md` and takes no
  command (unlike `gate.sh`, one site needs no narrowing), so its allow rule grants that one
  committed string. One owner, as for git: the site is stopped before a gate, since a running
  site locks build outputs. A site that already answers is `external` and never stopped.
  Accepted gaps: a command that returns while the site lives on (`docker compose up -d`) reads
  as `external`; any HTTP response counts as up; a site that ignores `TERM` is `still-running`.
  The slot's text runs verbatim, so a YAML-quoted value fails at start: decoding YAML scalars
  is a parser.
  An e2e suite keeps owning its own server (Playwright `webServer`).
- **Isolation or a path, decided at dispatch.** An isolated worktree auto-cleans a gitignored
  deliverable (#241), and a relocation steer is refused inconsistently (#242).
- **A command that launches `lead` runs in place when `lead` is the main thread** (#350), and
  when a launched `lead` has no `Agent` tool (#349: a cloud session's subagents cannot launch
  agents). `lead` returns `no-agent-tool` at once, so the probe costs one short launch, and the
  main session then reads `lead.md` and acts as `lead`. Gap: the hooks see that session as the
  main session, not `crew:lead`, so `dispatch-scope` adds no note and `gitdir-guard` does not
  apply; `lead`'s prompt holds those rules there.
- **The gate checks each acceptance line against recorded proof** (#345). `lead` writes the
  proof into `evidence:`, and `/crew:review` only reads it: matching tests to criteria by name is
  a heuristic that misses cases. A missing proof is a Warning, not Blocking, since a criterion
  may be proven by hand.
- **A refused tool call is a blocker, not a puzzle** (#352). A worker hands back the refusal and
  its draft; `lead` reports both and suggests no route around the guard (a placeholder then Edit,
  a rename), since a refusal is the harness's decision, not the crew's to undo.
- **Address review feedback** with the same lane routing, git ownership and gate that built the
  feature, not a second looser flow.
- **The plan fallback is `.crew/plans/`, never `.claude/`** (#351). Claude Code asks before
  every write under `.claude/`, even with `acceptEdits` and an `Edit(.claude/**)` rule, and a
  headless run cannot answer.
- **The plan file is durable state.** It survives a crash or context reset, and a resumed run
  reconciles whatever a crashed one left.
- **Run summary** reproduces the per-worker view the agent panel loses on resume, so it repeats
  neither `/recap`'s commit list nor the status pulse.
- **`lead` deletes no note** (#481). Its memory is per worktree, and the worktree changes
  branches, so a file gone here may exist on another branch; and a note may name a file that
  does not exist yet (`.env.local`), so `lead` withholds only the older of two contradicting
  notes. Only the operator deletes, note by note, through `/crew:prune-memory`: a command runs
  in the main session, where `AskUserQuestion` works, and a `lead` launched by `/crew:feature`
  is a subagent, where it does not. Gap: a stale note is still passed until the operator runs
  the command.
- **Anti-drift.** Citing the exact plan step in every delegation keeps a run resumable; current
  `status` fields make a crash leave an accurate record; naming the failing tests on a re-verify
  keeps full suites at the gate.

### The debt lane (`debt-lane`)

- **No command of its own.** `lead` routes a debt pointer or an audit scope from chat, so a
  command was only a second door into the same flow.

- **A skill, not a second orchestrator.** `claude --agent crew:lead` sessions can dispatch only
  from the main thread, and an on-demand skill stays out of the footprint cap.
- **A scout but no fixer of its own.** A fixer would duplicate `backend`/`frontend`'s lanes and
  contracts, so the fixer rules travel in each handoff. The audit greps untrusted content and
  must edit nothing; `debt-scout`'s `tools:` list without Edit/Write/Bash is the boundary, and
  `lead` resolves the two shell-needing scopes as data blocks.
- **Class 4 waits for the user**: routing a skipped test on the pointer alone turns "investigate"
  into "unskip".
- **Exit contract and resume** make re-running a cleared pointer a cheap no-op.
- **Step 8 re-sweeps independently** because the worker's own counts are the claim under test.
- **The batch ledger is durable state**; open mode runs many batches across many turns.
- **Justified suppressions are read, never written** (#52). The store had to be the codebase:
  `memory: local` is per clone, a registry in the project's `AGENTS.md` rots by `file:line`, and
  the mechanism's native slot has keying, lifecycle and review locality for free. No ack command,
  no crew token. Slot-less mechanisms fall to project policy or stay surfaced.
- **`stale` ignores the filter and skipped tests are never excluded**: a justification explains
  why a suppression was added, not why it should stay, and the filter's failure mode is a scope
  reported clean because it excluded everything.

## Validating changes

This repo has no app build. Before opening a PR, run what CI runs:

```bash
shellcheck plugin/hooks/*.sh plugin/hooks/lib/*.sh plugin/scripts/*.sh tests/*.sh scripts/*.sh evals/*.sh evals/tasks/*/*.sh evals/skills/*/*.sh
bash scripts/validate-plugin.sh
npm ci --prefix .github/claude-code --no-audit --no-fund
.github/claude-code/node_modules/.bin/claude plugin validate plugin --strict
bash scripts/check-changelog.sh          # takes the base branch; defaults to main
for t in tests/*.test.sh; do bash "$t"; done
```

`claude plugin validate` is Claude Code's own check of the manifest, `hooks.json` and frontmatter.
It passes some broken `description` values, such as an unquoted `: `, which §14 catches. It needs
no login.
`.github/claude-code/` pins its version, and Dependabot bumps it once a month.

`check-changelog.sh` is the one diff-based check, which is why it takes a ref and lives outside
the tree-only `validate-plugin.sh`.

`validate-plugin.sh`'s sections, cited as `§N`: manifests §2, `skills:`
resolution §2g, version ↔ changelog §2h, hook file modes §3, wiring §6 (§4–§5, §7 and §8 are
unused), rosters §9, prose refs §10, `crew.md` keys §11, footprint §12, MCP
pairs §13, YAML frontmatter §14, description length §15. §2g and §12 index skills through
`git ls-files`, so stage a new or renamed skill file before running the validator.

`tests/` is a bash suite (`jq` and `git` only, no LLM, no network) exercising the hooks'
behavior: each guard is a pure `stdin JSON → exit 0/2` function, and the harness is
`tests/lib.sh`. `format.sh` is covered through a fixture `formatMatrix` whose rows
name faked tools. **A change to a guard's logic adds or adjusts a case, covering both the allow
and the block side.**

The suite also self-tests the validator: **every section carries a negative fixture and a silent
control, and a new section or guard lands with its fixture in the same commit.** A check that
silently stops checking is the worst failure for an enforcement tool. Assert on the guard's own
FAIL message, not the exit code: a minimal fixture trips unrelated sections.

What the lockstep sections protect:

- **§2g**: a `skills:` typo fails silently at runtime; the agent guesses.
- **§9**: a name missing from `bash-safety.sh`'s no-git roster **fails open**: unrestricted git.
  Each agent declares `owns-git`; the roster carries a `# crew-roster: no-git` marker in the
  load-bearing `a|b|c)` arm shape; exactly one git owner.
- **§10**: a `crew:` reference in prose that resolves to no agent, command or skill fails late.
- **§11**: `init.md` §1's `- **Slot** (`key`) —` bullets and `.claude/crew.md`'s keys agree both
  ways, paired on the key.
- **§12**: the always-loaded footprint (agent + preloaded skills) is reported; an agent may set
  `loaded-lines-cap` (today `lead`). The cap leaves room, so a small addition does not touch it; at
  the cap, trim back to about 600 by the test in *Prompt design rationale* instead of raising it.
  An unparseable cap or unreadable file fails rather than counting zero.
- **§13**: a plugin-bundled MCP server's tools are `mcp__plugin_<plugin>_<server>__…`, so every
  bare `mcp__<key>` grant needs its plugin form and vice versa, matched by suffix. Tool-scoped
  grants and a bare `mcp__*` are rejected; hosted connectors (`mcp__claude_ai_Figma`) are exempt.
- **§14**: an unquoted YAML scalar with `: ` drops the whole frontmatter, so a skill never
  triggers while reading fine to a human. A `description` may also not open with a YAML character,
  leave a quote open or hold ` #` unquoted. Wrap the value in double quotes.
- **§15**: the skill listing cuts a skill or command description at about 300 characters, so a
  trigger past the cut never reaches the model. The cap is 300 bytes, one-line values only.

**Behavioral verification means running the scenario** from the plugin's
[`VERIFICATION.md`](VERIFICATION.md) and citing the observed result. "Would pass" is
not verification, and neither is "needs a person": most rows run headless (`VERIFICATION.md`,
*Running a row headless*), so run them before asking the maintainer to. Run a row when the
change alters the mechanism it covers: a guard, an agent, command or skill prompt, or a new kind
of route. A change that repeats a pattern a ticked row already proves (one more marker line that
routes to a product skill) needs no run and no new row: name the row it relies on.

## Releasing

One rule holds: **a change under `plugin/` bumps the version.** A tag carries everything merged
since the previous tag, so an unbumped change ships inside the next release, described nowhere.
Only `plugin/` reaches users, so only `plugin/` counts; a comment inside a shipped hook counts
too. Patch for a fix, minor for an addition, major for a break; several in a day is fine.

1. Bump `version` in `plugin/.claude-plugin/plugin.json` and add a matching `CHANGELOG.md` entry
   in the same PR. §2h fails CI unless they agree, and `check-changelog.sh` fails a change under
   `plugin/` without a bump; `tests/release.test.sh` pins it. Board uses the same script.
2. Merge to `main`. `auto-release.yml` sees the version has no `v<version>` tag, and creates the
   tag and GitHub Release with that version's changelog section (`scripts/release-notes.sh`). No
   entry → it skips with a warning. A run that starts late still tags its own commit
   (`scripts/create-release.sh`), but fails if a workflow file has changed on `main` since: its
   token may not tag such a commit. If no later run released that version, create it by hand:
   `gh release create v<version> --target <sha> --latest=false`. Releases up to 11.0.2 are
   tagged `crew/vX.Y.Z`.

**Changelog entries are terse.** One bullet per change under its Keep-a-Changelog heading, one
line, two at most: *what changed*, with the PR as `(#N)`. The why belongs in the PR and commit.
For a skill-fact change, name the skill and the topic ("`seo`: the AI Overviews opt-out
controls"), not the settings, versions or numbers the skill now states. The skill is the one copy.

## Conventions

What a file should be is *What good looks like*; this section is how a change travels.

- Local agent memory (`.claude/agent-memory-local/`) is gitignored. It and an unset plan directory
  resolve inside a **git worktree**, so `git worktree remove` deletes both; only committed content
  outlives it, which is what pointing `planDirectory` at a tracked path is for.
- Keep diffs minimal-scope; list unrelated improvements rather than bundling them.
- **Self-review the diff before every PR and every push to one**, merge and conflict-resolution
  pushes included (a resolution is new code nobody has read). Use the repo rubric
  (`.github/skills/code-review/SKILL.md`; the `crew-review` skill runs it with the checks and two
  cold readers, and verifies each finding) and fix every Blocking and Warning first. Why the
  readers: *How we review code*.
- PR titles follow Conventional Commits, `type(scope): summary`, with `(vX.Y.Z)` when the PR bumps.
  Types: `feat`/`fix`/`chore`/`docs`/`ci`/`refactor`; scope the plugin when the change is
  plugin-specific (`feat(crew): … (v1.9.0)`).
- **PR descriptions have a hard budget**: summary 150 words and 5 bullets at most, whole body
  under 400 words. The body says why, and what a reviewer needs to approve safely. Never a
  self-review, a bugs-found log, a narrative, design alternatives, or pasted output; those go in
  the commit message (not budgeted), the issue, or a review thread. Verification is a result
  ("ran X, all green"), not a transcript. After merging `main` into a branch, refresh the
  description: version ranges go stale.
- **Every review comment gets a reply, then the thread is resolved.** Fixed: name the commit.
  Declining: say why. Duplicate: say which.
- **A correct finding is fixed and pushed now**, whatever its label (nit, low, optional). Never
  defer it to "the next code push": the PR can merge before one comes, and the wrong line ships.
  Decline only a finding that is wrong, and say why.
- A PR that resolves an issue links it with a closing keyword (`Closes #N`).
- One branch and PR per issue, from the latest `main`: `git fetch origin main && git checkout -B
  <branch> origin/main`. A merged PR's branch is deleted; reusing the name leaves a stale tracking
  ref until pruned.
- **Name the branch for what it changes**: `<type>/<issue>-<slug>`, with the Conventional
  Commits type and a slug of three to five words, such as `fix/12-lane-guard-on-windows`. With no
  issue, drop `<issue>-`: `docs/branch-naming`. A generated name such as
  `claude/vigilant-keller-vvje0k` says nothing in the branch list; rename it before you push.
- READMEs, changelogs, PR bodies and issues follow the `writing-style` skill
  (`.github/skills/writing-style/SKILL.md`).

### Open up before you lock down

Fail closed is for **safety**: git, destructive and file-mutating Bash, secrets, pushes. It is not
for division of labour. When a guard cannot know the answer (which agent owns a file in a stack
the crew knows nothing about), open it and let `lead`'s plan or the agent's prompt hold the rule,
rather than add mechanism to refuse. The signs you are locking down the wrong thing: the fix needs
a list that will always miss a case, a parser, a new required slot, or a config shape some real
layout cannot express; or a second review round finds a new edge case of the same mechanism.
Opening up removes code; locking down adds it and still leaks. The worked example is the next
section. Reviewers: an opening documented here is not a fail-open finding.

### Why the crew has no write lanes

A lane is division of labour, so by the rule above it does not fail closed. Until 12.0.0
`lane-guard.sh` checked each write against per-agent globs, then only noted a miss (a block had
stopped right steps whenever a layout escaped the globs). A note the worker repeats in its summary
adds nothing to what `lead` already sees in the diff, and the guard cost 250 lines, a 480-line
suite, two lane-path slots, a roster and a Windows path layer. Each plan step names its files
instead, which is per step rather than per stack, and `lead` compares `git status` with them and
the worker's summary before it commits. Gap: parallel workers share one tree, so the summaries,
not the diff, say which worker wrote a file.

One `Edit`/`Write` is safety, not a lane: `gitdir-guard.sh` refuses a path inside `.git/` for
every `crew:` agent (`lead` keeps `.git/info/exclude`), case-blind. It is a floor like the Bash
guards: it fails open on a broken install (no library, no `jq`), and it does not see the main
session or a project's own agents.

### The Bash guards are floors, not sandboxes

`bash-safety.sh` refuses a few command shapes. The rules below read like enforcement and are
not; several were widened once and reverted, and the hooks point here so it is not tried again.

- **The raw-read rule is a habit redirect**, so it applies to agent sessions only (#249). It
  blocks `cat f` and names `Read`; `grep . f`, `awk`, `tail -n 999999` and `python3 -c` dump the
  same file and are allowed. A missed read costs nothing and a wrong refusal costs a turn, so the
  pattern is one line and any pipe or redirect ends the match. Following bytes through redirects
  needs bash's tokenizer (#226: two regressions in six rounds, reverted).
- **`guard_normalize` flattens newlines, leaving a gap**: `cd sub` + newline + `git status` reads
  as one command and the no-git block misses it. Splitting on newlines refuses ordinary heredocs
  and quoted strings (#226 tried three shapes). Both gaps stay open: the worker's prompt keeps it
  out of git, and closing either takes a tokenizer in its own PR.
- **An audit passes `diff` file names as quoted lines**, not a parsed encoding: the scout
  reads the block as data and has no tool to act on it, so a hostile name can only skew a report.
- **The protected-branch backstop reads the branch where the commit runs**: the payload's `cwd`,
  or the literal directory of `git -C <dir>` / `cd <dir> &&`; other shapes also check the hook's
  own directory, so it is never weaker than before #224 (a full shell walk drew 100+ threads and
  was replaced). Open gap: `CDPATH`.
- **A redirect outside the project is exempt, by allow-list** (#240): the `.git/` guard and
  formatting guard only the checkout, and an out-of-tree build root is where builds write. Only an absolute path
  of plain segments outside `$CLAUDE_PROJECT_DIR` passes; `$`, backticks, globs, `.`, `..`, `//`,
  hidden segments, quotes and an unset project dir all count as inside. Reasoning about what bash
  would expand leaked three rounds running (#264). Open gaps: a symlink outside the project that
  points into it, and a main checkout written from a worktree session.
- **The write scan reads heredoc bodies too**, so HTML or prose in one (`<h3>`, "apply the
  patch") is refused as a write. Write the text with `Write` to a scratch path and pass the file
  instead (`--description @file`). A heredoc reader drew a bypass in each of two review rounds
  and was dropped (#295).
- **The token rule refuses three spellings** that print a raw access token: `az account
  get-access-token`, `Get-AzAccessToken` and `gh auth token`, for every session. Endpoint
  security reports the first as token theft, and a printed token lands in the transcript. It
  matches inside quotes, so `powershell -Command "…"` is caught, and so is a quoted mention of
  the full command (write that text with `Write`). Open gaps: another casing of the cmdlet,
  `gh auth status --show-token`, an SDK call, and a script file. `az rest`, `gh api` and an MCP
  server keep the token inside the tool.
- **`appinsights.sh` keeps the token out of the transcript, not the secret**: any Bash call
  can read the `CREW_APPINSIGHTS_*` variables (`env`, `printenv`). The same holds for `factory.sh`
  and `CREW_FACTORY_KEY`.
- **The watch rule reads the quote-masked command** (#364): it prevents a hang, not a leak, so a
  quoted mention (`echo "…; npm run dev …"`, a `grep` pattern) is data and passes. Open gap, as
  before: a wrapper such as `bash -c "npm run dev"`. Help on a refused command (`codegen --help`,
  `dotnet watch --help`) stays refused; ask the top-level CLI (`npx playwright help codegen`).
- **`rm -rf` refuses every target starting with `/`, `~` or `*`**, build dirs included. A
  whole-token match let `/*/` and `/tmp/../*` through (#264). Out-of-tree cleanup is `rm -r`.
- **The force-push rules read any `git push` text, not a command position, and parse no push
  arguments.** So `printf %s git push -f …` is refused, and since #425 a `+` word after `git push`
  counts as a `+refspec` force push: `git push origin +main` and a push option value starting
  with `+` (`-o +ci.skip`) are refused. The check reads the quote-masked command, so
  `-o "note +1"` passes; open gap: a quoted refspec (`"+main"`) passes too. Placing arguments by
  position needs a parser, which this floor avoids; write a printed or `+`-valued command with
  `Write`.
- **The `git mv` carve-out reads line starts because it is an allowance**: a false separator can
  only wave through a `git mv` inside a string, never refuse anything. The floor decides *what* a
  `git mv` is, not *whose*: it lets any agent run a plain one. `bash-safety.sh`'s no-git roster
  lets a worker run only a `git mv` alone in the command with relative paths (no `-C`, `cd` or
  `..`), so the rename stays in the tree it was dispatched to (#249, #263). Open gap: a cwd a
  worker moved with an earlier `cd` call is not checked.
- **A plain `cp` passes for every agent**, because `Write` cannot carry a binary asset (a font,
  a brand image). The whole command must be one `cp [-npv] <source>... <dest>`: no quoting,
  expansion, glob or `#` comment; a relative destination with no `..`; and no operand with a
  `.git` segment, since a copy into a directory keeps the source's name. A source may be
  anywhere else: reading is not what the floor guards. The copy skips the formatter; the
  review gate's lint covers it. Open gaps, as for `git mv`: a cwd moved by an earlier `cd`, and a
  destination that is a symlink.

### Init is the only detector

A value that is a property of the project and that a human can confirm once (the stack, the
tools, the paths, the commands) is a slot in `.claude/crew.md`, proposed by `/crew:init` from the
stack skills' *Crew config* sections and confirmed by the user. Hooks and `lead` read slots;
none of them detects, and a missing slot is a stop naming `/crew:init`, never a guess. Until
7.0.0, `lead`, the lane guard and `format.sh` each detected too: duplicated markers, misses that
failed open, and agent memory as a second config store. A rule of behavior (who owns git, which
commands hang) stays in the crew; the Bash guards' command lists are
floors, not project knowledge.

### Why `format.sh` runs a matrix and detects nothing

Which formatter a project uses is a property of the project, so `/crew:init` proposes
`formatMatrix` rows from the stack skills, the user confirms them, and the hook only runs them.
Per-edit detection (340 lines and two awk parsers until 6.0.0) is gone. Consequences:

- **No fallback.** A missing slot, `none` or `unset` means per-edit formatting is off and the
  lint gate catches the result. A detection fallback would keep the 340 lines.
- **Staleness has two signals, neither a scan.** A tool that is gone exits 127, which the hook
  reports with a `/crew:init` nudge the worker hands back; a config that is new fails the lint
  gate on formatting alone, which `review-gate` reports as a stale matrix. `lead` never
  walks the tree for formatter configs: that list belongs in `init.md` only.
- **A row is a command string run from a committed file on every edit.** The same trust posture
  as the gate's test command slot (`plugin/scripts/gate.sh` runs one with `bash -c` too).
- **Accepted gaps.** Rows are inclusive, so a path black would exclude needs no row rather than a
  row that reformats it; a Rust edition is a row per crate, so a workspace mixing editions
  without crate rows formats on the default; only a standalone tool exits 127, so a wrapper
  whose subcommand is gone (`dotnet csharpier`) reads as a failure and the lint gate carries
  the stale-matrix report; a directory is single-quoted when it holds a space, and one holding
  a quote has no row.

## Recurring review findings

Patterns that showed up more than once in review on this repo. Apply them up front:

- **Verify before filing a "nothing enforces this" issue.** Grep the implementation and this file
  first; a drift-guard issue was filed against a check the validator already had.
- **Anchor a delimiter split on the trusted field.** Splitting on the first occurrence is safe
  only when the field before it is a small controlled value that cannot contain the delimiter;
  put untrusted text last, or split from the end.
- **A new conditional in a multi-mode flow is spelled out for every mode**, not only the default.
