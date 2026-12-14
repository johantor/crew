---
name: accessibility
description: "Web accessibility to WCAG 2.2 level AA, the bar of the European Accessibility Act (EN 301 549) for public sites and e-commerce in the EU. Load when you build, specify or review markup, components, styles or copy."
---

# Accessibility

The target is **WCAG 2.2 level AA**. In the EU, the European Accessibility Act applies to
e-commerce and many consumer services from 28 June 2025. Its standard, EN 301 549 V4.1.1
(ETSI, August 2026), follows WCAG 2.2 AA and maps to the Act in Annex ZB. It gives a
presumption of conformity only once cited in the Official Journal, which is pending; until
then V3.2.1 stays the cited version (Web Accessibility Directive). Treat an AA failure as a
defect.

## Semantics first

- Use the native element: `<button>` for an action, `<a href>` for navigation, `<label>` for a
  field, `<table>` for tabular data, a list for a list. ARIA fixes what HTML cannot express; a
  wrong role is worse than none.
- A way to bypass repeated blocks (2.4.1): landmarks (`<main>`, `<header>`, `<nav>`,
  `<footer>`, each `<nav>` labelled when there are several), headings, or a skip link.
- Headings and lists in the markup match the visual structure (1.3.1).
- Help that repeats across pages (contact details, a contact form, a chat, a help link) sits
  in the same order relative to the other content on each page (3.2.6, A, new in 2.2).
- Recommended, not required by WCAG (report as a Warning): a skip link, one `h1` per page, and
  no skipped heading level.
- `<html lang>` is set, and a passage in another language has its own `lang`.

## Names and alternatives

- Every control has an accessible name that matches its visible label (2.5.3). An icon-only
  button gets `aria-label` or visually hidden text.
- Images: `alt` says what the image conveys; decorative images get `alt=""`. A chart or diagram
  needs its data in text too.
- Video has captions; audio has a transcript.

## Keyboard and focus

- Everything works with the keyboard alone, in a logical order, with no trap.
- Focus is always visible (2.4.7). A focused element is not entirely hidden by author content
  such as a sticky header or a cookie banner (2.4.11, AA, new in 2.2). Fully visible is 2.4.12,
  AAA: report a partial overlap as a Warning at most.
- A dialog moves focus in, keeps it in, closes on Escape and returns focus to its trigger. A
  menu or disclosure sets `aria-expanded`.
- Never remove an outline without a visible replacement.

## Visual

- Contrast: text 4.5:1, large text (24px, or 18.66px bold) 3:1, UI parts and focus indicators
  3:1 (1.4.3, 1.4.11).
- Never convey meaning by color alone (1.4.1).
- Reflow at 320 CSS px without horizontal scrolling (1.4.10); text resizes to 200% (1.4.4).
- Target size at least 24×24 CSS px, or enough spacing (2.5.8, AA, new in 2.2). Exempt: a
  link inline in text, a browser-default control, a target with an equivalent that passes, and
  a size that is essential.
- Anything done by dragging (a slider, a sortable list, a map pan) also works with single
  clicks or taps, such as arrow buttons or a move menu (2.5.7, AA, new in 2.2). Exempt:
  dragging that is essential, and dragging the browser provides unmodified, such as a native
  `<textarea>` resize handle.
- Respect `prefers-reduced-motion`; nothing flashes more than 3 times a second; auto-playing
  motion longer than 5 seconds can be paused.

## Forms

- Each field has a visible `<label>`; group related fields with `<fieldset>`/`<legend>`.
- Use `autocomplete` tokens for personal data (1.3.5).
- An error names the field and says how to fix it, in text, linked to the field with
  `aria-describedby`; move focus to the first error or an error summary on submit.
- Never ask for the same information twice in one process: fill it in or offer it to select
  (3.3.7, A, new in 2.2).
- A login offers an option without a cognitive test such as recalling a password or solving a
  puzzle (3.3.8, AA, new in 2.2). Do not block paste in a password or code field, and give
  the fields `autocomplete` tokens (`username`, `current-password`, `one-time-code`) so a
  password manager can fill them.
- A status message (added to cart, results updated) is announced with a live region
  (4.1.3).

## CMS content

Editors create much of the content. Give an image field an alt-text field (required unless
marked decorative), keep heading levels in a rich-text editor's options, and make a block's
heading level configurable when it can sit at different depths.

## Testing

- Automated checks (axe-core through Playwright or Cypress, Lighthouse) find a minority of
  issues. Use them as a floor, not a pass.
- Then check by hand: keyboard-only through the changed flow, zoom to 200% and 400%, and the
  accessibility tree (names, roles, states) through the browser's tools or a browser MCP.
- Report each finding with its success criterion number (`WCAG 1.4.3`).

## Sources

- https://www.w3.org/TR/WCAG22/
- https://www.w3.org/WAI/standards-guidelines/wcag/new-in-22/
- https://www.w3.org/WAI/ARIA/apg/patterns/dialog-modal/
- https://www.etsi.org/deliver/etsi_en/301500_301599/301549/04.01.01_60/en_301549v040101p.pdf

The EN 301 549 version cited in the Official Journal and the WCAG 2.2 criteria levels can change:
re-check them before you rely on one.
