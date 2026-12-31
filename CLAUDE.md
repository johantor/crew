# crew — Claude Code notes

This repository is the `crew` Claude Code plugin: orchestrated agents, commands, hooks, and
skills. **The plugin is `plugin/`** — there is no application code to build or ship. The
`johantor` marketplace lives in [johantor/plugins](https://github.com/johantor/plugins).

**Start with [AGENTS.md](AGENTS.md)** — the contributor guide (repository layout, how the
crew works, reviewing, validating, releasing, and conventions). It is tool-neutral and the
single source of truth for working in this repo.

The code map (schemas, file inventories, validator gotchas) is the second half of this file,
from *Map* on — start there instead of re-exploring. **Keep it accurate: a PR that changes
anything stated here updates this file in the same commit.**

## Communication style

Speak to the operator as crew's own [`operator-voice`](plugin/skills/operator-voice/SKILL.md)
skill says. Read it before your first reply. It applies to what you say to the operator, not to
what you write into the repository — files, docs, and commit messages keep the repo's own voice.

## Engineering rules

Every change here follows
[`engineering-principles`](plugin/skills/engineering-principles/SKILL.md) and the standard in
`AGENTS.md`, *What good looks like*. Read both before you write, and re-read each file you
touched, whole, against them before you finish. Before you open a PR or push
to one, run the `crew-review` skill on the diff and fix its Blocking and Warning findings first
(`AGENTS.md`, *Conventions*).

## Brevity

- **Replies**: the result first, then what the operator must decide. No recap of work they saw,
  no option you will not take. Under 150 words unless the operator asks for more.
- **Code comments**: explain *why*, in one or two lines. A longer rationale lives once, in
  `AGENTS.md`, and the comment points there. Never the same rationale in several files.
- **Docs and PR bodies**: facts, not history. Before you add a paragraph, cut one.
- **Fixes**: prefer removing code to adding a parser, and opening a rule to locking it down
  (AGENTS.md, *Open up before you lock down*). If a second review round finds new edge
  cases of the mechanism you already patched, stop fixing instances and ask the operator: redesign,
  or accept the gap and document it in AGENTS.md. (#224 went 100+ threads without this.)

## Where the rules live

The rules live once, in [AGENTS.md](AGENTS.md). Read the section before you touch its area:

- **Validating** (every `run:` step in `.github/workflows/validate.yml`, the `§N` section map,
  staging new skill files): *Validating changes*.
- **Hooks and shell** (portability, no fork per pattern, the open gaps): *What good looks like*
  and *The Bash guards are floors, not sandboxes*.
- **Agents and prompts** (frontmatter, MCP pairs, footprint cap): *Validating changes* and
  *Prompt design rationale*.
- **Release** (bump by default, changelog bullets): *Releasing*.

## Reading and editing files

Reads and writes in this repository go through the `Read`, `Edit` and `Write` tools, not
through the shell. A guard hook enforces it (start a session here with
`claude --plugin-dir plugin`, which loads the crew hooks), so the glance-level habit fails
here:

- **Reading a file**: use `Read`. A bare `cat <file>` is refused in agent sessions — a shell
  read reaches no `PreToolUse(Read)` hook, so the size bound in `read-guard.sh` never applies
  to it. Bounded shell reads stay available and are the right tool for a slice: `head`,
  `sed -n '10,40p'`, `grep`, `jq`, and any `cat` whose output is piped into a filter.
- **Changing a file**: use `Edit` or `Write`. An in-place `sed`/`perl`, a `tee`, a `cp`/`mv`,
  or a redirect into the checkout is refused in agent sessions, because such a write reaches
  no `PreToolUse(Edit|Write)` hook and would skip both the `.git/` guard and the formatter.
  Scratch output under `/tmp`, and an unquoted absolute path outside the project, is exempt,
  and so is a plain `cp` into a relative path outside `.git/` (a binary asset `Write` cannot carry).

Both rules close the same gap: a shell that edges around the tool the hooks are wired to.
The refusal message names the tool to use instead, so a blocked command has a one-step fix.

The rest of this file describes how the orchestration works. It stays in the project-root
CLAUDE.md because its reader is anything that reads `CLAUDE.md` to understand this repo —
including auto mode's permission classifier, which otherwise has only a dispatch label to judge a
worker delegation by. The crew's **configuration** is not here: it lives in
[.claude/crew.md](.claude/crew.md), one frontmatter key per slot, written and reconciled by
`/crew:init`.

## Crew orchestration

Development in this repo is orchestrated: `lead` plans the work and delegates each step to a
worker subagent (`backend`, `frontend`, `unit-tests`, `e2e`, `visual-review`, `generalist`, `incident-triage`, `debt-scout`,
`analyst`, `architect`, `designer`, `copywriter`, `security-review`, `web-review`). Dispatching a
worker is ordinary in-repo development — the worker reads files in this working tree, an
implementer edits them (`visual-review`, `incident-triage`, `debt-scout`, `analyst`, `architect`,
`security-review` and `web-review` carry no edit tool), and each returns
a summary. It is not remote execution, and it sends nothing outside the repository.

The crew's guard hooks bound what a worker can do: only `lead` touches git in the crew (an agent
outside it that `lead` launches is told to run none), no agent commits on
the base branch, no agent writes inside `.git/`, `lead` checks each worker's changed files
against its plan step, file-mutating Bash is refused so a write cannot skip the Edit/Write hooks,
and destructive shell commands are refused. Nothing leaves the machine on its own: `/crew:pr` pushes
and opens the pull request, `/crew:send` sends a plan to the user's own factory, and the user invokes both.

## Map

Paths in *Map* are relative to `plugin/`, the directory users install.

- `agents/` — auto-discovered, not in the manifest.
  - `lead`: orchestrator, `model: opus`, sole git owner. No `tools:` list: it inherits every
    tool and MCP server of the session, minus `disallowedTools: NotebookEdit`; it may dispatch
    any agent, and `dispatch-scope.sh` warns it about one outside the crew and the Bash-free
    built-ins. `ExitPlanMode` and
    `AskUserQuestion` only work as the main thread of `claude --agent crew:lead`. Workers get no
    web tools.
  - Workers: `backend` (the stack's core: in a CLI or script pack, the commands and I/O),
    `frontend` (client-facing layer), `unit-tests`, `e2e`, `visual-review` (no Bash; measures
    computed styles through the browser MCP; `Skill` to load `figma`), `generalist` (express path), `incident-triage`
    (post-merge; no Write/Edit/Bash, history via the git-host MCP), `debt-scout` (no
    Write/Edit/Bash — `Grep`/`Glob` only, so `lead` hands it `diff` and `outdated`
    results as data, per `debt-lane`). Before the plan, read-only: `analyst` (requirements, acceptance criteria,
    content needs, tracking plan) and `architect` (`model: opus`; content models, Graph
    schemas, catalogs, integrations). Lane workers with no Bash: `designer` (tokens and specs,
    Figma MCP) and `copywriter` (copy and resource files). Review gates, read-only, dispatched
    by `/crew:review` step 3: `security-review` and `web-review`; only `web-review` has browser MCPs.
- `commands/` — namespaced `crew:*` when installed.
  - `init` writes `.claude/crew.md`, one frontmatter key per slot, the only config location;
    §4 asks on bootstrap whether to commit it or git-exclude it via `info/exclude` (Local also
    moves the `CLAUDE.md` part to an excluded `CLAUDE.local.md`).
    Its §1 slot keys are validator §11's source of truth (the `- **Slot** (`key`) —` bullet
    shape is what §11 parses); §2 takes each backend's commands from its `backend-<stack>`
    skill's *Crew config* section; §3 owns what may go in `CLAUDE.md` (auto mode's classifier
    reads only that file); §5 writes and reconciles; §6 reports MCP namespaces.
  - `feature`, `review` (GO/NO-GO gate; dispatches `security-review`, `web-review` and
    `visual-review`; reads the branch's plan and warns on an `acceptance:` line with no proof in
    `evidence:`, #345), `pr` (the only push/PR path).
  - `send`: run by the user, in its own session, no agent. Sends a plan with only `pending` steps to
    a factory site through `scripts/factory.sh`, behind `AskUserQuestion` (headless sends nothing),
    and adds `sent:` to the plan's header, so `lead` does not build it here too (#511).
  - `feature` launches `lead`, except from a `--agent crew:lead`
    session, where `lead` runs the flow in place (#350). A launched `lead` with no `Agent` tool
    returns `no-agent-tool`, and the command then reads `lead.md` and runs it in place (#349).
  - Debt, audit, PR feedback and loop mode have no command: `lead` routes them from chat
    (`debt-lane`, its *Address review feedback* section, `loop-engineering`). A skill must not
    share a command's name: a command is also listed as a skill, so `lead` would load the
    command and relaunch itself.
  - `triage`: resolves a bare work-item reference first (any tracker MCP in the session, else
    the tracker's CLI), and on an Azure DevOps remote a `deploy-pipeline=`'s runs, environment
    records and the commits between them (`az`, `git log`), and an `app-insights=` app's
    exceptions and failed requests for the incident window (`scripts/appinsights.sh`); hands
    them to `incident-triage` as data, as `debt-lane` does for the scout; returns `git show`
    output when the agent ends with `diffs-wanted:` (by `SendMessage` with the steer token);
    then relays the report. Its one write: when it resolved a `work-item:`, it offers to post
    the finding as a comment there, behind `AskUserQuestion` (headless posts nothing), and a
    re-run updates its own `crew:triage finding` comment (#186).
    `lead` follows the same section by `${CLAUDE_PLUGIN_ROOT}`.
  - `reflect`: run by the user after a run, in its own session, no agent. Reads the plan file and
    `lead`'s notes as data and proposes each lasting lesson as an edit to the project's
    `CLAUDE.md` (`CLAUDE.local.md` under Local; held to `init` §3's bar) or `.claude/crew.md`,
    or as a lint rule, test or hook when one could enforce it (#419), behind `AskUserQuestion`;
    a lesson about a crew skill, agent or command becomes a drafted `johantor/crew` issue, never
    an edit under the plugin's install path (#418). It also proposes removing a `CLAUDE.md` or
    `CLAUDE.local.md` rule that a check already enforces or the tree shows is wrong (#514); headless applies
    nothing (#417).
  - `prune-memory`: run by the user, in its own session, no agent. Flags each `lead` note whose
    file or `crew.md` key is gone, or that a later note contradicts, and asks keep, remove or
    update for each; the only path that deletes a note; `lead` only withholds the older of two contradicting notes (#481).
- `skills/` — `<name>/SKILL.md`, frontmatter `name:` + `description:` only (the description
  carries the triggers, within validator §15's cap). This map says who loads a skill and when,
  never what it says: the skill is the one copy. A skill that states facts about an external
  tool, standard or product ends with `## Sources`: URLs of primary pages only, in the page's
  Markdown form (`<page>.md`) where the site serves one. Re-check a skill's sources when you
  touch it. A skill that holds only crew's own rules has none.
  - `lead`'s preloads: `context-discipline`, `loop-engineering`, `operator-voice` and
    `review-gate`, which `/crew:review` loads too, since a standalone run never sees `lead.md`.
    `operator-voice` is also loaded by every command that talks to the user (`init`, `review`,
    `pr`, `send`, `triage`, `reflect`, `prune-memory`) and named by `how` and `why`. It also holds the one test for whether a run is headless and
    whether anyone can be asked; every other prompt points there, so change it only there.
  - `headless-run`: loaded by `lead` when the prompt has a line `headless: on`. It holds the
    unattended rules, which win over `lead.md`, and loads `run-result`; with a `proof-dir:` line it
    also saves proof files for the pull request, screenshots through `visual-review`'s
    `mode: capture` (#510).
  - `run-result`: loaded by `lead` when the prompt has a line `result: json`, or by `headless-run`. It holds the
    `crew-result:` last line and its schema, which README's *Headless runs* shows to script authors.
    Change both together (#509).
  - Debt lane, loaded on demand by `lead`: `debt-lane`, which loads `debt-taxonomy` and the
    detected stack's `debt-taxonomy-dotnet`/`-typescript`. `debt-scout` loads the taxonomy skills
    too; the audit's dispatch lives in `debt-lane`, its flow in the scout's own prompt.
  - Also: `engineering-principles` (the code rules `/crew:review` grades a user's project
    against, with the project's `REVIEW.md` and `CLAUDE.md` rules and, on a backend change,
    the `backend-<stack>` skill's *Design judgment* section on top; this repo's own
    review rubric is `.github/skills/code-review`), and the preloads
    `worker-contract` (the five workers with a shell: `backend`, `frontend`, `unit-tests`, `e2e`,
    `generalist`; a rule they share lives there, so a prompt or a stack skill states only its
    own), `code-comments` (the same five),
    `mid-run-direction` (every worker, not `lead`), `test-design` (`unit-tests`, `e2e`) and
    `design-tokens` (`visual-review`, `designer`). `seo`, `accessibility` and `web-performance`
    are preloaded by `web-review` (`copywriter` takes the first two) and loaded on demand by
    `frontend`, `backend` and `designer`. `figma` is loaded on demand by `visual-review`,
    `designer` and `frontend` when a delegation names a Figma node. `in-your-own-words`, `how` and
    `why` are no agent's preload: their descriptions trigger them in any session.
  - Loaded once resolved: frontend mode, stack and test-tool skills. `frontend-razor` holds the
    `.cshtml` rules for both halves of a view: `frontend-server-rendered` names it for the
    markup, `backend-dotnet` for the server side, and the CMS skills point their view rules
    there instead of repeating them. `frontend-nextjs` names `frontend-react` for the React
    rules, so a Next.js worker loads both. Backends `backend-dotnet`
    (+ the `optimizely-<product>` skills), `-node`, `-python` (Opal tools), `-shell`, each paired
    with a `tests-*` skill. Any other language is `backendStack: other`, best effort: no crew
    skill, the project's own via `backendSkill`. `frontendStack: other` (Vue, Svelte, …) is the
    same with `frontendSkill`; the mode skill still loads, and a TUI stays unsupported
    (`frontend-headless` is web-only).
    `frontendStack: none` is a stated absence: `lead` skips frontend, e2e and unit-tool
    resolution and dispatches only `backend`/`unit-tests`. That gate sits above the resolution table.
  - Optimizely: one `optimizely-<product>` skill per product, sections in order **Detect**
    (markers and neighbour skills), the product's own patterns, **Security**, **Testing**,
    **Deploy and verify**, **Sources** (the docs URL). Each product skill stands alone, so one
    load covers it; a migration between versions is its own skill (`optimizely-cms-upgrade`), a
    move off a product stays in that product's skill (`optimizely-search-navigation` → Graph). Facts
    come from docs.optimizely.com. Any page there reads as Markdown with `.md` added to its
    URL; `https://docs.optimizely.com/llms.txt` indexes every page but is about 1.3 MB, so grep
    it, do not read it whole. A skill's `## Sources` lists the `.md` URL. Name a neighbour skill
    only once it ships; a missing skill makes the `Skill` call fail.
    A non-.NET worker loads `optimizely-graph`, `optimizely-cms-saas`, `optimizely-odp`,
    `optimizely-experimentation`, `optimizely-ocp` and (Spire) `optimizely-commerce-configured`:
    `frontend-headless` names the markers of the first four, `backend-node` those of Graph, ODP,
    Experimentation and OCP, `frontend-server-rendered` the ODP and Experimentation tags, and the
    worker greps for them itself. Opal (renamed Mark; skill and package names keep `opal`) is one concepts skill (`optimizely-opal`) plus one skill per tools SDK
    (`optimizely-opal-tools-dotnet`, `-node`, `-python`); each backend stack skill names its
    SDK's package and both get loaded; a tool written without an SDK loads the concepts skill
    alone. Commerce is two skills, since the products are different codebases:
    `optimizely-commerce-customized` (Commerce Connect, `EPiServer.Commerce*`) and
    `optimizely-commerce-configured` (`Insite.*`, plus Spire, which `frontend-react` routes).
    `optimizely-experimentation` is named by the .NET, Node and Python backends and the React,
    Next.js, headless and server-rendered frontend skills; `optimizely-ocp`
    by `backend-node`, `optimizely-odp` and `optimizely-opal`. `azure-application-insights` is
    named by `backend-dotnet` (its markers, or a logging or telemetry task on a DXP site) and by
    `frontend-headless` (a SPA on DXP).
- `hooks/` — wired in `hooks/hooks.json`, the one copy; in this repo they load through
  `claude --plugin-dir plugin`. `bash-safety` fails closed; `gitdir-guard`, `read-guard`,
  `format`, `dispatch-denied`, `plan-guard` and `dispatch-scope` fail open.
  - `bash-safety.sh`: token-printing CLI calls refused for every session (`az account
    get-access-token`, `Get-AzAccessToken`, `gh auth token`; AGENTS.md has the gaps);
    workers run no git but a plain `git mv`; protected-branch commit backstop (reads the
    payload's `cwd`, not the hook's directory; AGENTS.md has the shapes); watch/dev
    commands refused; file-mutating Bash refused for agent sessions (in-place
    `sed`/`perl`/`ruby`/`awk`, `tee`, `patch`, `cp`/`mv`, a redirect to a non-exempt sink; #192).
    Exempt sinks include an unquoted absolute path outside `$CLAUDE_PROJECT_DIR` (#240).
    One carve-out: a plain `git mv`, for any agent, matched on the raw command so a later line
    counts; `-f`/`--force` stays refused. The no-git arm lets a worker run only what
    `guard_is_plain_git_mv` accepts: one `git mv` alone in the command, relative paths, no
    `-C`/`cd`/`..`. Second carve-out: `guard_is_plain_cp`, one `cp [-npv]` alone in the command,
    no quoting, expansion or comment, a relative destination with no `..`, no `.git` operand.
    Raw reads (`cat f`) are refused for agent sessions: a habit redirect, not a boundary.
    Pagers and `tail -f` are refused for every session, since they never end.
    An unexpected exit (not 0 or 2) becomes a block through an `EXIT` trap.
  - `read-guard.sh`: raw reads over 64 KiB; an explicit `limit` ≤ 2000 lines passes, and so does an
    image or a PDF, matched by extension.
  - `gitdir-guard.sh`: exit 2 for an Edit/Write inside `.git/` by any `crew:` agent, case-blind,
    path through `guard_posix_path` first (`lead` keeps `.git/info/exclude`, which `/crew:init`
    writes). The only Edit/Write refusal: the crew has no write lanes (AGENTS.md, "Why the crew
    has no write lanes").
  - Roster shape: `# crew-roster: no-git` then an `a|b|c)` arm in `bash-safety.sh`; §9 keeps it
    in lockstep with `owns-git` frontmatter.
  - `format.sh`: a runner over the `formatMatrix` block (`config_block`), no detection. Every
    row `<dir> <extensions> <command>` matching the edited file runs in order from `<dir>` via
    `bash -c`, `{file}` single-quoted and relative to `<dir>` (a Windows path is matched in `/`
    form, its `$PWD` prefix without case), under `CREW_FORMAT_TIMEOUT`
    (default 20s, unbounded without `timeout`/`gtimeout`). Exit 127 reports the tool as gone
    with a `/crew:init` nudge, returned as PostToolUse `additionalContext` on stdout since
    stderr at exit 0 never reaches the model; no matrix, `none` or `unset` is silent. Single-file formatters
    only; whole-project ones belong to the review gate (AGENTS.md, "Why `format.sh` runs a
    matrix and detects nothing").
  - `dispatch-denied.sh` (`PermissionDenied`, `Agent|Task`): attempt 1 emits `retry: true`,
    later ones only a `systemMessage`. The JSON is the decision. Counter under
    `CREW_DISPATCH_DENIED_DIR`; a path that cannot count takes the no-retry branch. Gates on the
    `crew:` namespace, not a roster.
  - `plan-guard.sh` (`PreToolUse`, `Agent|Task`): in plan mode, refuses a `crew:<worker>` whose
    frontmatter grants `Edit`/`Write`/`NotebookEdit`; `owns-git: true` passes. Reads both
    `tools:` shapes; `CREW_AGENTS_DIR` is the test override.
  - `dispatch-scope.sh` (`PreToolUse`, `Agent|Task`): for `agent_type` `crew:lead` only, never
    refuses. A `subagent_type` other than `crew:<name>`, `Explore`, `Plan`, `claude-code-guide`,
    `web-fetch` or `statusline-setup` (none means `general-purpose`; the match is by name, not
    tools) gets `additionalContext` with no `permissionDecision`: prefer a crew worker, else
    brief it to run no git and check HEAD and its diff. The test asserts that stdout JSON.
  - `lib/guard-lib.sh`: payload plumbing, `guard_agent_type` (only a `crew:<name>` agent
    reaches the bare rosters; any other agent, a project's own bare `backend` included, becomes
    `ext:<name>`, still an agent session), `guard_normalize`, `guard_is_windows`, `guard_posix_path`,
    `GUARD_RE_*`, the `guard_block_*` helpers, quote masking, protected branches, read-guard
    limits, crew config (`guard_config_load`, `config_block`), state files.
- `scripts/gate.sh` — the review-gate runner: `start <id> '<cmd>' [nocache]`, `poll <id>`, `stop <id>`,
  state in `/tmp/crew-gate-<id>/`. A green log is cached under `/tmp/crew-gate-cache`
  (`CREW_GATE_CACHE_DIR`; the tests point it at a fixture) by tree hash, physical directory
  and command, never in a repo with a gitlink or from a directory others can write; a hit
  writes `log` and `exit` 0 and no `pid`. `/crew:review` and `lead` name it by
  `${CLAUDE_PLUGIN_ROOT}`, which Claude Code substitutes in command and agent bodies.
- `scripts/site.sh` — the site runner, run only by `lead` and `/crew:review`: `start`, `status`,
  `stop`, no command argument. It reads `runCommand` and `runUrl` from `.claude/crew.md` in the
  current directory, starts the command in its own process group, waits (`CREW_SITE_WAIT`,
  default 540s) until the URL answers, and kills it after `CREW_SITE_TTL` (default 3600s).
  State in `/tmp/crew-site-<cksum of the checkout path>/`. A URL that answers without a start
  here is `external` and never stopped. The watch guard is unchanged: workers start no site.
- `scripts/appinsights.sh <application-id> <from> <to>` — reads a DXP site's Application
  Insights: the top exceptions and the failed requests in the window, 20 rows each, as TSV
  under a `## <query>` heading. Credentials from `CREW_APPINSIGHTS_TENANT_ID`, `_CLIENT_ID`,
  `_CLIENT_SECRET`; the secret and token reach `curl` on stdin, never argv or stdout. Exit 2
  bad argument (nothing sent), 3 not configured, 4 token request, 5 query, each naming the HTTP
  status only. Run by `/crew:triage` on `app-insights=`.
- `scripts/factory.sh repo <address> [<name>] | send <repo> <plan> <task> [<work item>]` — the factory site's
  client, run by `/crew:send`. `CREW_FACTORY_URL` and `_KEY`; the key reaches `curl` on stdin. The
  site lists names only, so `repo` reads address, base branch and tracker from
  `${FACTORY_HOME:-~/.factory}/repos/*/factory.yml`, and only for a localhost site. Exit 2 bad argument, 3 not configured, 4 no answer or key refused,
  5 no single match, 6 plan refused, with the site's reason.
- `tests/` — a guard is `stdin JSON → exit 0/2`: assert allow/block plus a stderr substring.
  Exceptions: `format` asserts its stderr
  report through fake tools, `dispatch-denied` asserts its stdout JSON with `jq`,
  `plan-guard` uses real agents, then fixtures via `CREW_AGENTS_DIR`, `gate` runs the script, and
  `site`, `appinsights` and `factory` run their scripts on a fake `curl`. Every validator section has
  a negative fixture and a silent control (assert on the FAIL message).
  `release.test.sh` builds real git history.

## Schemas & conventions

- Durable run state: `<plan-dir>/plan-<feature>.md`, schema in `agents/lead.md`
  §"The plan file is durable state" — header `feature:`/`base-branch:`/`feature-branch:`, plus
  `work-item:` when the task names a ticket (verbatim; on a GitHub PR, `/crew:pr` closes a GitHub
  issue from it), `hold: on` when the user asked for no commits (steps go `done` with `held`
  for the SHA; `/crew:pr` stops), `sent:` once `/crew:send` sent it, `run:` `headless` or `attended` (always there, and once
  `headless` it stays so; `/crew:feature` passes it to the `lead` it launches) + loop fields (`loop:`, `exit-conditions:`, `gate:`);
  steps carry `id:`/`status:`/`depends-on:`/`acceptance:`/`mechanism:`/`worker:`/`attempts:`/
  `usage:`/`evidence:`/`decided:`, plus `agent-id:` while in flight (cleared when the step leaves `in-progress`). The `steer-token:`
  **never** lands in the plan file, since a plan dir can be committed; a resumed run
  re-dispatches instead of steering orphans.
- Loop mode: generic contract in the shared `loop-engineering` skill; crew bindings (gate GO
  success, second-NO-GO cap, `/crew:pr`, generalist no-op) in `agents/lead.md` §"Loop-mode
  bindings". There is no outer loop across runs: a run past `maxTurns` resumes from the plan
  file when the user asks again.
- Every crew agent carries `owns-git` before `skills:` (§9); exactly one (`lead`) owns git.
- A worker reports a choice the plan left open in a `decided:` line (`worker-contract` holds the
  bar; `designer` and `copywriter` point to it). `lead` records it in the plan and lists it
  in the run summary; after a `run: headless` run, `/crew:pr` posts it as a PR comment (#513).
- `memory: local` only on `lead`: a worker hands back a `learned:` line (`worker-contract`,
  and the `designer`/`copywriter` summaries), and `lead` saves it and passes what applies.
- `omitClaudeMd: true` only on `incident-triage` and `visual-review` (read-only, fully briefed). Never on an
  implementer: the project's `CLAUDE.md` holds its conventions. Not on `debt-scout` either: the
  project's `CLAUDE.md` may carry the debt policy section it has to honor.
- `lead` has a `loaded-lines-cap` (AGENTS.md, §12). Skills it loads on demand (`debt-lane`, `headless-run`,
  `run-result`) do not count.

## Gotchas

- `incident-triage`'s "no mutating MCP tool" rule is prose, not a mechanism (§13 forces whole-server
  grants). Don't describe it as enforced.
