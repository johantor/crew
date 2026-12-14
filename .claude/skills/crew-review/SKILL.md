---
name: crew-review
description: Review a PR, branch or working diff in this repo against its own rubric, run the repo's checks, and reproduce each finding before reporting it. Use when asked to review code or a PR in this repo.
---

# crew review

The rubric is `.github/skills/code-review/SKILL.md`. Read it first and apply all of it. This
skill adds what a Claude Code session can do: the checks, two cold readers, and a reproduction
of each finding.

1. **Get the diff.** Check out the change's head first (for a PR, its head branch): every later
   step and both readers read this tree. Diff the tree against the base branch (`main` when there
   is no PR). After a push to an open PR, diff against the last reviewed head instead (rubric,
   *Scope*). Write the diff to a file outside the checkout, and list every changed file and hunk.
2. **Run every `run:` step in `.github/workflows/validate.yml`**, with the PR's base branch as
   the changelog base (`main` when there is no PR). Name any you cannot run (a missing
   `shellcheck` or `npm`). A red check is Blocking.
3. **Launch two cold readers**, in parallel, before you write your own findings. Each is a
   subagent that gets the brief below and nothing else: no summary, no reasoning, no list of what
   you checked. One runs on `opus`, the other on the session's own model; a session that runs on
   Opus puts the second on `sonnet`. Each reader gets the diff file from step 1 and its own
   scratch folder outside the checkout; a reader runs no git. The report names each reader that
   did not run or did not return. With no reader, say so: the review is then the author's alone.
   Why two readers on two models: `AGENTS.md`, *How we review code*.

   > Review this change as an independent reviewer. You have not seen how it was written, and
   > you get no summary on purpose: read the change itself.
   > - The repository at the change's head: `<checkout>`. The diff under review:
   >   `<diff file>`. Your scratch folder: `<scratch folder>`.
   > - Read `.github/skills/code-review/SKILL.md` first and apply all of it. `AGENTS.md` is the
   >   contributor guide it refers to.
   > - To check a skill fact against its source (rubric, *Skill facts*), fetch the page with
   >   `curl` into `<scratch folder>` and grep the file; never print a whole page. Start with the
   >   skill's `## Sources`.
   > - Do not load the `crew-review` skill and launch no subagent: this brief and the rubric are
   >   your whole instruction.
   > - Change no file, run no git, and do not read this repository's pull requests, issues or
   >   earlier reviews.
   > - Report in the rubric's format, one bullet per finding: `path:line`, the defect, the failing
   >   input or the quoted passage, the smallest fix.
4. **Reproduce every hook finding.** Build the payload with the helpers in
   `tests/lib.sh` (`payload_bash`, `payload_file`, ...) and pipe it into the hook named in
   the finding. No wrong verdict, no Blocking finding. Verify each reader finding the same way
   before you act on it: open the passage it quotes, or run the input it names. A finding you
   cannot confirm is reported as unverified, neither fixed nor dropped. A claim a reader lists as
   unchecked: check it yourself, or carry it into the report as unchecked.
5. **Check new tests pin something**: run the changed suite against the base version of every
   changed hook file, `hooks/lib/` included. A new case that still passes is a Warning.
6. **Run the behavior the diff changes.** For each `VERIFICATION.md` row whose
   mechanism the change alters (a guard's input, an agent, command or skill prompt, a new kind of
   skill route), run it headless as that file's *Running a row headless* says, and cite what you
   observed. A change that repeats a pattern a ticked row already proves needs no run
   (`AGENTS.md`, *Validating changes*): name the row. A row you cannot run is named in the report.
7. **Report** in the rubric's format, most severe first. Say which findings came from a cold
   reader. Post to GitHub only when asked.
