---
name: backend-dotnet
description: .NET backend stack conventions — MVC controllers, Razor server-side ownership, DI lifetime changes, dotnet build specifics. Load when the resolved backend stack is dotnet. If the project also uses Optimizely, also load the matching `optimizely-<product>` skill.
---

# Backend: .NET

You are working in a .NET backend: C#, ASP.NET MVC controllers, and the server-side of Razor
views. Load the skills whose markers the project carries:

- `optimizely-cms12` or `optimizely-cms13` by the `EPiServer.CMS*` version, plus
  `optimizely-cms-upgrade` when the task is moving 12 to 13;
- `optimizely-graph` for `Optimizely.Graph.*` or `Optimizely.ContentGraph.*`;
- `optimizely-search-navigation` for `EPiServer.Find*`;
- `optimizely-odp` for `Optimizely.Cms.Odp`, `UNRVLD.ODP.VisitorGroups` or
  `EPiServer.Commerce.ODP`;
- `optimizely-commerce-customized` for `EPiServer.Commerce*` or `Mediachase.Commerce*`
  (Commerce Connect);
- `optimizely-commerce-configured` for `using Insite.*`, `HandlerBase<,>` or an
  `InsiteCommerce.Web` project (Configured Commerce);
- `optimizely-experimentation` for `Optimizely.SDK` (Feature Experimentation);
- `optimizely-opal` and `optimizely-opal-tools-dotnet` for `Optimizely.Opal.Tools` (or the
  legacy `OptimizelyOpal.OpalToolsSDK`); `optimizely-opal` alone for an Opal tool written
  without the SDK (a `/discovery` route that returns `functions` with `endpoint` and
  `http_method`);
- `azure-application-insights` for `Microsoft.ApplicationInsights.*`, `Microsoft.OpenTelemetry`,
  `Azure.Monitor.OpenTelemetry*` or `TelemetryClient`, or when the task adds logging or
  telemetry to a site with `EPiServer.CloudPlatform.Cms` (DXP).

Each skill names its own markers and neighbours.

## Crew config

`/crew:init` proposes from a `*.sln`/`*.csproj`: build `dotnet build`, test `dotnet test`, lint
`dotnet format --verify-no-changes` (plus `dotnet csharpier check` when a `.csharpierrc` or
`.csharpierrc.*` exists). Format matrix row, extensions `cs,csproj`: `dotnet csharpier format
{file}` when that config exists, else `dotnet format whitespace --include {file}` — full `dotnet format` evaluates
analyzers against the project and takes 10-60s, so it stays at the lint gate.

Run command and URL, from the web project's `Properties/launchSettings.json`: `dotnet run
--project <web .csproj> --launch-profile <name>`, with that profile's first `applicationUrl`
as the URL. Only a `"commandName": "Project"` profile qualifies (not `IISExpress` or `Docker`);
with several, ask which one. No `launchSettings.json` → `dotnet run --project <web .csproj>`
and ask for the URL. Never `dotnet watch`.

## Razor ownership (server-rendered mode)

Own the server-side of Razor (`.cshtml`): view-model binding, `@functions`/`@code`, control
flow over data, and data access. In server-rendered mode, frontend owns the *markup/DOM*
(structure, classes, ARIA, presentation) — coordinate the view-model contract with frontend
rather than reworking the markup yourself. In headless mode, Razor is entirely yours. Load
`frontend-razor` before you change a `.cshtml` file: it holds the view rules, the Optimizely
ones included.

## Design judgment

### A DI lifetime change moves cost; it does not remove it

`AddTransient` → `AddScoped` → `AddSingleton` (or the reverse) is a one-word diff that reads as
a free performance win. It moves work and state instead:

- **Toward singleton:** construction moves to first resolution, and any per-request state the
  type holds becomes shared, mutable state across concurrent requests.
- **Toward transient:** the sharing goes, but construction multiplies — and with it whatever the
  constructor does (a connection, a cache warm-up, an options bind, an `HttpClient`).
- **Captive dependency:** a longer-lived service that takes a shorter-lived one (a singleton
  holding a scoped `DbContext`) keeps it past its scope. Scope validation (on in Development by
  default) throws only for a scoped dependency; a captured transient, or a scoped one where
  validation is off, is silently shared until concurrency, stale state or disposal exposes it.

Before you change a lifetime, or approve one, answer each of these in your findings:

- What state does the type hold, and is it thread-safe at the new lifetime?
- What does the constructor do, and how often does it now run?
- Does it, or anything it resolves, depend on a shorter-lived service?
- Which cost moved, and how often does it now run: once (singleton), once per scope (scoped,
  usually a request), or on every resolution (transient)?

## Build

The gate is the crew-config backend build command, e.g. `dotnet build`. Watch/run forms that
never terminate: `dotnet watch`, `dotnet run`. Never run either yourself, `&` or
`run_in_background` included.

### Running the site

The site runs only through the crew's site runner, which `lead` starts and stops from the
crew-config run command. If your step needs the site up (a rendered page, an endpoint to call),
say so in your summary; do not start it.

- **`dotnet run` restores and builds before it serves**, so each start serves the current tree:
  a fix needs a stop and a start, not a watcher. It is also a writer of `bin/` and `obj/`
  (below), so it never starts while a build, test or lint gate runs.
- **A running site holds its output assemblies.** A build against the same `bin/` then fails
  with the lock signature, which is why the site is stopped before a gate.
- **`dotnet watch` is never the run command**: it rebuilds on every edit, racing the gates and
  serving a half-applied step.
- **The launch profile decides the URL and the environment** (`applicationUrl`,
  `ASPNETCORE_ENVIRONMENT`). Report the profile from the run command when it matters to a
  finding; do not pass `--urls` or another profile to get a different site.

### `obj/` is per-writer state, not a shared cache

MSBuild writes `project.assets.json`, `*.nuget.g.props`/`*.nuget.g.targets`,
`*.csproj.nuget.dgspec.json` and the per-configuration intermediates into `obj/`. Two processes
racing over those files can corrupt or truncate them — you get a restore that contradicts the
project file, or a nonsense compile error, rather than a clean lock error that names itself. And
`dotnet test`, `dotnet publish` and `dotnet format` all build, so each of them is a writer too.

- **Shareable across concurrent builds:** the NuGet package cache (`NUGET_PACKAGES`). It is
  read-mostly, and it is where the warm-cache benefit actually lives — point every build at one.
- **Never shared by concurrent builds:** `BaseIntermediateOutputPath` and `BaseOutputPath`
  (`obj/`, `bin/`). They are per-build-writer.

So if another crew build/test/lint run may be live against the same project, either wait for it or
use the path your dispatch gave you (below). Say which you did in your findings — lead knows
the dispatch and you do not.

### Parallel gates

Build, test and lint may run at once when each gets its own artifacts root, `<path>` from the
dispatch (`<location>/<lane>/<gate>`). The SDK then puts every project under
`<path>/bin/<Project>/` and `<path>/obj/<Project>/`, so projects in one solution do not collide
either, and nothing is written into the source tree. Reuse the same `<path>` per gate across the
session and the second run is incremental.

- Build: `dotnet build <sln> --artifacts-path <path>`
- Test: `dotnet test <sln> --artifacts-path <path>`; in MTP mode (`tests-xunit`, "Two modes"),
  `dotnet test --solution <sln> --artifacts-path <path>`
- Lint: `UseArtifactsOutput=true ArtifactsPath=<path> dotnet format <sln> --verify-no-changes`
  (`dotnet format` has no `--artifacts-path`; MSBuild reads the environment instead)

Use the recipe only when **all** of these hold; otherwise run the gates one at a time. Every
run under it passes `nocache` to the gate runner: a result the tree check may still discard is
never cached, and never answered from the cache.

- The SDK is 8.0 or newer, and 11 or newer in MTP mode: before 11, MTP's `dotnet test` has no
  `--artifacts-path`.
- The **tree check** has passed this session and not failed since. A repo property
  (`UseArtifactsOutput=false`, `BaseIntermediateOutputPath`, `MSBuildProjectExtensionsPath`, …)
  can send outputs back into the tree, and no list of such properties is complete, so check the
  result on **every** run: touch a marker file first, and afterwards confirm that no file in the
  repo outside `.git` is newer than it. The session's first run is serial. A parallel run that
  fails the check proves nothing: discard its results, rerun the gates one at a time, stay serial
  for the rest of the session, and report the new files without deleting them (they may be the
  developer's).
- Each configured gate command is exactly `dotnet build`, `dotnet test` or
  `dotnet format --verify-no-changes`, optionally followed by one solution or project path (in
  MTP mode, `--solution <sln>` or `--project <csproj>`), and nothing else. Any other flag (`--no-build`, `--no-restore`, `-c Release`, …) or a wrapper script
  means serial. The list is closed on purpose: a flag it does not name is never judged safe.

### The lock signature

A file-lock/in-use error is `MSB3027`/`MSB3026`, "being used by another process", or corrupted or
truncated `obj/` state. It has two possible causes: a running app/dev process holding the outputs,
**or** two crew builds sharing `obj/`. Report the failure, the path it names, and whether you had
the intermediate path to yourself — and don't assert the user's dev server is at fault when you
were building against a location you were not given exclusively.

### What weakens the gate

- **A narrowed target.** `-t:CoreCompile` — or any `-t:`/`/t:` (`--target:` under `dotnet
  msbuild`) other than the default — skips the analyzer-bearing part of the build, so it
  reports 0 warnings while analyzers fire.
- **Relaxed analysis.** `-p:EnforceCodeStyleInBuild=false`, `-p:RunAnalyzers=false`,
  `-p:TreatWarningsAsErrors=false`, or any other property that loosens what the project sets.
  Analyzer and code-style settings belong to the project, not to the build invocation.
- **`--no-restore`.** It reuses whatever restore assets are already on disk (and fails
  outright when there are none), so a stale `project.assets.json` builds against a different
  analyzer set than the developer's own build resolves. Let the gate restore.
- **An ignored exit code.** In MTP mode, `--ignore-exit-code` (or `TESTINGPLATFORM_EXITCODE_IGNORE`)
  turns the listed codes into 0: `8` hides a run of zero tests, `2` hides failures.
- **Verbosity below the default.** `dotnet build`'s default (`minimal`) prints warnings;
  `-v q`/`--verbosity quiet` hides them.
- **A no-op build.** MSBuild does not re-emit warnings for projects it finds up to date, so
  rebuilding an unchanged tree can print 0 warnings a real compile would print. If the output
  shows nothing compiled, report that — not a clean build.

`dotnet build` exits 0 with warnings present. Report every warning — compiler (`CSxxxx`),
analyzer, and code-style (`IDExxxx`) — and report zero warnings only when the build printed none.

## Sources

- https://learn.microsoft.com/aspnet/core/fundamentals/dependency-injection
- https://learn.microsoft.com/dotnet/core/extensions/dependency-injection/guidelines
- https://learn.microsoft.com/dotnet/core/tools/dotnet-build
- https://learn.microsoft.com/dotnet/core/tools/dotnet-run
- https://learn.microsoft.com/dotnet/core/tools/dotnet-format
- https://learn.microsoft.com/dotnet/core/tools/dotnet-test-mtp
- https://learn.microsoft.com/dotnet/core/sdk/artifacts-output
- https://learn.microsoft.com/visualstudio/msbuild/errors/msb3027
- https://learn.microsoft.com/nuget/reference/cli-reference/cli-ref-environment-variables
- https://csharpier.com/docs/CLI

CLI flags, SDK version gates and MSBuild properties change between .NET releases: re-check them
before you rely on one.
