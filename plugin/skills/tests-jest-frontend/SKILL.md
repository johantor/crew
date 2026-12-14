---
name: tests-jest-frontend
description: Jest frontend component and unit test conventions with React Testing Library, run one-shot. Load when the resolved frontend unit test tool is jest.
---

# Frontend unit tests: Jest

Write and run component and unit tests with the project's unit-test script (`test`/`test:unit`)
or `npx jest`. Check `jest.config.*` (or the `jest` key in `package.json`) for `testMatch`,
`testEnvironment` and `setupFilesAfterEnv` before you add a file.

## Running

- **One-shot only.** `--watch` and `--watchAll` never end; the guard refuses them.
- **Targeted rerun:** the test file path (or `--testPathPatterns`; Jest 29 spells it
  `--testPathPattern`), plus `-t "<name>"`.
  `--findRelatedTests <files>` runs the tests that cover those source files.
- **Discovery:** `npx jest --listTests` lists the test files and runs nothing. A file it misses
  has a `testMatch` problem. A run with no tests fails: that is the zero-tests failure.
- **`--ci`** makes a missing snapshot fail instead of being written; CI runs with it.
- **What weakens a run** (never add one to get green; report one you find): `--passWithNoTests`,
  `.only`, `it.skip`/`describe.skip`/`xit`/`it.todo` (the skip mechanism), `it.failing` on a test
  that should pass, `-u` to re-record a snapshot that fails, and a raised `testTimeout`.

## Writing tests

- **The DOM needs `testEnvironment: 'jsdom'`** (Jest's default is `node`) and the
  `jest-environment-jsdom` package, or a `@jest-environment jsdom` docblock in the file.
- **"Cannot use import statement outside a module"** in `node_modules` is a transform problem,
  not a test bug: the package ships ESM, so add it to the exception in `transformIgnorePatterns`.
- **jsdom has no layout.** `getBoundingClientRect` returns zeros, and `IntersectionObserver`,
  `ResizeObserver` and `matchMedia` are missing: stub them in the setup file, or move the test to
  e2e.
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
- **`jest.mock` is hoisted** above the imports. Its factory may use only variables whose names
  start with `mock`, and those must be initialized before the factory runs (a `const` declared
  later throws). `jest.doMock` is not hoisted and affects later imports only. Hoisting is done
  by the Babel or ts-jest CommonJS transform: under native ESM (`--experimental-vm-modules`)
  nothing is hoisted, so use `jest.unstable_mockModule(path, factory)` and then `await
  import()` the module under test.
- **Fake timers:** `jest.useFakeTimers()` with `userEvent.setup({ advanceTimers:
  jest.advanceTimersByTime })`, or user events wait forever. Restore real timers in
  `afterEach`.
- **Next.js:** an async Server Component cannot be rendered here; test it in e2e. Test the client
  components and the pure functions.

## Sources

- https://jestjs.io/docs/cli
- https://jestjs.io/docs/configuration
- https://jestjs.io/docs/es6-class-mocks
- https://jestjs.io/docs/ecmascript-modules
- https://jestjs.io/docs/jest-object
- https://testing-library.com/docs/queries/about/
- https://testing-library.com/docs/dom-testing-library/api-async/
- https://testing-library.com/docs/user-event/options/

CLI flags and config keys change between majors (`--testPathPatterns` is new in Jest 30):
re-check them before you rely on one.
