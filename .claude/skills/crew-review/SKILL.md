---
name: crew-review
description: Review a PR, branch or working diff in this repo against its own rubric, run the repo's checks, and reproduce each finding before reporting it. Use when asked to review code or a PR in this repo.
---

# crew review

The rubric is `.github/skills/code-review/SKILL.md`. Read it first and apply all of it. This
skill adds only what a session with a shell can do.

1. **Get the diff.** PR number: fetch it through the GitHub MCP tools. Otherwise diff the branch
   against `main`. List every changed file and hunk (rubric, "Scope").
2. **Run every `run:` step in `.github/workflows/validate.yml`**, with the PR's base branch as
   the changelog base (`main` when there is no PR). Name any you cannot run (a missing `shellcheck` or `npm`). A red check is Blocking.
3. **Launch two cold readers**, in parallel, before you write your own findings. Each is a
   subagent that gets the brief below and nothing else: no summary, no reasoning, no list of what
   you checked. One runs on `opus`, the other on the session's own model; a session that runs on
   Opus puts the second on `sonnet`. Write the diff to a file outside the checkout first
   (`git diff <base>...HEAD > <scratch>/pr.diff`), since a reader runs no git. After a push to an
   open PR, the readers get the new commits only (rubric, *Scope*). Where the session cannot
   launch a subagent, say so in the report: the review is then the author's alone. Why two
   readers on two models: `AGENTS.md`, *How we review code*.

   > Review this change as an independent reviewer. You have not seen how it was written, and
   > you get no summary on purpose: read the change itself.
   > - The repository at the change's head: `<checkout>`. The diff against its base:
   >   `<diff file>`.
   > - Read `.github/skills/code-review/SKILL.md` first and apply all of it. `AGENTS.md` is the
   >   contributor guide it refers to.
   > - Read the diff, then each touched file whole.
   > - For each fact a changed `plugin/skills/` file states about an external tool, standard or
   >   product: check it against the owner's own pages, starting with the skill's `## Sources`.
   >   Fetch with `curl` into a scratch folder and grep the file; never print a whole page. Per
   >   claim you doubt, quote the passage that limits, excepts or contradicts it. A claim whose
   >   source you could not reach is `unchecked`, not passed.
   > - Read what the diff makes newly reachable: who loads a changed prompt or skill, under which
   >   markers, and whether each instruction in it is right for every reader that route sends
   >   there.
   > - Change no file, run no git, and do not read this repository's pull requests, issues or
   >   earlier reviews.
   > - Report in the rubric's format, one bullet per finding: `path:line`, the defect, the failing
   >   input or the quoted passage, the smallest fix.
4. **Reproduce every hook finding.** Build the payload with the helpers in
   `tests/lib.sh` (`payload_bash`, `payload_file`, ...) and pipe it into the hook named in
   the finding. No wrong verdict, no Blocking finding. Verify each reader finding the same way
   before you act on it: open the passage it quotes, or run the input it names. A finding you
   cannot confirm is reported as unverified, neither fixed nor dropped.
5. **Check new tests pin something**: run the changed suite against the base version of every
   changed hook file, `hooks/lib/` included. A new case that still passes is a Warning.
6. **Run the behavior the diff changes.** For each `VERIFICATION.md` row whose
   mechanism the change alters (a guard's input, an agent, command or skill prompt, a new kind of
   skill route), run it headless as that file's *Running a row headless* says, and cite what you
   observed. A change that repeats a pattern a ticked row already proves needs no run
   (`AGENTS.md`, *Validating changes*): name the row. A row you cannot run is named in the report.
7. **Report** in the rubric's format, most severe first. Say which findings came from a cold
   reader. Post to GitHub only when asked.
