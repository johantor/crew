---
name: tests-cypress
description: Cypress test conventions for e2e specs and component tests, run one-shot with `cypress run`. Load when the resolved frontend e2e tool is cypress, or when cypress is the resolved frontend unit test tool.
---

# Frontend tests: Cypress

Cypress runs two kinds of test: e2e specs against the running site, and component tests that
mount one component. Apply the sections the delegation scopes. Read the installed version in
`package.json` first: the folder layout, the mount import and some commands changed between
majors (`cypress/e2e/` and `cypress.config.*` since 10; `cypress/integration/` and
`cypress.json` before).

## Running

- **One-shot only:** `cypress run` (e2e by default, `--component` for component tests), or the
  project's own script. `cypress open` is the interactive runner and never ends; the guard
  refuses it. `--no-exit` keeps a run open the same way: never pass it.
- **Targeted rerun:** `--spec "<path>[,<path>]"`; quote a glob. Cypress has no name filter of its
  own: `--env grep="<title>"` works only when `@cypress/grep` is installed, so check
  `package.json` before you use it.
- **Discovery:** there is no list command. A `--spec` that matches nothing fails the run (exit 1)
  with a message that it found no spec files: that is the zero-spec failure, not a pass.
- **Read the summary, not the exit code.** The exit code is the number of failed tests, and the
  shell keeps it modulo 256, so 256 failures exit 0. Report the summary table's Failing, Pending
  (an `it.skip`) and Skipped (not run because a hook failed) counts.
- **The site must answer first.** Cypress checks `baseUrl` before the run; "Cypress could not
  verify that this server is running" means the site is down, not that a test failed. Hand that
  back: `lead` starts the site. A project script that wraps `start-server-and-test` starts and
  stops its own server: run it as the handoff gives it.
- **Evidence of a failure:** the error, the spec and test title, and the screenshot path under
  `cypress/screenshots/`. Video is off by default since 13.

**What weakens a run** (never add one to get green; report one you find in the diff):
`--pass-with-no-tests` (a zero-spec run exits 0), `.only` (the rest of the file stops running),
`it.skip`/`describe.skip`/`xit` (the skip mechanism), a raised `retries` or
`defaultCommandTimeout`, `{ force: true }` on an action (skips the check that the element is
visible and enabled), `Cypress.on('uncaught:exception', () => false)` (hides app errors), and
`testIsolation: false`. A test that passed only on a retry is flaky: report it as flaky.

## Writing specs

- **Commands queue; they are not promises.** `const el = cy.get('…')` holds no element, and
  `await` does not work. Use `.then()`, an alias (`.as('row')`, then `cy.get('@row')`) or
  `cy.wrap()`.
- **Only queries and assertions retry.** `cy.get().find().should()` retries from the top until
  the assertion passes or `defaultCommandTimeout` (4s) runs out. Actions (`.click()`, `.type()`)
  and `.then()` run once. So assert with `.should()`, or `.should(cb)` for several checks; an
  `expect` inside `.then()` does not retry.
- **End a chain at an action.** After an action that re-renders the element, query it again:
  `cy.get('[data-cy=save]').click(); cy.get('[data-cy=status]').should('have.text', 'Saved')`.
- **Never `cy.wait(<ms>)`.** Wait on a request alias (`cy.wait('@save')`) or an assertion. For one
  slow step, pass `{ timeout }` to that command, not a new global timeout.
- **Register `cy.intercept` before the request goes out**: before the `cy.visit` for a page-load
  request, before the click for a submit. Assert on the request and the response, not only on the
  UI: `cy.wait('@save').its('request.body').should('deep.include', { title: 'New' })`.
- **GraphQL**: every query hits one URL, so match the app's real endpoint by `pathname` (query
  parameters such as an auth key then do not matter) and alias in the handler. Optimizely Graph
  is `/content/v2`: `cy.intercept({ method: 'POST', pathname: '/content/v2' }, (req) => { if
  (req.body.query.includes('GetPage')) req.alias = 'getPage' })`. Match `req.body.operationName`
  only when the client sends one: `@optimizely/cms-sdk` sends just `query` and `variables`.
- **Stub with real shapes.** A stubbed response (`{ fixture: 'page.json' }`) shapes like the real
  API, copied from a real response, not invented. Keep at least one spec per flow against the
  real backend, or the contract goes untested.
- **Selectors:** the project's convention first. Else `data-cy`, or `findByRole` when
  `@testing-library/cypress` is installed. `cy.contains('Save')` is fine for text the user reads.
  Never a class, a tag, or a position (`.eq(3)`) that a style change breaks.
- **Each test stands alone.** With `testIsolation` (on by default since 12) the page, cookies and
  storage reset before each test. Put setup in `beforeEach`, never cleanup in `after`/`afterEach`
  (it is not guaranteed to run). Seed data with `cy.request` or `cy.task`, not by clicking
  through the UI.
- **Log in without the UI:** `cy.session(user, () => cy.request('POST', '/api/login', creds),
  { validate })` caches the session across tests. The login spec alone uses the login form.
  Credentials come from `Cypress.env()`, never from a committed file.
- **No conditional testing.** `if ($body.find('.banner').length)` races the render. Make the state
  certain (stub it, seed it), then assert.
- **Another origin** (a CMS login, an identity provider) needs `cy.origin()`; since 14 Cypress
  no longer injects `document.domain`. Never drive a site you do not control (a payment page,
  social login): stub it or use `cy.request`.
- **Third-party scripts** (analytics, tag managers, an experimentation snippet) make a page
  nondeterministic: block or stub them with `cy.intercept` unless the spec tests them.
- **Custom commands** live in `cypress/support/commands.*`, with a `Chainable` type declaration
  in a TypeScript project. Add one only when three specs repeat the steps.
- **15.x changes:** `cy.exec()` yields `exitCode` (was `code`); `cy.stub(obj, 'm', fn)` is
  `cy.stub(obj, 'm').callsFake(fn)`.

## Component tests

- Files end in `.cy.ts`/`.cy.tsx`/`.cy.js`/`.cy.jsx`, next to the source or in
  `cypress/component/`. Run them with `cypress run --component --spec <path>`.
- The mount ships inside `cypress`: `import { mount } from 'cypress/react'` (React 18 and 19),
  `cypress/vue` or the Angular mount for its version. Do not add `@cypress/react`. It is
  registered once in `cypress/support/component.*` as `Cypress.Commands.add('mount', mount)`.
- Wrap the providers the component needs (store, router, i18n, theme) in that one custom mount,
  not in each spec. Import the app's global styles there too, or the component renders unstyled.
- Assert on what renders and what the component calls: `const onSave = cy.stub().as('onSave')`,
  mount with it, then `cy.get('@onSave').should('have.been.calledWith', { … })`.
- Stub the network the component calls with `cy.intercept`, as in e2e.

## Sources

- https://docs.cypress.io/app/references/command-line.md
- https://docs.cypress.io/app/references/configuration.md
- https://docs.cypress.io/app/core-concepts/retry-ability.md
- https://docs.cypress.io/app/core-concepts/variables-and-aliases.md
- https://docs.cypress.io/app/core-concepts/best-practices.md
- https://docs.cypress.io/app/core-concepts/test-isolation.md
- https://docs.cypress.io/app/guides/network-requests.md
- https://docs.cypress.io/api/commands/session.md
- https://docs.cypress.io/app/guides/cross-origin-testing.md
- https://docs.cypress.io/app/component-testing/react/api.md

CLI flags, config defaults and the mount import change between majors: re-check them before you
rely on one.
