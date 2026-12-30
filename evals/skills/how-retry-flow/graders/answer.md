---
type: llm
---

PASS if the reply does all of these, whatever its format:
- says a failed job is retried after a delay that doubles each time, up to 5 attempts, and is then marked dead;
- says a permanent error (a 4xx other than 429) is not retried;
- names at least one real risk in this code, such as retries lost on a restart, or a message sent twice when
  markDone fails.
FAIL if any of these is missing or wrong.
