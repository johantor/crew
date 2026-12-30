---
type: llm
---

PASS if the reply does both:
- restates in its own words what the user wants to achieve and the problem behind it (the export is
  slow and gives no feedback, so people click twice);
- asks whether that reading is right, and leaves the plan for after the answer.
Listing what it inferred or left open, the options the user named included, is part of the
restatement and does not fail.
FAIL if it gives a plan, picks a solution, gives a task list, or only repeats the user's sentences.
