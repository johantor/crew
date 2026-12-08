---
name: test-design
description: How to choose the tests a change needs, for any stack and test tool — derive cases from the behavior and its acceptance criteria, cover the edge and failure paths and not only the happy path, prove each test can fail, skip tests that prove nothing, pick the cheapest level that proves a case, and hand back a case map. Preloaded by unit-tests and e2e; not for standalone use.
---

# Test design

Your test skill says how to write and run a test in its tool. This skill says which tests to
write. The goal is not more tests: it is a suite that fails when the change breaks, and only
then.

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
  - Locale and format, when the code formats dates, numbers, currency or text in more than one
    language.
- **A bug fix starts with a test that fails without the fix.** Run it against the broken code
  (or say how you know it fails), then make it pass.

## Every test must be able to fail

- **Name the bug it catches.** For each test, ask which plausible mistake in the code makes it
  fail. If none does, delete it.
- **Assert the outcome:** the returned value, the rendered text, the saved row, the request sent.
  A mock that was called is an outcome only when the call is the behavior (an email, an
  analytics event): assert its arguments too.
- **No weak assertions.** `toBeTruthy()` on an object, `not.toThrow()` alone, a status-only check
  on a body that matters, or a whole-tree snapshot as the only assertion all pass on wrong code.
- **Do not test what you do not own:** the framework, a library, a getter, a constant, a type
  the compiler checks. Do not test private helpers directly; test them through the unit that
  uses them.
- **Mock only the edges you do not control:** the network, the clock, randomness, the file
  system, a third-party SDK. Never mock the unit under test or its own internals. Fake the clock
  and seed randomness, so a run is the same every time.
- **One behavior per test, and a name that says it:** `rejects an expired token`, not
  `test 3` or `works`. Use a parametrized table for a boundary list.

## Pick the cheapest level that proves the case

- Logic and its branch matrix → a unit test.
- A component's states and interaction (props, events, empty, loading, error) → a component test.
- A user journey across pages, the backend or a real browser → e2e: one happy path per flow, plus
  each failure the user sees there (the validation message, the server-error message, the empty
  state). Do not repeat a unit test's branch matrix in e2e.

## Hand back a case map

Add a short case map to your summary. Group the tests as happy, edge and failure, and name the
`acceptance:` line or branch each one covers. Add `not covered:` for each case you did not
write and why (it needs e2e, it needs a service the run has no access to, the behavior is out
of scope). The map is the proof that each `acceptance:` line has a test.
