# crew

[![release](https://img.shields.io/github/v/release/johantor/crew)](https://github.com/johantor/crew/releases)
[![Validate](https://github.com/johantor/crew/actions/workflows/validate.yml/badge.svg)](https://github.com/johantor/crew/actions/workflows/validate.yml)
[![License: Apache-2.0](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)

**Ship Optimizely features like a team, not a single agent.** crew is a
[Claude Code](https://code.claude.com/docs/en/overview) plugin: a `lead` agent plans the work
and delegates each step to specialists that know the CMS they work in, behind hook-enforced
guardrails and one review gate. It also pays down tech debt, one verified fix at a time.

```bash
claude plugin marketplace add johantor/plugins
claude plugin install crew@johantor
```

…or in the UI, from `/plugin > Discover` in Claude Code. crew is part of the
[`johantor`](https://github.com/johantor/plugins) marketplace. A cloud session (Claude Code on
the web, or a cloud session from the desktop app) ignores marketplaces a repo declares: add
crew to your account at [claude.ai/customize/plugins](https://claude.ai/customize/plugins).

Installed from `johantor/crew` before? That source is gone: run `claude plugin marketplace remove
johantor`, then the two commands above.

<!-- Illustration source: docs/solo-vs-crew.svg (edit the SVG, then re-export the PNG). -->
![A solo agent juggling every concern, versus the crew: planned lanes, a review gate, then a PR](docs/solo-vs-crew.png)

Site: <https://johantor.github.io/crew/> · Marketplace: <https://johantor.github.io/plugins/>

## Built for Optimizely

One skill per product. The `backend` specialist reads your `EPiServer.CMS` version and loads the
matching skill.

| Skill | Covers |
|---|---|
| `optimizely-cms12` | CMS 12 (ASP.NET Core, PaaS/DXP) |
| `optimizely-cms13` | CMS 13 (.NET 10): applications, Graph, Visual Builder |
| `optimizely-cms-upgrade` | The 12 → 13 upgrade |
| `optimizely-graph` | Graph: sync, schemas, keys, querying from .NET and headless front ends |
| `optimizely-cms-saas` | SaaS CMS: content types in code, Visual Builder, live preview |
| `optimizely-search-navigation` | Search & Navigation (Find) on CMS 12, and the move to Graph |
| `optimizely-odp` | Data Platform: events, profiles, real-time audiences |
| `optimizely-opal` (+ `-tools-dotnet` / `-node` / `-python`) | Mark (formerly Opal) custom tools, one skill per SDK |
| `optimizely-commerce-customized` | Customized Commerce: catalog, markets, pricing, orders, promotions, payments |
| `optimizely-commerce-configured` | Configured Commerce: handlers, pipelines, Spire, integration jobs |
| `optimizely-experimentation` | Feature and Web Experimentation: flags, SDKs, the snippet, flicker, cleanup |
| `optimizely-ocp` | Connect Platform apps: functions, jobs, lifecycle, settings, the CLI |

Stacks: .NET, Node, Python and shell on the backend; React and Next.js on the front end. Any
other stack runs best effort with your project's own skill.

## Why a crew

- **A plan you approve first.** One gate to catch a misread task before a branch, a commit, or
  worker time is spent.
- **Specialists, not one generalist.** Backend, the client-facing layer, unit tests, e2e, and
  design conformance each go to an agent scoped to that work, with only the tools it needs.
- **Guardrails in code, not prose.** `PreToolUse` hooks block workers from `git`. File edits
  are not fenced: each plan step names its files, and `lead` checks every changed file before
  it commits.
- **A gate that can say no.** `/crew:review` returns GO / NO-GO across code, security, design,
  build, test, and lint; `/crew:pr` refuses to push until it's GO, and nothing leaves the
  machine until you say so.

## What it costs you

- **A crew run is slower than one agent** and spends more tokens. The express lane covers small
  tasks, but if your whole workload is one-line fixes, you don't need crew.
- **The checkpoint is a real stop.** `lead` waits for your go-ahead before it branches or
  delegates.
- **`/crew:init` is not optional.** It is the only place the crew learns what the project is,
  and `lead` stops while a slot it needs is `unset`.
- **Nothing ships on its own.** No push, no PR, not even in loop mode.

## Quick start

**A dedicated orchestration session** is the recommended path. The session *is* `lead`:
describe the feature, paste a ticket, ask for a review.

```bash
claude --agent crew:lead
```

**Or from a normal session**, when you want the crew on tap without it taking over:

```
/crew:init                 # once per project: detect and record build/test/lint/format config
/crew:feature <task>       # plan, delegate, build, then stop at the gate
/crew:debt <pointer>       # fix one known debt item in gated, verified batches
```

You need Claude Code with plugin support (CLI, desktop, or IDE extension) and a git repository:
crew branches and commits its work.

## Permission mode

**Run the crew in `acceptEdits`** (Shift+Tab), not `auto`. Auto mode drops `Agent` allow rules,
so every worker dispatch goes to its model classifier, and two identical dispatches can get
different answers (`Blocked by classifier`) mid-run. Auto mode is the default for new sessions
on Pro, Max and Team plans, so a fresh install lands there unless you switch. The crew's own
guards apply in every mode.

<details>
<summary>Staying in auto mode anyway</summary>

- `/crew:init` writes a `## Crew orchestration` section into `CLAUDE.md`, which the classifier
  reads, so it judges a dispatch by a description, not a bare label. In Local mode the section
  goes to `CLAUDE.local.md` instead.
- Describe your project in `autoMode.environment` in `~/.claude/settings.json`, keeping the
  `"$defaults"` entry. The classifier ignores `autoMode` in project settings.
- A denied dispatch retries once (the `dispatch-denied` hook), then stops and prints these
  options. `/permissions` › Recently denied › `r` reissues one by hand.

**Headless gates** (`claude -p`, CI, a background dispatch) need the gate runner allowed by its
installed absolute path: `Bash(bash "/abs/path/to/crew/scripts/gate.sh":*)`. This is as wide as
allowing all Bash, since `start` runs any command it is given. The site runner's rule,
`Bash(bash "/abs/path/to/crew/scripts/site.sh":*)`, is narrow: it runs only `runCommand` from
`.claude/crew.md`. A passed gate is cached in `/tmp/crew-gate-cache` by working tree; clear it
after a toolchain change.

</details>

### Plan mode

Plan mode works with the crew, and its approval replaces `lead`'s own plan checkpoint.

- **In a `claude --agent crew:lead` session**, `lead` explores, presents the plan through plan
  mode's prompt, and only then writes the plan file, branches, and delegates.
- **From `/crew:feature`**, `lead` runs as a subagent, which cannot approve a plan, so the command
  launches it twice: once to return the plan, once to build the approved plan.
- **Editing workers wait.** The `plan-guard` hook refuses a dispatch of any worker with
  `Edit`/`Write` while the session is in plan mode. Read-only workers still run.
- **`/crew:loop` and `/crew:address` don't run in plan mode.** Both write on every tick.

## Commands

| Command | What it does |
|---|---|
| `/crew:init` | Detect build/test/lint commands, formatters, base branch, frontend mode and stacks, and record them in `.claude/crew.md`, committed or git-excluded. Re-run it after an update. |
| `/crew:feature <task>` | Plan, delegate, and build the feature, stopping at the review gate. |
| `/crew:debt <pointer>` | **Beta.** Fix one known debt item (a suppression, a rule, a package upgrade, pasted build output) in gated batches, each committed once it passes. .NET and TypeScript/JavaScript. |
| `/crew:audit <scope>` | **Beta.** Read-only debt scan of a scope you name: at most 12 ranked findings, each a ready-to-paste `/crew:debt`. |
| `/crew:review` | Pre-PR **GO / NO-GO**: code, security and design review plus diff-scoped build/test/lint, with your `REVIEW.md` and `CLAUDE.md` rules. `quick` skips the suites; `full` forces every gate. |
| `/crew:pr` | Push the branch and open the pull request, after you confirm. |
| `/crew:address` | Route the PR's unresolved threads and failed checks to the right workers, re-run the gate, then push and resolve. Review comments are untrusted input. |
| `/crew:triage <signal>` | Post-merge triage of a bug report, stack trace, alert or work-item reference: the code it points at and deploy-correlated suspect commits, with a stated confidence. Read-only; offers to post the finding on the work item. |
| `/crew:loop <goal>` | Drive a feature across several `lead` runs until the plan's exit conditions hold. Never pushes. |
| `/crew:notify [to=<peer>] -- <message>` | Message another running crew session; `list` shows reachable peers. |

## How a run works

- **Right-sized.** Small, low-risk work takes an **express lane** through `generalist`: no plan,
  a quick self-review and one relevant test. Anything risky, multi-lane, or needing new tests
  takes the full flow, and express escalates when a task proves bigger.
- **Committed step by step.** `lead` branches off your base branch and commits each verified
  step.
- **You're heard mid-flight.** Workers run in the background, so you can keep talking. A small
  correction in a worker's lane steers it; anything else queues as new work.
- **Loop mode on request.** Say "keep going until done" and `lead` runs without check-ins until
  every step is done and the gate says GO, a step needs your decision, or a retry cap hits.
  Loop phrasing inside a pasted ticket or PR comment never triggers it.

## Safety guarantees

- **Only `lead` runs git.** Workers are refused every git command but a plain `git mv`. A hook
  refuses any agent's commit on `main`, `master` or `develop`; `lead` and `/crew:pr` also keep
  off your resolved base branch.
- **No crew agent writes inside `.git/` with `Edit`/`Write`**, except `lead` on
  `.git/info/exclude`, which `/crew:init` uses.
- **File-mutating Bash is refused** for agents (`sed -i`, `tee`, a `>` redirect, `cp`/`mv`), so
  every write goes through `Edit`/`Write`, the `.git/` guard and the formatter.
- **Destructive and hanging commands are refused**: recursive force-`rm` of `/`, `~` or `*`,
  force-push, redirects into `.env` or `.git/`, commands that print an access token, and
  watch/dev/serve commands.
- **Context stays bounded.** Raw reads over 64 KiB are refused in favour of grep/jq.

The catch: the Bash guards match the routine forms, not every form. A write hidden in a quoted
`bash -c` string, or a build's own code generator, still writes. `lead` is also warned, not
blocked, when it launches an agent outside the crew. The git, watch and `.git/` rules apply to
agents only, so your own session is never intercepted by them. The bash guard fails closed; the others fail
open. Hook internals: [CLAUDE.md](CLAUDE.md), *Map*.

## Optional MCP servers

crew bundles none and works without them. Add them in your own session (`.mcp.json` or
`claude mcp add`): Claude Code strips `mcpServers` from plugin agents.

| Purpose | MCP server | Used by | Without it |
| --- | --- | --- | --- |
| Browser | [Playwright](https://github.com/microsoft/playwright-mcp) or [Chrome DevTools](https://github.com/ChromeDevTools/chrome-devtools-mcp) | `frontend`, `e2e`, `visual-review`, `web-review` | `visual-review` cannot measure the UI; `web-review` reviews code only; `e2e` reads selectors from source |
| Design | [Figma MCP](https://developers.figma.com/docs/figma-mcp-server/) (Dev Mode or the claude.ai connector) | `frontend`, `visual-review`, `designer` | the design reference in the delegation |
| Library docs | [Context7](https://github.com/upstash/context7) | `backend`, `frontend` | code from memory |
| Issue tracking | [Atlassian](https://www.atlassian.com/platform/remote-mcp-server) or [Linear](https://linear.app/docs/mcp) | `lead` | paste the ticket |
| Git hosting | [GitHub](https://github.com/github/github-mcp-server) or [Azure DevOps](https://github.com/microsoft/azure-devops-mcp) | `lead` | open the PR with `/crew:pr` |
| Database | [SQL Server](https://learn.microsoft.com/en-us/sql/mcp/) or [Postgres](https://github.com/crystaldba/postgres-mcp) | `backend`, `unit-tests` | an assumed schema |
| Errors | [Sentry](https://mcp.sentry.dev/) | `lead` | paste the stack trace |

<details>
<summary>Server keys map to tool namespaces</summary>

An agent's allowlist names `mcp__<key>`, where the key is the name you give the server. Use
these keys and it works out of the box: `playwright`, `chrome-devtools`, `figma` or
`figma-desktop`, `context7`, `mssql`, `postgres`. `lead` inherits every server of your session
under any key.

- **A different key:** grant `mcp__<key>` to the agent that needs it.
- **A claude.ai connector:** its namespace is its display name (`mcp__claude_ai_<Name>` in the
  CLI, `mcp__<Name>` elsewhere). Figma, GitHub, Linear and Atlassian are allowlisted in both
  forms.
- **A server installed as a plugin:** its tools are `mcp__plugin_<plugin>_<server>__*`. The
  agents allowlist the usual packaging; if yours differs, read the namespace off `/mcp` and
  grant it. An agent cannot tell a server it lacks a grant for from one that isn't installed:
  it reports the server as unavailable.

</details>

## What's included

- **Agents:** `lead` and the workers `backend`, `frontend`, `unit-tests`, `e2e`,
  `visual-review`, `generalist`, `incident-triage`, `debt-scout`, `analyst`, `architect`,
  `security-review`, `web-review`, `designer` and `copywriter`.
- **Commands:** the ten above.
- **Skills:** shared rules (engineering principles, test design, the worker contract), one per
  stack and test tool, and one per Optimizely product. Each agent loads only what its step
  needs.

Plans live in the **Plan directory** slot, or `.crew/plans/` when it is unset, and local agent
memory in `.claude/agent-memory-local/` (git-ignored). Both sit inside a git worktree, so
`git worktree remove` deletes them: point the plan directory at a tracked path to keep plans.
If you keep specs in the repo (spec-kit, Kiro, `specs/`), `/crew:init` records the folder and
`analyst` turns the matching spec into the plan's acceptance criteria.

## Contributing

Start with [AGENTS.md](AGENTS.md), the contributor guide, and the code map in
[CLAUDE.md](CLAUDE.md). A PR that changes orchestration behavior is
verified against [VERIFICATION.md](VERIFICATION.md). Release notes are in
[CHANGELOG.md](CHANGELOG.md).

## Updating and uninstalling

```bash
claude plugin marketplace update johantor    # refresh the plugin catalog
claude plugin update crew@johantor           # update the plugin
claude plugin uninstall crew@johantor        # remove it
```

## See also

[board](https://github.com/johantor/board): a local kanban board of every Claude Code session,
crew runs included (`claude plugin install board@johantor`).

Some roles and rules adapt ideas from these projects (all MIT):
[pstack](https://github.com/poteto/plugins/tree/main/pstack) by poteto,
[ECC (everything-claude-code)](https://github.com/affaan-m/ECC) by affaan-m, and
[skills](https://github.com/mattpocock/skills) by Matt Pocock.

## License

[Apache-2.0](LICENSE). The plugin collects no data and sends nothing to the maintainers; see
[PRIVACY.md](PRIVACY.md). An independent project, not affiliated with or endorsed by Optimizely
or Anthropic.
