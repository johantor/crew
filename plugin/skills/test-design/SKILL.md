---
name: test-design
description: How to choose and shape the tests a change needs, for any stack and test tool, and never thin the existing suite. Preloaded by unit-tests and e2e; not for standalone use.
---

# Test design

Your test skill says how to write and run a test in its tool. This skill says which tests to
write and what makes them good. The goal is not more tests: it is a suite that fails when the
change breaks, and only then.

## Never thin the suite

The existing tests are the spec of the behavior that must not break. A change adds to them; it
does not trade them away.

- **Never delete, skip or loosen an existing test or assertion** to make a change pass: no skip
  mechanism (your test skill names it), and no assertion widened to what the code returns now.
- **A test changes only when the behavior it pins changes on purpose.** Name each removed or
  changed test and assertion in your summary, with the `acceptance:` line or step that changed
  that behavior.
- **A moved or renamed test keeps every case and assertion.** Count the cases before and after.
  Folding tests into fewer, broader ones keeps each old case, as a table row.
- **An old test that fails after the change is a finding about the code first.** Hand it back
  to `lead` with the failure; do not edit the test to match.
- **A snapshot update (`-u`, `--update-snapshots`) is a behavior change.** Read the diff of the
  snapshot and name it the same way.
- **The one exception is a tautology test** (*Every test must be able to fail*) in the files you
  touch: delete it, or replace it with a test a plausible bug fails. Name it under
  `changed tests:` as a tautology and quote the line that restates the code. Never use this
  exception on a failing test: hand it back as above.

## Plan the cases before you write

- **Start from the behavior, not the code.** Read the step's `acceptance:` lines, the diff and
  the bug it fixes. List the cases, then write them. A test written by reading the
  implementation line by line copies its bugs into the assertions.
- **Read the tests that exist first.** Extend a table or a `describe` that covers the unit; do
  not add a second file that tests the same thing again.
- **For each behavior the change adds or alters, go through this list.** Take the items that
  apply, and name the ones you skip in the case map with the reason.
  - The happy path, once.
  - Boundaries: empty, zero, one, the maximum, one past it; an empty string or list; `null`,
    `undefined`, a missing field or key.
  - Invalid input: the validation error the user or caller sees, and that nothing is saved.
  - A failing dependency: an HTTP 4xx and 5xx, a timeout, a thrown error, a missing record. Assert
    the result the caller gets (the message, the fallback, the status code), not only that it
    does not crash.
  - Access: anonymous, the wrong role, another user's data.
  - State: the empty state, loading, an item that already exists, a double submit, a retry.
  - Repeats and races, when the change touches them: the same request twice (idempotency), two
    writers at once.
  - Locale and format, when the code formats dates, numbers, currency or text in more than one
    language.
- **A bug fix starts with a repro test that fails without the fix.** Name it after the bug or
  the ticket.
  - Reproduce the bug on the surface it was reported on (the endpoint, the page, the command),
    as a test that fails for the reported reason, not for a setup error. Run it against the
    broken code and confirm it fails before the fix.
  - When there is no cheap test path, say so in your summary before the fix is made. No new
    test is better than one that passes on the broken code.
  - A fix that guards the symptom (a null check, a catch, a retry) without a confirmed cause is
    a hypothesis, not a fix: hand it back with what you found. It does not ship.
- **Untested code you must refactor gets a characterization test first:** pin what it does
  today with a test that exercises the behavior (a type check, a lint run or a build is not
  one), refactor, and keep the test green.
- **A wide input space gets a table** (or a property-based test where the project has the
  library), not one hand-picked value.

## Every test must be able to fail

- **Name the bug it catches.** For each test, ask which plausible mistake in the code makes it
  fail: flip a condition, drop a branch, swap `<` and `<=`. If no test fails, a case is missing;
  if a test fails for none of them, delete it.
- **No tautology tests.** A test that restates the code passes on wrong code and reads as
  coverage. Examples: an expected value computed by the code under test, or by a copy of its
  logic; an assertion that a stub returns what it was stubbed to return.
- **Assert the outcome:** the returned value, the rendered text, the saved row, the request sent.
  A mock that was called is an outcome only when the call is the behavior (an email, an
  analytics event): assert its arguments too.
- **No weak assertions.** `toBeTruthy()` on an object, `not.toThrow()` alone, a status-only check
  on a body that matters, or a whole-tree snapshot as the only assertion all pass on wrong code.
- **Test through the public surface:** the exported function, the component's props and events,
  the HTTP endpoint. Not the framework, a library, a getter, a constant, a type the compiler
  checks, or a private helper.
- **Mock only the edges you do not control:** the network, the clock, randomness, the file
  system, a third-party SDK. Never mock the unit under test or its own internals.
- **Take a stub's shape from a source other than the code under test:** a recorded response, the
  dependency's own types or schema, or a contract test. A stub written from what the code
  expects passes even when both are wrong about the API. With no such source at hand, name the
  stub in your `unverified:` line.
- **Coverage is a signal, not the goal.** A changed branch with no test is the gap to look for;
  a line executed without an assertion on its result proves nothing.

## Keep tests deterministic and readable

- **Arrange, act, assert,** in that order, with one reason to fail per test and a name that says
  it: `rejects an expired token`, not `test 3` or `works`.
- **Build test data with a small factory or builder** that sets defaults. Show in the test only
  the fields that matter to its case.
- **No real time and no sleeps.** Fake the clock, and wait on a condition, never a fixed delay.
  Seed random data.
- **Tests are independent:** any order, any subset, in parallel. Each test sets up and cleans up
  its own state.
- **A flaky test is a bug.** Report it with the failure; never retry it to green or mark it
  skipped.
- **Keep unit tests fast:** no network, no real database, no browser. Those belong one level up.

## Pick the cheapest level that proves the case

- Logic and its branch matrix → a unit test.
- A component's states and interaction (props, events, empty, loading, error) → a component test.
  Query it as the user does (role and accessible name; your tool skill has the API).
- Data access, a query or a transaction → an integration test against a real database, when the
  repo has the pattern (a container or a test database): a mocked database proves nothing about
  SQL. An API endpoint → assert the status code and the error body for each failure, not only
  the 200.
- A user journey across pages, the backend or a real browser → e2e: one happy path per flow, plus
  each failure the user sees there (the validation message, the server-error message, the empty
  state). Do not repeat a unit test's branch matrix in e2e.

## Hand back a case map

Add a short case map to your summary. Group the tests as happy, edge and failure, and name the
`acceptance:` line or branch each one covers. Add `not covered:` for each case you did not
write and why (it needs e2e, it needs a service the run has no access to, the behavior is out
of scope). Add `changed tests:` for each existing test you removed or changed, with the reason,
or `changed tests: none`. The map is the proof that each `acceptance:` line has a test.
