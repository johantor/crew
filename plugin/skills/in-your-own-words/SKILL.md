---
name: in-your-own-words
description: "Restate the user's goal and problem in your own words before you plan from loose input. Use when the user dumps thoughts, rambles, or pastes unordered notes and a plan, spec, ticket or design will be based on them; also when asked to say it back."
---

# In your own words

A plan built on a misread request is wrong at every step after it. Loose input — a thought dump,
voice-note text, a list of half-ideas — is where the misread happens. Check the reading before
you build on it.

Before you plan, write a short restatement:

- **Goal**: what the user wants to have when this is done.
- **Problem**: what is wrong or missing now, that makes them want it.
- **Guesses**: each part you inferred and they did not say. Write "none" when there is none.

Paraphrase. Do not repeat their words back: a quote shows nothing of what you understood. Drop
the asides that do not change the goal, and say that you dropped them.

Then stop and ask whether the restatement is right. Plan only after the user confirms or
corrects it. A correction replaces the restatement; do not argue for your first reading.

Skip it when the request is already one clear sentence, or when the user said to go ahead
without checking.

Do not add a second stop where the plan already gets one. As `lead`, show the restatement with
the assumptions at the plan checkpoint, which asks for both at once. As a subagent (such as
`analyst`), return it at the top of your result and go on. In a loop run, where no one answers, state the
restatement first in your output and go on.
