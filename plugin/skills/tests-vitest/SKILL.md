---
name: tests-vitest
description: Vitest component and unit test conventions with React Testing Library, run one-shot with `vitest run`. Load when the resolved frontend unit test tool is vitest.
---

# Frontend unit tests: Vitest

Write and run component and unit tests with the project's unit-test script (`test`/`test:unit`)
or `npx vitest run`. Read the installed version in `package.json`: defaults changed in 4 and 5
(`clearMocks` is on by default from 5).

## Running

- **One-shot only:** `vitest run`. Bare `vitest` is watch mode in a terminal and only falls back
  to a single run without one; `--ui` serves a UI and never ends (the guard refuses it).
- **Targeted rerun:** the file path and/or `-t "<name>"`. `vitest related <files> --run` runs the
  tests that import those files (without `--run` it watches in a terminal). `--reporter` changes the output only; it filters nothing.
- **Discovery:** `npx vitest list <file>` prints the test cases without running them. An empty
  list means the `include` pattern in `vitest.config.*` misses the file. A run with no tests
  fails: that is the zero-tests failure.
- **What weakens a run** (never add one to get green; report one you find): `--passWithNoTests`,
  `.only` and `--allowOnly`, `it.skip`/`describe.skip`/`it.todo` (the skip mechanism), `it.fails`
  on a test that should pass, `-u` to rewrite a snapshot that fails, and a raised
  `testTimeout`.

## Writing tests

- **The DOM needs an environment**: `environment: 'jsdom'` or `'happy-dom'` in the config, or a
  `// @vitest-environment jsdom` comment in the file. Without one, `document` is undefined.
- **jsdom has no layout.** `getBoundingClientRect` returns zeros, and `IntersectionObserver`,
  `ResizeObserver` and `matchMedia` are missing: stub them in the setup file, or move a test that
  needs real layout to Browser Mode or e2e.
- **Queries, in this order:** `getByRole`, `getByLabelText`, `getByPlaceholderText`,
  `getByText`, `getByDisplayValue`, then `getByAltText`/`getByTitle`, and `getByTestId` last.
  Query through `screen`. `queryBy` only to assert absence.
- **Async:** `await screen.findByRole(...)` for something that appears later (it waits 1s by
  default). In `waitFor`, put only an assertion: no clicks, no state changes, since the callback
  runs an unknown number of times.
- **User events:** `const user = userEvent.setup()`, then `await user.click(...)`. Every call
  is a promise; a missing `await` ends the test before the event.
- **An "act(...)" warning** means a state update ran after the test stopped waiting, usually an
  unawaited async step: await the `findBy` or the event that causes it, do not wrap code in
  `act` to hide it.
- **`vi.mock` is hoisted** above the imports, so its factory cannot use variables from the file.
  Create them with `vi.hoisted(() => ({ ... }))`, or use `vi.doMock` (not hoisted, affects later
  imports only).
- **Fake timers:** `vi.useFakeTimers()` with `userEvent.setup({ advanceTimers:
  vi.advanceTimersByTime })`, or user events wait forever. Restore real timers in `afterEach`.
- **Next.js:** an async Server Component cannot be rendered here; test it in e2e. Test the client
  components and the pure functions.

## Sources

- https://vitest.dev/guide/cli.md
- https://vitest.dev/guide/environment.md
- https://vitest.dev/api/vi.md
- https://vitest.dev/guide/migration.md
- https://testing-library.com/docs/queries/about/
- https://testing-library.com/docs/dom-testing-library/api-async/
- https://testing-library.com/docs/user-event/options/

CLI flags, config defaults and the `vi` API change between majors: re-check them before you
rely on one.
