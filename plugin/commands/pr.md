---
description: Push the crew's feature branch and open a pull request (host-agnostic)
---

Push the feature branch the crew worked on and open a pull request. Pushing and opening a
PR are **outward actions** — confirm with the user before pushing. Load the `operator-voice`
skill with the Skill tool first, and speak to the user as it says.

1. **Preconditions.** Confirm you are on a feature branch with the crew's work committed,
   and that `/crew:review` returned **GO**. If the gate hasn't run, run it first and stop on
   **NO-GO**, surfacing the blocking items.
   **Held run:** if the branch's plan header has `hold: on`, stop and say the run is held: the
   user asks `lead` to commit, or commits and deletes the `hold:` line. Never commit them here.
   **Hard stop:** if the current branch is the resolved base branch — or any of `main`,
   `master`, `develop` — do not commit, push, or PR from it. Warn the user that work landed
   on a protected branch and that a feature branch is required. (For crew agents, the
   `bash-safety` hook also blocks commits on `main`/`master`/`develop`.)
2. **Push.** Push the current branch to the remote with upstream tracking, after confirming
   with the user. Never force-push. Step 3's comment for a headless run is part of that question.
3. **Open the PR** into the resolved base branch (`main` / `develop` / trunk — the same one
   lead branched from) using the configured git-host MCP:
   - GitHub MCP, or
   - Azure DevOps MCP.
   Build the title and body from `<plan-dir>/plan-<feature>.md` (the resolved plan directory —
   the `Plan directory` crew-config slot, or `.crew/plans/` when unset) and the review-gate summary: what
   changed, which acceptance criteria are met, and the `## Blocking` / `## Warnings` review
   notes. When the PR is on GitHub and the plan header's `work-item:` is a GitHub issue, end the
   body with `Closes #<n>` (`Closes <owner>/<repo>#<n>` for another repository's issue). Any
   other host or tracker gets no link: Azure DevOps' `AB#<id>` does not link cleanly. Report the
   PR URL when done.
   **Headless run:** if the header of the branch's plan, or of its debt ledger
   (`<plan-dir>/debt-<slug>.md`), has `run: headless` and the file holds `decided:` lines, post
   them as one comment on the PR, headed `Decisions the plan left open`: each with what was
   chosen, what was rejected and why. Any other `run:` value,
   or no such lines → no comment.
4. **No host MCP available?** Do not guess. Print the exact `git push` command and a
   ready-to-paste PR title + body (and the comment, for a headless run), and tell the user to
   open it manually (or to add the host MCP — see the plugin README).

Once the PR is open and gets review comments or CI failures, ask `lead` to address them: it
routes each fix to the crew, re-runs the review gate, and pushes.
