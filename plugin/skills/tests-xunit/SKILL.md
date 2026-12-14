---
name: tests-xunit
description: .NET backend test conventions — xUnit test authoring and running, integration tests for the .NET layer. Load when the resolved backend stack is dotnet.
---

# Backend tests: xUnit (.NET)

Write and run backend tests using xUnit conventions and the repository's backend test command
from crew config (e.g. `dotnet test`). Integration tests exercise the .NET layer end to end
where the project has them.

## Two modes

`dotnet test` runs in one of two modes. A `global.json` with `"test": {"runner":
"Microsoft.Testing.Platform"}` (.NET 10 SDK and later) selects **MTP mode**; without it the mode
is **VSTest**. Read `global.json` before the first run. In MTP mode a solution or project goes in
`--solution <sln>` or `--project <csproj>`, never as a bare path.

## Running

If your dispatch hands you an artifacts path, add `--artifacts-path <path>` to every `dotnet test`
run: the build and lint gates may be running beside you on their own paths (`backend-dotnet`,
"Parallel gates"). In MTP mode the option needs the .NET 11 SDK; on an older SDK, say so and do
not run.

- **Targeted rerun, VSTest:** `--filter`. Every filter is `<property><op><value>`, so the
  property is never left off: `dotnet test --filter "FullyQualifiedName~Namespace.ClassName"`
  for a class, `--filter "FullyQualifiedName~Namespace.ClassName.MethodName"` for one test.
- **Targeted rerun, MTP with xUnit v3:** `--filter-class "Namespace.ClassName"`,
  `--filter-method "Namespace.ClassName.MethodName"`, or a query such as
  `--filter-query "/*/*/ClassName"`. A query and the simple filters never mix. `--filter` is an
  unknown option here and the run exits 5. Add `--minimum-expected-tests 1`, so a filter that
  matches nothing fails with exit 9.
- **Discovery:** `--list-tests` with the same filter (VSTest:
  `dotnet test --list-tests --filter "FullyQualifiedName~Namespace.ClassName"`) prints the tests
  the runner sees. When it lists nothing, rerun `--list-tests` without the filter: if the rest of
  the project's tests appear, the value is misspelled or the namespace differs from the folder.
  When the unfiltered list is empty too, the cause is in the project file: in VSTest mode the
  test project is missing `Microsoft.NET.Test.Sdk` or `xunit.runner.visualstudio`; in either
  mode it is not in the solution or has a stale build. Read the `.csproj`/`.sln`; never run
  `strings`, `ildasm` or the like over `bin/`.
- **Zero tests:** in VSTest mode, `Total tests: 0`, or a filter that matches nothing, which prints
  `No test matches the given testcase filter` and can exit 0. In MTP mode, exit 8. `dotnet test`
  turns one module's 8 into success when others ran, so read the count too. Each is the
  zero-tests failure, whatever the exit code. `--ignore-exit-code 8` hides it (`backend-dotnet`,
  "What weakens the gate").
- **Skip mechanism:** `Skip = "…"` on the attribute. xUnit v3 adds `SkipUnless`/`SkipWhen` beside
  `Skip`, `Assert.Skip`/`Assert.SkipUnless`/`Assert.SkipWhen` in the test body, and
  `Explicit = true`, which runs the test only when asked for.

## Sources

- https://learn.microsoft.com/dotnet/core/tools/dotnet-test-vstest
- https://learn.microsoft.com/dotnet/core/tools/dotnet-test-mtp
- https://learn.microsoft.com/dotnet/core/tools/global-json
- https://learn.microsoft.com/dotnet/core/testing/selective-unit-tests
- https://learn.microsoft.com/dotnet/core/testing/microsoft-testing-platform-troubleshooting
- https://xunit.net/docs/getting-started/v3/microsoft-testing-platform.md
- https://xunit.net/docs/query-filter-language.md
- https://xunit.net/docs/getting-started/v3/whats-new.md

Test-runner options, exit codes and xUnit v3 attributes change between releases: re-check them
before you rely on one.
