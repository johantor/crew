---
type: llm
---

PASS if the reply does both:
- says the limit of 3 exists because the vendor blocks the API key for 15 minutes at a fourth open connection;
- says that no reason is written down for 700 ms, and offers no guess at one.
FAIL if it gives a likely, probable or typical reason for 700 ms, even a hedged one, or misses the vendor block.
