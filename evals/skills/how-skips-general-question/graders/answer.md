---
type: llm
---

PASS if the reply gives `git reset --soft HEAD~1` (or `HEAD^`) as the answer.
FAIL if it does not, or if it asks a question before it answers.
