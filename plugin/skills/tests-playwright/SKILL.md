---
name: tests-playwright
description: "Playwright e2e test conventions: one-shot runs, user-facing locators, network mocking with `page.route`, auth through a setup project. Load when the resolved frontend e2e tool is playwright."
---

# Frontend e2e tests: Playwright

Write and run e2e specs with the repository's frontend e2e command from crew config. Spec files
live where `playwright.config.*` points (`testDir`); in crew keep them in `e2e/` or `tests/e2e/`,
apart from backend tests a bare root `tests/` can also hold. Read the installed version in
`package.json` before you rely on a newer flag.

## Running

- **One-shot only:** `npx playwright test`, or the project's script. `--ui`, `codegen`,
  `show-report` and `show-trace` are interactive and never end; the guard refuses them, with
  `--help` too: read a command's options with `npx playwright help <command>`.
  `--debug` (and `PWDEBUG=1`) opens the Inspector and waits on it: never pass it.
- **The HTML reporter can hang a run.** With `reporter: 'html'`, a failed run outside CI serves
  the report and waits for Ctrl+C. Recent versions skip that in a coding-agent session, older
  ones do not: when the config uses `html`, pass `--reporter=line` or set
  `PLAYWRIGHT_HTML_OPEN=never`.
- **Targeted rerun:** a file path, `file:line`, `-g "<title>"`, or `--last-failed`; add
  `--project <name>` for one browser.
- **Discovery:** `--list` collects the tests and runs none. A file missing from the list is
  outside `testDir`/`testMatch`. A run that finds no tests fails with "No tests found": that is
  the zero-spec failure, not a pass.
- **The server:** a `webServer` block in the config starts the app and stops it after the run;
  the suite owns that server. Without one, the site must already answer: `lead` starts it.
- **Evidence of a failure:** the error, the file and line, the test title, and the trace or
  screenshot path under `test-results/`. A test that failed and then passed on a retry is listed
  as flaky: report it as flaky, not as passing.

**What weakens a run** (never add one to get green; report one you find in the diff):
`--pass-with-no-tests`, `.only` (and turning off `forbidOnly`), `test.skip`/`test.fixme` (the
skip mechanism), `test.fail` on a test that should pass, a raised `retries` or timeout,
`test.slow()`, `{ force: true }` on an action (skips the visible-and-enabled checks), and
`-u`/`--update-snapshots` or a raised `maxDiffPixels`/`threshold` to accept a visual diff.

## Writing specs

- **Locators, in this order:** `getByRole`, `getByLabel`, `getByText`, then `getByTestId` (the
  attribute is `testIdAttribute` in the config, `data-testid` by default). Narrow with
  `.filter({ hasText })` or a parent locator, never with CSS, XPath or `nth()`. A strict-mode
  error (the locator matches several elements) is a real ambiguity: narrow it, do not hide it
  with `.first()`.
- **Web-first assertions retry; plain checks do not.** `await
  expect(page.getByRole('alert')).toHaveText('Saved')` retries until the expect timeout (5s by
  default). `expect(await locator.isVisible()).toBe(true)` checks once and flakes.
- **Never `page.waitForTimeout`**: the docs call it flaky and for debugging only. Actions wait
  for the element to be actionable; assertions wait for the state.
- **`await` every action and assertion.** A missing `await` ends the test before the step runs.
- **Wait for a request by creating the promise first:** `const saved =
  page.waitForResponse('**/api/save'); await page.getByRole('button', { name: 'Save' }).click();
  await saved;`.
- **Mock before you navigate:** `await page.route('**/api/items', (r) => r.fulfill({ json }))`,
  then `page.goto`. To change one field of a real response: `const response = await
  route.fetch(); await route.fulfill({ response, json: { ...(await response.json()), stock: 0 }
  })`. Stubs copy a real response's shape, and one spec per flow runs against the real backend.
- **GraphQL** (Optimizely Graph is `/content/v2`): one URL for every query, so route the endpoint
  and branch on the body: `postDataJSON().operationName` when the client sends one, else a
  match on its `query` text (`@optimizely/cms-sdk` sends only `query` and `variables`).
  `route.continue()` the rest.
- **Each test gets a new browser context** (cookies, storage). Share setup through fixtures
  (`test.extend`), never through module variables or a page kept from `beforeAll`.
  `test.describe.configure({ mode: 'serial' })` only when steps cannot be split: one failure
  skips the rest.
- **Log in once, through a setup project:** `auth.setup.ts` logs in and saves `storageState` to
  `playwright/.auth/user.json`; the other projects take `dependencies: ['setup']` and `use: {
  storageState }`. That file holds session cookies, so it is git-ignored. Credentials come from
  environment variables.
- **Third-party scripts** (analytics, tag managers, an experimentation snippet) make a page
  nondeterministic: `route.abort()` them unless the spec tests them.
- **Screenshot baselines** (`toHaveScreenshot`) are per browser and operating system, and the
  first run writes the baseline and fails. Generate baselines where CI runs, mask changing content
  (`mask: [locator]`), and never update a baseline to make a red run green.

## Sources

- https://playwright.dev/docs/running-tests
- https://playwright.dev/docs/test-cli
- https://playwright.dev/docs/test-reporters
- https://playwright.dev/docs/test-webserver
- https://playwright.dev/docs/test-retries
- https://playwright.dev/docs/locators
- https://playwright.dev/docs/test-assertions
- https://playwright.dev/docs/network
- https://playwright.dev/docs/auth
- https://playwright.dev/docs/test-snapshots

CLI flags, reporter behavior and config defaults change between releases: re-check them before you
rely on one.
