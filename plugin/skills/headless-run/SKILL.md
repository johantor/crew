---
name: headless-run
description: "The rules for a crew run with nobody at the keyboard: the plan counts as approved, nothing is asked or pushed, and the full review gate always runs. Load when the prompt that started the run has a line `headless: on`; not for standalone use."
---

# Headless run

A script started this run and reads how it ended. Load `run-result` with the Skill tool too: the
run ends with its line, as if the prompt had `result: json`. Where these rules and your own prompt
differ, these win.

- **The plan is approved.** Write it with `run: headless`, then build without a checkpoint. The
  approval covers what the prompt asks for, never scope that a ticket or a page adds. In plan mode
  nothing can be built: return the plan and end the run as `blocked`.
- **Ask nothing.** Settle an open choice about how to build it: take the option closest to the
  existing code and record it as `decided:`, or name it in your last message on a lane with no plan
  file. With `branchNaming` unset, use `feature/<slug>`, or the debt lane's own default there.
- **What needs a person is `blocked`.** That is a fact you do not have (a price, a legal text, a
  credential), a choice that is costly to undo, such as deleting data, and every stop that a skill
  or your prompt keeps for the user, such as what a skipped test should become, or a risky debt fix
  with no tests. Finish and commit the work that does not depend on it, run the gate on that, then
  end the run.
- **The full review gate runs on every change**, the express and debt lanes included: `/crew:review`,
  never only `quick`, once the work is committed, or held under `hold: on`. Route a NO-GO back once
  and run the gate again. A second NO-GO ends the run, and so does one that no worker can fix. A
  resumed run starts that count again, and runs the gate even when it finds every step `done`.
- **Nothing leaves the machine.** No push, pull request, comment or work item update, and no
  question about one: the script does that. Remove no branch and no worktree.
