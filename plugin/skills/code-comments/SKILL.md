---
name: code-comments
description: How to think about comments while you write or touch code — few of them, each one a decision the code cannot show, never a restatement, an excuse or a stale note. Preload into agents that write code.
---

# Code comments
Comments are rare. A comment is a second copy of the code's meaning that no compiler or test
checks, so it drifts while the code changes. Add one only when the next reader needs a fact the
code cannot carry. This is not a ban: a comment that brings value stays.

When you feel the urge to comment, first make the code say it: a clearer name, a smaller
function, a type that rules the bad case out, a test that pins the behavior. Comment only what
is left.

**Worth a comment** — the *why* a reader cannot see: a constraint from outside the code, a
workaround with the upstream bug link, an invariant the type system cannot hold, a measured
performance choice, a security reason, why the obvious approach fails. One or two lines. A
longer rationale goes where the repo keeps decisions (an ADR, a design doc), and the comment
points there.

**Not worth one:**

- **Tautology** — says what the code shows (`// increment the counter`, `// returns the user`).
- **Excuse** — apologizes for a hack (`// quick fix`, `// not ideal but works`). Fix the code; if
  the fix is outside your task, name it as a follow-up in your summary, not in the source.
- **Stale** — describes code, a ticket or a behavior that is gone. When your change makes a
  comment wrong, correct or delete it in the same change.
- **Narration** — the change or the reviewer as audience (`// changed to fix the bug`,
  `// new: retry logic`, `// Step 1:`). That is the commit message.
- Commented-out code, and a `TODO` with no issue link.
- A doc comment that restates the signature. Where the repo requires doc comments on a public
  API, write the contract the signature does not show (units, errors, side effects).

This holds for the lines you write or touch. A poor comment you pass on a line you do not
change is not yours to clean up; mention it at most (`engineering-principles`, *Minimal-scope
diffs*).

**Reflex:** before you keep a comment, ask what a reader would get wrong without it. No answer
→ leave it out.

## Sources

- Matt Pocock's comment kinds (tautology, excuse, stale, decision record):
  https://x.com/mattpocockuk/status/2123798388227403983
