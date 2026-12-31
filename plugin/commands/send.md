---
description: "Sends an approved crew plan to your factory site, which builds it unattended, instead of building it here. Asks before it sends."
---

Hand a plan nobody has started on to the factory ([johantor/factory](https://github.com/johantor/factory)).
Run this flow yourself, in this session: launch no agent, build nothing, and push nothing. Load
the `operator-voice` skill with the Skill tool first, and speak to the user as it says.

`$ARGUMENTS` may name a plan (a path, or its feature) and `repo=<name>`, the factory's name for
this repository.

1. **Find the plan**: the one `$ARGUMENTS` names, else the one made in this session, else the only
   `plan-*.md` with nothing but `pending` steps and no `sent:` in the plan directory
   (`planDirectory` in `.claude/crew.md`, or `.crew/plans/` when unset). Several fit → ask which.
   None → stop, and say that `/crew:feature` or `lead` makes one, up to its plan checkpoint. In plan
   mode there is no file yet: stop, and ask the user to leave it with Shift+Tab, without approving
   the plan (approving starts the build here), and to run this again. Then write the plan they saw
   to `<plan-dir>/plan-<feature>.md`, in the schema of `${CLAUDE_PLUGIN_ROOT}/agents/lead.md`.
2. **Name the repository**: `bash "${CLAUDE_PLUGIN_ROOT}/scripts/factory.sh" repo "$(git remote
   get-url origin)" [<name>]`, with the name from `repo=` when given. It prints the name, the branch
   the factory builds from, and its tracker, with `-` for what it cannot read. On exit 5, stop, show
   the names it lists, and ask for a rerun with `repo=<name>`. Never pick one that only looks right.
3. **Check the plan.** Stop, and say why, when:
   - a step is not `pending`: the factory starts from the base branch, so that step's work would be
     missing;
   - the header has `sent:`: the factory already has it. Go on only when the user asks to send it
     again; the script leaves the line out of what it sends;
   - the header has `hold: on`: a run that commits nothing gives the factory nothing to deliver;
   - step 2 printed a branch, and the plan's `base-branch:` is another: the factory ignores the
     plan's;
   - after `git fetch origin <base>`, that branch is not on the remote, has no `.claude/crew.md`
     (`git cat-file -e origin/<base>:.claude/crew.md`), or lacks commits the local one has: the
     factory clones from the remote, and refuses a repository without that file.
4. **Write the task text** to `brief-<feature>.md` beside the plan: the request as the user gave it,
   with what they decided since. Its first line is the title the factory shows. When the plan was
   made in another session, take the text from the plan, and tell the user, not the factory, that
   you did. Send the number of the `work-item:` too when it is in the tracker step 2 printed: `#<n>`
   or an address in this repository for `github`, `AB#<n>`, a bare number or an address in this
   project for `azure`. The factory links and comments on that number, so send none when the tracker differs or
   is `-`: the reference stays in the text.
5. **Ask** with `AskUserQuestion` whether to send it. Show the site's address (`CREW_FACTORY_URL`),
   the repository, the base branch, the steps, the task text and the work item. When step 2 printed
   `-` for the branch, say that the factory builds from the one in its own settings, which you could
   not check. Say that the run uses their Claude plan or costs money, that nobody can answer
   questions while it builds, and, when this branch has commits or changes the remote base lacks,
   that the factory will not have them. You cannot ask (`operator-voice`) → send nothing, and say so.
6. **Send** after a yes: `bash "${CLAUDE_PLUGIN_ROOT}/scripts/factory.sh" send <repo> <plan>
   <brief> [<number>]`. It prints the item's id. Then put `sent: <site> <id>` in the plan's header with
   `Edit`, in place of an earlier one, so nobody builds it twice, and report the id and the site's address. The site has no
   address for a single item.

The script names each failure on stderr: relay it, and never work around it. Exit 3 means
`CREW_FACTORY_URL` or `CREW_FACTORY_KEY` is missing where Claude Code was started. Never ask for the
key in chat, and never read it from a file. When a send got no answer, look at the site before you
send again: the plan may be in the queue.
