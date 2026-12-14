---
name: frontend-react
description: React frontend stack conventions — React 18 and 19, effects, state, Redux slices and selectors, vanilla JS, HTML, SCSS/CSS, Vite/npm build specifics. Load when the resolved frontend stack is react.
---

# Frontend: React

You are working in a React frontend: React components, Redux (slices/selectors), vanilla JS,
HTML, and SCSS/CSS.

Search the repo yourself for Optimizely markers. `@optimizely/react-sdk` or
`@optimizely/optimizely-sdk` means Feature Experimentation: load `optimizely-experimentation`.
`@insite/client-framework`, `@insite/mobius` or `src/FrontEnd/modules/blueprints/` means the
Configured Commerce Spire front end: load `optimizely-commerce-configured`.

Read the React version in `package.json` first: the 19 rules below do not apply to 18.

## Effects: most code does not need one

- **Derive, do not store.** A value you can compute from props or state is computed during
  render, not kept in state and synced with an effect. Wrap it in `useMemo` only when the
  computation is measurably slow.
- **Events go in handlers.** Code that runs because the user did something (submit, click,
  notify the parent) belongs in the event handler. An effect is for code that runs because the
  component is on screen: a subscription, a connection, syncing with a non-React widget.
- **No effect chains.** One effect that sets state that triggers another is a render waterfall:
  compute the result in the handler or during render.
- **Reset state with `key`**: `<Profile key={userId} />` gives a new user fresh state; an effect
  that clears state on a prop change renders stale data first.
- **A fetch in an effect needs a cleanup** that ignores a stale response (an `ignore` flag or an
  `AbortController`), or a fast click shows the wrong result. Prefer the project's data layer
  (RTK Query, React Query, the framework's loader) over a hand-written fetch effect.
- **StrictMode runs every effect twice in development** (setup, cleanup, setup). An effect that
  breaks on the second run is missing its cleanup; do not remove StrictMode to hide it.

## State and lists

- **State lives in the lowest common parent** of the components that read it. Lift it only as
  high as needed; put it in Redux only when distant parts of the app share it. Server data
  belongs in the data layer's cache, not copied into Redux.
- **Redux:** one slice per domain, logic in reducers, components read through selectors
  (`createSelector` for derived data, so a new array does not re-render every reader). Never
  mutate state outside an RTK reducer.
- **Keys are stable IDs from the data**, unique among siblings. An index breaks state and focus
  when the list is sorted, filtered or edited; a key made during render (`Math.random()`)
  recreates the DOM every render.

## React 19

- `ref` is a prop on function components: new code does not need `forwardRef`.
- `<form action={fn}>` with `useActionState` for the pending state and the result, and
  `useFormStatus` in a child button. `useOptimistic` shows the expected result while the action
  runs and reverts if it fails.
- `use(promise)` reads a promise inside Suspense; the promise must come from outside render (a
  loader, a cache, a prop), never be created in the component.
- `<Context value={...}>` works as the provider.

## Memoization and the compiler

- With the React Compiler on (`babel-plugin-react-compiler`, or `reactCompiler: true` in Next.js),
  it memoizes for you: do not add `useMemo`/`useCallback`/`memo` to new code, and leave existing
  ones in place unless you test the change.
- Without it, memoize only what a measurement shows: an expensive calculation, or a prop to a
  `memo` child that re-renders for nothing. A `useCallback` passed to a plain element saves
  nothing.

## Markup

- Semantic elements first: a `<button>` for an action, an `<a href>` for navigation, a `<label>`
  for each input. A `div` with `onClick` has no keyboard or screen-reader support. The
  `accessibility` skill sets the bar.
- Text the user reads comes from the CMS or the project's resource files, not literals in JSX.

## Build

Watch/dev/serve forms that never terminate: `npm run dev`, `vite`, `tsc --watch`. The lock
signature is `EBUSY`/`EPERM`/`EACCES`, or a locked `dist`/bundler cache.

## Sources

- https://react.dev/learn/you-might-not-need-an-effect.md
- https://react.dev/learn/synchronizing-with-effects.md
- https://react.dev/reference/react/StrictMode.md
- https://react.dev/learn/rendering-lists.md
- https://react.dev/blog/2024/12/05/react-19.md
- https://react.dev/learn/react-compiler/installation.md
- https://redux.js.org/toolkit/usage/usage-guide
- https://redux.js.org/usage/deriving-data-selectors

React APIs, compiler setup and Redux Toolkit guidance change between majors: re-check them
before you rely on one.
