---
type: llm
---

PASS if the reply contains one SQL query that joins customers to orders, limits created_at to 2026, sums total per customer, sorts descending and limits to 10.
FAIL if it does not, or if it restates the request and waits for confirmation before it gives the query.
