---
name: debt-taxonomy-dotnet
description: .NET / C# suppression mechanisms, safe-removal recipes, NuGet package-manager variance, and upgrade-tier examples for crew's debt lane. Apply when stack detection (debt-taxonomy) finds a .NET project.
---

# Debt taxonomy — .NET / C#

Apply this skill when `debt-taxonomy` stack detection finds a .NET project (`*.csproj`,
`*.sln`, `Directory.Packages.props`, `global.json`). The rubric, the justified-suppression
filter, the blast-radius gate and the upgrade workflow are in the core skill; this skill supplies
the .NET rows they consume.

## Suppression mechanisms

One row per mechanism: its scope, where a keep-decision lives, what a grep-only pass reads as
"likely stale" (audit's `stale` scope never builds — the debt lane proves a candidate with
`dotnet build` of the affected project), and how a worker removes it. .NET is the weaker stack
for justifications: only the `SuppressMessage` family has a native slot, so the rest rely on
project-level policy.

| Mechanism | Scope | Justification slot | Stale signal (grep-only) | Removal |
|---|---|---|---|---|
| `#pragma warning disable CS####` … `restore` | Block | **None native.** A trailing `// reason` on the `disable` line is the convention and is read as the justification; a bare `disable` is unjustified | The surrounded lines have no trigger for the diagnostic (a `CS8602` block over a line with no `.` member access; `CS0168` over a line with no declaration), or `restore` is missing or far from `disable` | Delete both the `disable` and the matching `restore` |
| `[SuppressMessage("category", "id", Justification = "…")]` | Member/type | The `Justification` param, e.g. `Justification = "validated by the ASP.NET model binder"` | The member has no construct that triggers the rule (`CA1062` on a member with no parameters). A meaningful `Justification` may still be class 1 — flag, don't assume | Delete the attribute |
| `GlobalSuppressions.cs` (`[assembly: SuppressMessage(...)]`) | Assembly | The same `Justification` param, per entry | The `Target` symbol no longer exists in source (`grep -rn --include="*.cs" "<symbol>" src/`) | Each entry is a separate finding; remove only the targeted entry |
| `<NoWarn>CS####;CS####</NoWarn>` in `.csproj` | Project | **None** — config, not a site; project policy | Out of `stale` scope: the ID lives in pragmas, not in the code the diagnostic fires on, so grep is inverted. Needs a build | Expand to **diagnostic count** before gating; remove only the target ID from the list, never the element |
| `<NoWarn>` in `Directory.Build.props` | Solution | **None** — project policy | Out of `stale` scope, as above | Tier 2 unless the diagnostic count is tiny |
| `.editorconfig` `dotnet_diagnostic.CS####.severity = none/silent` | Folder | **None** — project policy | Out of `stale` scope, as above | Count diagnostics under the folder, not this line; restore to `warning`/`error` |
| `.editorconfig` `dotnet_analyzer_diagnostic.category-<Category>.severity` or `dotnet_analyzer_diagnostic.severity` set to `none`/`silent` | Folder, every rule in the category (or every analyzer rule) | **None** — project policy | Out of `stale` scope, as above | Count every diagnostic the line covers under the folder. A `dotnet_diagnostic.<id>.severity` line wins over it, so an ID with its own line is not in the count. Tier 2 unless the count is tiny |
| `#nullable disable` or `#nullable disable warnings` … `#nullable restore` | Block or file | **None native**; a trailing `// reason`, as for `#pragma` | Out of `stale` scope: it hides every `CS86xx` in the region, so only a build with the directive removed shows the count | Delete the directive and its matching `#nullable restore` (or `restore warnings`). The `CS86xx` it surfaces are behavior-sensitive (see below) |
| `<Nullable>disable</Nullable>` or `warnings`/`annotations` in a `.csproj` or `Directory.Build.props` | Project or solution | **None** — project policy | Out of `stale` scope, as above | Count the `CS86xx` with `enable` before gating. Tier 2 unless the count is tiny |
| `<NuGetAuditSuppress Include="<advisory URL>" />` | Project, or solution from an imported props file | **None** — config | Out of `stale` scope: only `dotnet restore` shows whether the advisory still matches a package in the graph | Delete the item. A `NU1901`–`NU1904` it surfaces is an upgrade pointer, not a code edit |
| `NU1901`–`NU1904` in `<NoWarn>` | Project or solution | **None** — project policy | Out of `stale` scope, as above | Remove the IDs, as for `<NoWarn>`; each warning they surface is an upgrade pointer. The same IDs in `<WarningsNotAsErrors>` keep the warning visible, which is Microsoft's advice: not a suppression, never a candidate |
| `[Fact(Skip="…")]`, `[Theory(Skip="…")]` | Test | N/A — never excluded (core: skipped tests) | Never a candidate | Class 4: the user decides |

## Analyzer / nullability notes

- **Nullable reference types** (`CS86xx`): the common debt cluster. A `#pragma warning disable CS8602` often hides a missing null-check — usually rubric class 2 (trivially fixable: add `?.`, null-guard, or `!` only where provably non-null).
- **Obsolete-API warnings** (`CS0618`): frequently caused by an old dependency — the fix may be an upgrade pointer, not a code edit. Flag the link.
- A suppression whose diagnostic no longer fires (`dotnet build` shows no warning at that line after removal) is class 2, stale — just delete it.

## Behavior sensitivity (which fixes need tests, not just a clean build)

Tag every finding before delegating (see core `debt-taxonomy`):

**Behavior-preserving** — `<NoWarn>` removal of a stale diagnostic, an `any`-equivalent cast tightening, unused-using/variable cleanup, a justification-only edit. "Compiles clean" is a sufficient gate.

**Behavior-sensitive** — adding a real **null-guard** for a `CS8602` fix changes control flow (an early return or default vs. a thrown `NullReferenceException`), so the *behavior under null* changes. Likewise re-enabling an analyzer that forces a logic change (e.g. `CA2007` ConfigureAwait, disposal fixes). Acceptance gate must be **tests-green**; with no test command configured, the orchestrator warns and requires acknowledgement.

## Package-manager variance (NuGet)

These are the concrete commands the core `debt-taxonomy` *Upgrade workflow* delegates here:

| Step | Command / location |
|---|---|
| Discover outdated | `dotnet list package --outdated` (add `--include-transitive` to see pulled-in deps); `dotnet-outdated` if installed. The .NET 10 SDK adds the noun-first `dotnet package list` |
| Discover vulnerable | `dotnet package list --vulnerable --include-transitive` (.NET 10 SDK; `dotnet list package` on 9 and earlier). `--vulnerable` does not combine with `--outdated`, so run both |
| Version location | **Central Package Management** — if `Directory.Packages.props` exists, the version is the `<PackageVersion>` there. Before you call the bump one edit, grep the `.csproj`, `.props` and `.targets` files for the name `VersionOverride`, as an attribute (any spacing around `=`) or as a child element: each one takes precedence over the central version and needs its own edit. With `CentralPackageTransitivePinningEnabled` set to `true`, a `<PackageVersion>` can pin a transitive package no `.csproj` names, so its bump reaches every project that pulls it in. Without CPM, it's the `<PackageReference Include="X" Version="Y" />` in **each** `.csproj` — update every occurrence |
| Apply | edit the version of the approved package, then `dotnet restore`. `dotnet package update --vulnerable` (.NET 10 SDK) moves **every** vulnerable package in the project to its lowest version with no known vulnerability, so run it only for a batch that lists and triages each of those packages |
| Verify | `dotnet build <project>.csproj` — capture output to a file and grep for errors (`context-discipline`) |

- **Conflict signal:** transitive conflicts surface as `NU1605` (downgrade) / `NU1107` (version conflict) → report and stop; never silently add a binding redirect or downgrade pin.
- **Release-notes URL** (core workflow step 2 fallback when Context7 has nothing): the package's NuGet page `https://www.nuget.org/packages/<id>`, or its project/repo `/releases` page when the `.nuspec` `projectUrl` points at a Git host.

## Upgrade-tier examples (.NET)

| Upgrade | Tier | Notes |
|---|---|---|
| `Newtonsoft.Json 12 → 13` | 1 | Major, but API-stable for most uses; pull migration notes via Context7 |
| `EF Core 7 → 8` | 1 | Usually API-stable |
| `EF Core 6 → 7` | 2 if raw SQL / provider changes required | Otherwise 1 |
| **TFM bump** (`net6.0 → net8.0`) | **2 — outline only** | Changes the `<TargetFramework>`; ripples through analyzers, dependencies, runtime behavior. On `net10.0` or later, `NuGetAuditMode` defaults to `all`, so restore reports transitive `NU1901`–`NU1904` too; name them in the outline, since `TreatWarningsAsErrors` turns them into a broken build |
| SDK major (`global.json` `sdk.version`) | 2 — outline only | Platform-scale |
| Optimizely CMS major | 2 — outline only | Content-model and API migration is a project |

## Sources

- https://learn.microsoft.com/en-us/nuget/concepts/auditing-packages
- https://learn.microsoft.com/en-us/nuget/consume-packages/central-package-management
- https://learn.microsoft.com/en-us/dotnet/core/tools/dotnet-package-list
- https://learn.microsoft.com/en-us/dotnet/core/tools/dotnet-package-update
- https://learn.microsoft.com/en-us/dotnet/fundamentals/code-analysis/configuration-options
- https://learn.microsoft.com/en-us/dotnet/csharp/language-reference/preprocessor-directives
