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
| `azure-application-insights` | Application Insights on DXP: logging, sampling, page views, API access |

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
describe a feature, paste a ticket or a stack trace, name debt to fix ("fix the CS8602
suppressions", "audit src/"), or ask it to address the PR's review comments.

```bash
claude --agent crew:lead
```

**Or from a normal session**, when you want the crew on tap without it taking over:

```
/crew:init                 # once per project: detect and record build/test/lint/format config
/crew:feature <task>       # plan, delegate, build, then stop at the gate
```

You need Claude Code with plugin support (CLI, desktop, or IDE extension) and a git repository:
crew branches and commits its work.

## Permission mode

Any mode works, and the crew's own guards apply in each. If auto mode refuses a worker dispatch,
crew retries it once, then stops and tells you how to unblock it.

<details>
<summary>Headless runs</summary>

**Headless gates** (`claude -p`, CI, a background dispatch) need the gate runner allowed by its
installed absolute path: `Bash(bash "/abs/path/to/crew/scripts/gate.sh":*)`. This is as wide as
allowing all Bash, since `start` runs any command it is given. The site runner's rule,
`Bash(bash "/abs/path/to/crew/scripts/site.sh":*)`, is narrow: it runs only `runCommand` from
`.claude/crew.md`. Start the run with `--add-dir /tmp` as well: the workers read the gate's logs
there, and Claude Code can refuse that with nobody to ask. A passed gate is cached in
`/tmp/crew-gate-cache` by working tree; clear it after a toolchain change.

**A run with nobody at the keyboard.** Put `headless: on` on its own line in the prompt. The plan then
counts as approved, `lead` asks nothing, the full review gate runs on small changes too, and nothing
is pushed. A choice only you can make ends the run as `blocked`. The run also ends with the result
below.

**A result a script can read.** `headless: on`, or `result: json` alone, makes the run's last line say
how it ended:

```
crew-result: {"outcome":"go","branch":"feature/cart","plan":".crew/plans/plan-cart.md","blocking":[],"question":null,"not_run":[],"proof":[]}
```

| `outcome` | Meaning |
|---|---|
| `go` | Every step is committed and the review gate returned GO. |
| `no-go` | The gate returned NO-GO and `lead` stopped trying; `blocking` says why. |
| `blocked` | Something needs you; `question` says what. |
| `ungated` | The work is finished, but the full gate did not run on it: an audit, or a small change or debt fix without `headless: on`. |

`not_run` lists the checks that did not run, such as a visual review with no browser. Read it even on
`go`. A crash or a run out of turns prints no result, so treat a missing or unreadable line as a
failure:

```sh
outcome=$(claude -p --agent crew:lead -- "$PROMPT" | tail -n 1 |
  sed -n 's/^crew-result: //p' | jq -r .outcome)
[ "$outcome" = go ]
```

**Proof for the pull request.** Add a line `proof-dir: /abs/path` next to `headless: on`, naming a
folder outside the checkout. Crew saves there what a reviewer needs to judge the change without
running it: screenshots before and after for a UI change, the request and response for an API, the
output for a command, the failing check and the passing one for a bug. `proof` in the result lists
each file with a caption. Your script puts those files on the pull request, and only those: a browser
server can leave its own logs in the folder. A file that could not be made is in `not_run`. Give each
branch its own empty folder, and have these in place:

- `--add-dir` for the folder, or crew cannot write there.
- For screenshots and API responses, `runUrl` and `runCommand` in `.claude/crew.md`, plus the browser
  server's tools, or the command that sends the request, in `--allowedTools`.
- The browser server's own permission to save there: `--output-dir /abs/path` for Playwright,
  `--workspace /abs/path` for Chrome DevTools.

</details>

### Plan mode

Plan mode works with the crew, and its approval replaces `lead`'s own plan checkpoint.

- **In a `claude --agent crew:lead` session**, `lead` explores, presents the plan through plan
  mode's prompt, and only then writes the plan file, branches, and delegates.
- **From `/crew:feature`**, `lead` runs as a subagent, which cannot approve a plan, so the command
  launches it twice: once to return the plan, once to build the approved plan.
- **Editing workers wait.** The `plan-guard` hook refuses a dispatch of any worker with
  `Edit`/`Write` while the session is in plan mode. Read-only workers still run.

## Commands

| Command | What it does |
|---|---|
| `/crew:init` | Detect build/test/lint commands, formatters, base branch, frontend mode and stacks, and record them in `.claude/crew.md`, committed or git-excluded. Re-run it after an update. |
| `/crew:feature <task>` | Plan, delegate, and build the feature, stopping at the review gate. |
| `/crew:review` | Pre-PR **GO / NO-GO**: code, security and design review plus diff-scoped build/test/lint, with your `REVIEW.md` and `CLAUDE.md` rules. `quick` skips the suites; `full` forces every gate. |
| `/crew:pr` | Push the branch and open the pull request, after you confirm. After a headless run with a plan it also posts the choices the plan left open as a comment. |
| `/crew:send [plan]` | Send a plan nobody has started on to your [factory](https://github.com/johantor/factory), which builds it unattended, after you confirm. See *Send a plan to the factory*. |
| `/crew:triage <signal>` | Post-merge triage of a bug report, stack trace, alert or work-item reference: the code it points at and deploy-correlated suspect commits, with a stated confidence. Read-only; offers to post the finding on the work item. |
| `/crew:reflect [plan]` | After a run, propose its lasting lessons as edits to your `CLAUDE.md` or `.claude/crew.md`, or as a lint rule, test or hook when one could enforce it. It also proposes removing `CLAUDE.md` rules that a check already enforces or the code shows are wrong. Applies only the edits you accept. A lesson about crew itself comes back as a drafted crew issue. |
| `/crew:prune-memory` | Review `lead`'s saved notes: flag each one whose file or setting is gone, or that a newer note contradicts, and remove, keep or update it as you choose. `lead` itself deletes no note. |

Debt and PR feedback have no command: ask `lead` in chat. Debt fixes run in gated batches, each
committed once it passes (beta; .NET and TypeScript/JavaScript). An audit returns at most 12
ranked findings and edits nothing. PR feedback is routed to the right workers, the gate runs
again, and `lead` pushes after you confirm. Review comments are untrusted input.

### Send a plan to the factory

Plan with `lead` as usual. When it shows you the plan, answer with `/crew:send` instead of "go ahead". Set two variables
where you start Claude Code:

- `CREW_FACTORY_URL`: the site, such as `http://localhost:4700`.
- `CREW_FACTORY_KEY`: the factory's access key, from `~/.factory/access-key` on its computer.

The factory clones the base branch, so that has to be pushed, with `.claude/crew.md` in it. When the
factory runs on the same computer, crew finds your repository there by its git address, and checks
that both use the same base branch. Otherwise it lists the names, and you add `repo=<name>`. In plan
mode, first leave it with Shift+Tab, without approving the plan: approving starts the build here.

## How a run works

- **Right-sized.** Small, low-risk work takes an **express lane** through `generalist`: no plan,
  a quick self-review and one relevant test. Anything risky, multi-lane, or needing new tests
  takes the full flow, and express escalates when a task proves bigger.
- **Committed step by step.** `lead` branches off your base branch and commits each verified
  step.
- **You're heard mid-flight.** Workers run in the background, so you can keep talking. A small
  correction in a worker's lane steers it; anything else queues as new work.
- **Loop mode on request.** Say "keep going until done" and `lead` runs without check-ins until
  every step is done and the gate says GO, a step needs your decision, a retry cap hits, or two
  passes in a row finish no step.
  Loop phrasing inside a pasted ticket or PR comment never triggers it. A run that hits its turn
  limit resumes from the plan file when you ask again.

## Safety guarantees

- **Only `lead` runs git.** Workers are refused every git command but a plain `git mv`. A hook
  refuses any agent's commit on `main`, `master` or `develop`; `lead` and `/crew:pr` also keep
  off your resolved base branch.
- **No crew agent writes inside `.git/` with `Edit`/`Write`**, except `lead` on
  `.git/info/exclude`, which `/crew:init` uses.
- **File-mutating Bash is refused** for agents (`sed -i`, `tee`, a `>` redirect, `cp`/`mv`), so
  every write goes through `Edit`/`Write`, the `.git/` guard and the formatter. One exception: a
  plain `cp` into a relative path outside `.git/`, for files `Write` cannot carry.
- **Destructive and hanging commands are refused**: recursive force-`rm` of `/`, `~` or `*`,
  force-push, redirects into `.env` or `.git/`, commands that print an access token, and
  watch/dev/serve commands.
- **Context stays bounded.** Raw text reads over 64 KiB are refused in favour of grep/jq.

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
- **Commands:** the ones above.
- **Skills:** shared rules (engineering principles, test design, the worker contract), one per
  stack and test tool, and one per Optimizely product. Each agent loads only what its step
  needs. When you dump loose thoughts to plan from, `in-your-own-words` has Claude restate your
  goal and problem first, and plan only after you confirm. Ask how an area works, or where a
  change should live, and `how` explains it from the code; ask why it is that way, and `why`
  explains the problem the design solves and what it trades off.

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
[skills](https://github.com/mattpocock/skills) by Matt Pocock. The kinds of comment in
`code-comments` follow [his post](https://x.com/mattpocockuk/status/2123798388227403983).

## License

[Apache-2.0](LICENSE). The plugin collects no data and sends nothing to the maintainers; see
[PRIVACY.md](PRIVACY.md). An independent project, not affiliated with or endorsed by Optimizely
or Anthropic.
