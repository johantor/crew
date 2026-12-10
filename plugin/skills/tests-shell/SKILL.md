---
name: tests-shell
description: Shell test conventions — bats where the project uses it, a plain-bash harness otherwise, asserting on both the allow and the block side, the bats traps that hang a run or pass falsely, and the flags that weaken a run. Load when the resolved backend stack is shell.
---

# Backend tests: shell (bats / plain-bash harness)

Detect the shape — shell projects use one of two, and they are not interchangeable:

- **`*.bats` files, or `bats` in CI** → [bats-core]. `@test "name" { … }`, `run <cmd>` then assert
  on `$status` and `$output`, `setup`/`teardown` per test, `setup_file`/`teardown_file` per file.
- **A plain-bash harness** (a `tests/` directory of `*.test.sh` plus a `lib.sh` of assertions, run
  by a `run.sh`) → follow the harness that is there. Read its assertion helpers first and use
  them; do not introduce bats beside it.

## What a shell test asserts

A script's observable behavior is its **exit code**, its **stdout/stderr**, and the **files it
touched**. Assert on the ones that matter and say which:

- Exit code for a script whose job is to pass or fail (a guard, a check, a validator).
- Output for a script whose job is to produce something — match a substring, not the whole stream,
  so unrelated wording changes don't fail the test.
- Filesystem state for a script that writes: build the fixture, run, then assert on what is there.

**Test both directions.** A guard tested only on what it blocks will pass while blocking
everything; one tested only on what it allows will pass while blocking nothing. Every rule needs
an allow case and a block case, and a new rule lands with both.

## bats traps

Each of these passes a broken test or hangs the run:

- **`run` always succeeds.** It only records `$status` and `$output`; assert on `$status`, or
  call the command without `run`.
- **`! cmd` fails a test only as its last line**; anywhere else bash ignores it. Use
  `run ! cmd` (bats 1.5.0+), or `! cmd || false`.
- **`[[ … ]]` does not fail a test on bash 3.2**, the macOS default. Append `|| false`.
- **`run a | b` wraps only `a`;** the pipe runs outside `run`. Use `run bash -c 'a | b'`, or a
  function that holds the pipe.
- **A background job hangs the run:** it holds bats' output pipe open after its test ends. Close
  every FD but stdin, stdout and stderr in the job. `BATS_TEST_TIMEOUT` (seconds per test) bounds
  only a test that is still running; bound the whole suite too, such as `timeout 600 bats tests/`
  (`gtimeout` on macOS).
- **bats 1.14.0 makes `run` honour `set -e`** in the functions it calls, so a helper that ran on
  past a failing line now stops there. Read the installed `bats --version` first.

## Fixtures

Build a throwaway tree per case rather than sharing mutable state between tests. Use the harness's
own helper if it has one; otherwise `mktemp -d "${TMPDIR:-/tmp}/name.XXXXXX"` — bare `mktemp -d`
is not portable — and clean up in a trap so a failing test still tidies.

Stub an external tool by putting a fake executable earlier on `PATH` than the real one. When a
case depends on a tool being **absent**, do not assume the host lacks it: mirror `PATH` without
that tool, or the test passes or fails by accident of the machine.

## Running

The backend test command from crew config is the harness's `run.sh`, or `bats tests/`.

- **Targeted rerun:** bats `bats tests/foo.bats -f 'name filter'`, or the single file; a plain
  harness, the single `*.test.sh` file if its runner takes one — read the runner rather than
  assuming.
- **Discovery:** `bats --count tests/foo.bats` (bats), or the runner's glob (a plain harness) —
  the answer is in the file name and the glob, never in anything compiled. A harness that
  reports "0 tests" is the zero-tests failure, usually a discovery glob that no longer matches.
- **Reading a run:** a test that runs the shell under test through `bash -c` loses `set -e`
  semantics from the outer script; assert on the child's exit code, not the parent's. Keep the
  suite offline and build-free: no network, no package install, no LLM.
- **Skip mechanism:** `skip` (bats), or a deleted or narrowed assertion in a plain harness.
- **What weakens a run** (never add one to get green; report one you find in the diff):
  `--allow-empty-suite` or `BATS_ALLOW_EMPTY_SUITE` (bats 1.14.0 fails a suite with no tests),
  `BATS_TEST_RETRIES`, `--negative-filter`, and a raised `BATS_TEST_TIMEOUT`.

[bats-core]: https://github.com/bats-core/bats-core

## Sources

- https://bats-core.readthedocs.io/en/stable/gotchas.html
- https://github.com/bats-core/bats-core/blob/master/docs/CHANGELOG.md
