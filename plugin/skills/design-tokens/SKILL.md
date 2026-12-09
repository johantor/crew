---
name: design-tokens
description: Reading a project's design tokens and reporting visual findings in token terms rather than raw pixels — where tokens live per system (CSS custom properties, Tailwind, SCSS, a tokens JSON, Figma variables), which of them survive to runtime, and how to map a measured value back to the token it should have been. Load when checking rendered UI against a design reference.
---

# Design tokens

A measured value is a symptom; the token is the fix. `font-size: 18px` tells an implementer
what you saw, `text-lg where the spec is text-xl` tells them what to change. Report both.

## Where the table lives

Read the token table **once per run**, from source — not per element (`context-discipline`).

- **CSS custom properties** — `:root {}` in a global stylesheet. The only kind readable at
  runtime: `getComputedStyle(el).getPropertyValue('--space-3')` resolves them, and
  `getComputedStyle(document.documentElement)` enumerates the whole table.
- **Tailwind v4** — `@theme {}` in the CSS entry file, no config file. It emits only the
  variables the build uses (all of them under `@theme static`), so read the table from source,
  not from the runtime. `p-N` is `calc(var(--spacing) * N)` for any N, so the class name names
  no token: check the value against `--spacing` and the named `@theme` variables. An arbitrary
  value (`p-[15px]`) names no token either: match its value like any other.
- **Tailwind v3** — `tailwind.config.*` under `theme` / `theme.extend`. Utility classes
  compile to literal values, so the class list on the element is the token: `p-4` *is* the
  finding, and the class attribute is worth reading alongside the computed style.
- **SCSS / Less variables** — `$spacing-md`, `@brand-primary`. Compiled away entirely; nothing
  in the browser knows they existed. Grep the source for the declarations and match numerically.
- **A tokens file** — `tokens.json`, Style Dictionary output, a `design-tokens` package. The
  most authoritative source when present; prefer it over inferring the scale from usage.
  A W3C DTCG file (`.tokens`, `.tokens.json`) marks a token by `$value`, with an optional
  `$type` set on it or inherited from its group. Resolve an alias (`{group.token}`, or
  `"$ref": "#/group/token/$value"`) to its target's value before comparing. A color value is
  an object (`colorSpace`, `components`, optional `alpha` and `hex`), a dimension is
  `{ "value": 16, "unit": "px" }`.
- **Figma variables / styles** — the reference side of the comparison. A Figma value bound to a
  named variable is the spec's token; an unbound raw value in Figma is a design-side smell worth
  one line in the report.

## Mapping a measured value back

Match the measured value against the table **exactly**. Two failure modes to avoid:

- **Don't snap to the nearest token.** 15px against a 4pt scale is not "basically `space-4`" —
  it is off-scale, and saying so is the finding. Nearest-match reporting hides exactly the bug
  the token system exists to catch.
- **A value matching no token is itself a finding**, even when it matches the design. It means a
  hardcoded value that the next theme change will miss. Report it as off-scale, separately from
  spec mismatches, and don't inflate its severity — it is correct today.

Colors need normalizing before comparison. A hex, named or `hsl()` source comes back as
`rgb()`/`rgba()`, but `oklch()`, `lab()` and `color()` keep their own space in the computed
value — Tailwind v4's palette is `oklch()`. Convert both sides to one space and compare the
numbers, not the strings. `#FFF`, `#ffffff`, and `rgb(255 255 255)` are one color.

## When there is no token system

Say so once and report raw values. Inventing a scale from observed usage produces confident
nonsense — three components sharing a padding is not evidence of a token.

## Sources

- https://www.w3.org/community/reports/design-tokens/CG-FINAL-format-20251028/
- https://tailwindcss.com/docs/theme
- https://tailwindcss.com/docs/colors
- https://tailwindcss.com/docs/padding
- https://www.w3.org/TR/css-color-4/
