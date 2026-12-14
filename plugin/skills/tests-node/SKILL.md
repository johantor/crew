---
name: tests-node
description: Node backend test conventions — Vitest, Jest or the built-in node:test runner, detected by config file or test script; targeted reruns, discovery and its default globs, and the flags that weaken a run. Load when the resolved backend stack is node.
---

# Backend tests: Node (Vitest / Jest / node:test)

Detect the test framework from its config file or test script:

- `vitest.config.*` present → **Vitest** conventions (`describe`/`it`/`expect`, `vi.fn()`
  mocks).
- `jest.config.*`, or a `jest` key in `package.json`, present → **Jest** conventions
  (`describe`/`it`/`expect`, `jest.fn()` mocks).
- Neither, and the `test` script runs `node --test` or the test files import `node:test` →
  **node:test** conventions (`describe`/`it` or `test` from `node:test`, `node:assert/strict`,
  `mock.fn()`).

Run tests using the repository's backend test command from crew config, whichever framework
it resolves to. When the dispatch says the build and lint gates run beside you (`backend-node`,
"Parallel gates"), run that command exactly as given: a flag that writes into the tree
(`--coverage`, a file reporter) fails the recipe's tree check.

- **Targeted rerun:** the test file path as the path filter, plus a name filter. Vitest and
  Jest take `-t`/`--testNamePattern`. Jest's `--testPathPatterns` (Jest 29 spells it
  `--testPathPattern`) filters paths, never names. node:test takes
  `node --test --test-name-pattern="<regex>" <file>`.
- **Discovery:** Vitest lists test cases with `npx vitest list <file>`; Jest lists the files it
  would run with `npx jest --listTests` (files only — a listed file whose tests don't appear in
  the run summary has a `describe`/`it` problem, not a discovery one). A run that reports no
  tests is a config problem: the `include`/`testMatch` pattern, or a file name it misses.
  node:test has no list command. With no path it runs its default globs: `*.test.*`,
  `*-test.*`, `*_test.*`, `test-*.*`, `test.*` and every file under a `test/` directory, as
  `.js`/`.cjs`/`.mjs` and `.ts`/`.cts`/`.mts`. The `.spec` suffix is not one of them: `src/a.spec.ts`
  is missed, `test/a.spec.ts` runs. Pass the glob, quoted.
- **Skip mechanism:** `it.skip`/`describe.skip`, `test.skip`; in node:test also the `skip`
  option and `t.skip()`.
- **One-shot only:** `--watch` never ends, `node --test --watch` included; the guard refuses
  it.
- **What weakens a run** (never add one to get green; report one you find): a node:test `todo`
  test runs but never changes the exit code, so marking a failing test `todo` hides it.
  `--test-force-exit` exits while handles stay open, which hides a leak or a hung test: ask
  why it is there.

## Sources

- https://nodejs.org/api/test.md
- https://nodejs.org/api/cli.md
- https://vitest.dev/guide/cli.md
- https://jestjs.io/docs/cli
- https://jestjs.io/docs/configuration

Runner flags and the node:test default globs change between majors: re-check them before you
rely on one.
