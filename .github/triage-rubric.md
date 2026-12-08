# Scheduled triage and small fixes

A daily Claude Code scheduled task follows this file (#386). Its prompt only points here, so a
change to the procedure is reviewed like code. One run does the three stages below, in order.

## Rubric

Score each open issue that has no `triage/scored` label:

- **Value 0–4:** how many users or runs it affects, and how badly (a wrong verdict, a hang, or a
  false pass scores high; wording scores low). +2 if it names a dated deadline within 60 days.
- **Size:** `S` = one or two skill/doc files and no hook, guard or agent-tool change; `M` =
  several skills, or an agent prompt; `L` = a hook, guard, validator section or new mechanism.
- **Risk 0–3:** 0 = skill text; 2 = agent prompt or command; 3 = anything under `plugin/hooks/`,
  `scripts/validate-plugin.sh`, or a security rule.
- **Confidence 0–3:** the issue's primary sources still say what it claims (check at least one).

Score = Value + Confidence − Risk. `auto-candidate` when Size is `S`, Risk ≤ 1 and Score ≥ 5.
Never `auto-candidate`: a security finding, a guard bypass, an issue labeled `auto-pr`, or an
issue a person commented on in the last 7 days.

## Stage 1: drive the open auto PR

Find the open PR with the `auto-pr` label on its issue, opened by this task (branch
`claude/issue-<n>`). There is at most one. If there is none, go to stage 2.

1. Read every review and review thread on it. Follow the `steward` skill: fix each correct
   finding, nits included; run every `run:` step of `.github/workflows/validate.yml` chained with
   `&&`; push; reply naming the commit and resolve the thread. Decline only a wrong finding, and
   say why.
2. Merge with a squash only when all of these hold: the Copilot review has arrived, no review
   thread is unresolved, no review requests changes, every check on the head commit is green,
   and the branch is up to date with `main`. If the branch is behind, merge `main` into it, push,
   and leave the merge to the next run.
3. If the PR is not ready, leave it and end the run after stage 2. Open no new PR while one is
   open.
4. When a check fails, comment on the PR with its name: a run starts with no memory, so the
   comments are the count. If the same check failed on an earlier run too, stop: comment on the
   issue with the failure, remove `auto-pr`, and leave the PR open for a person.

## Stage 2: score

Score at most 10 issues, oldest first. Check one primary source each. Post one comment per issue
with Value, Size, Risk, Confidence, Score and one line of reasoning. Add `triage/scored`, the size
label, and `auto-candidate` when the rubric says so. Change no code in this stage.

## Stage 3: open one fix

Only when stage 1 found no open auto PR, take one issue: the oldest labeled `ready` (a person adds
it), else the oldest labeled `auto-candidate`. Then:

1. Follow `AGENTS.md`, the `engineering-principles` skill and the `crew-review` skill. Work on
   branch `claude/issue-<n>` from the latest `main`.
2. Run every `run:` step of `.github/workflows/validate.yml`. A change under `plugin/` bumps the
   patch version with a changelog line (`AGENTS.md`, *Releasing*).
3. Run `crew-review` on the diff and fix its Blocking and Warning findings.
4. Push, and open a ready PR that says `Closes #<n>`. Label the issue `auto-pr`. The next run
   drives it (stage 1).

If the fix turns out larger than the rubric said, open no PR: comment on the issue why, and
remove `auto-candidate`.

## Limits

- At most one open auto PR, and one merge per run.
- Never touch a PR or branch this task did not open. Never force-push. Never skip or disable a
  test to get green.
- End every GitHub comment with the Claude Code footer.
- End the run with a summary table: issues scored, the PR driven or merged, the PR opened.
