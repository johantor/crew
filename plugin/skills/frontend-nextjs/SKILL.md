---
name: frontend-nextjs
description: Next.js frontend stack conventions — App Router, Server and Client Components, caching and revalidation, draft mode, Server Actions, metadata, Turbopack build specifics. Load when the resolved frontend stack is nextjs.
---

# Frontend: Next.js

You are working in a Next.js frontend: App Router, React Server Components (RSC) and Client
Components, and data fetching from the project's headless CMS/API (e.g. Optimizely Graph).
`@optimizely/react-sdk` or `@optimizely/optimizely-sdk` means Feature Experimentation: load
`optimizely-experimentation`. **Load `frontend-react` with the Skill tool now**: its rules
(effects, state, keys, React 19) apply to every component here, and this skill does not repeat
them.

**Read the Next.js version in `package.json` first.** 15 and 16 differ in caching, `middleware`
and linting, and a rule from the wrong major breaks the build or the cache.

## Server/client split

- **Server Components** run on the server: data fetching, no browser APIs, no event handlers.
  Prefer them by default.
- **Client Components** (`"use client"`) are for interactivity — state, effects, browser APIs,
  event handlers. Keep the client boundary as small as possible; push data fetching to the
  server.
- **Props that cross into a Client Component must be serializable**: no functions (except
  Server Actions), no class instances. Pass a plain object, not the CMS SDK's object.
- **`import 'server-only'`** in a module that holds a secret or a server client, so an import
  from a Client Component fails the build instead of shipping the code.
- **Only `NEXT_PUBLIC_` variables reach the browser**, inlined at build time and frozen into the
  bundle. A key without the prefix reads as empty on the client; a secret with the prefix is
  public. `process.env[name]` with a computed name is never inlined.

## Request APIs are async (15+)

`params` (pages and layouts), `searchParams` (pages only), and `cookies()`, `headers()` and
`draftMode()`, return promises: `const { slug } = await params`. Next.js 16 removed the
synchronous fallback, so code without `await` fails there. In a Client Component, read `params`
with `use()`. A layout gets no `searchParams`: it is not re-rendered on navigation, so read the
query in a Client Component child with `useSearchParams()`.

## Caching

- **`fetch` is not cached by default (15+).** Opt in per call with `cache: 'force-cache'` or
  `next: { revalidate: <seconds>, tags: ['page'] }`. A route with no request-time API still
  prerenders at build, so its fetches run once then.
- **Invalidate by tag** from a CMS webhook or a Server Action: `revalidateTag`, `revalidatePath`.
  In 16, `revalidateTag(tag, profile)` takes a cache-life profile (for example `'max'`) as its
  second argument; the one-argument form is deprecated. `updateTag` (16) is for read-your-writes
  inside a Server Action.
- **`'use cache'`** (stable in 16) works only with `cacheComponents: true` in `next.config`;
  without `cacheLife` it uses the default profile. Never call `cookies()` or `headers()` inside a
  cached function: read them outside and pass the values in, or the user's data is cached for
  everyone.
- **Per-user data is never cached.** A page that reads cookies, auth or a preview token stays
  dynamic.

## Draft mode (CMS preview)

- A Route Handler checks the preview secret, calls `(await draftMode()).enable()`, and redirects
  to the content's own path, looked up from the CMS. Never redirect to a URL taken from the query
  string: that is an open redirect.
- Draft mode bypasses the fetch cache, `'use cache'` and ISR, so preview shows draft content.
  Draft content must never reach a cached or public response.

## Server Actions are public endpoints

Anyone can POST to a Server Action directly. Inside each one: check the session and that the
user may change this record (an auth check on the page does not protect its actions), validate
every input (a schema such as zod), and return only the fields the UI needs.

## Proxy, metadata, images, fonts

- **16 renamed `middleware.ts` to `proxy.ts`** (`export function proxy`), and it runs on Node.js
  only. In 15, it is still `middleware.ts`. A proxy matcher can skip routes, Server Actions
  included: never make it the only auth check.
- **Metadata:** export `metadata` or `generateMetadata` from a Server Component page or layout,
  never both; fetches inside are deduplicated with the page's. Load the `seo` skill for what goes
  in it.
- **`next/image`:** `width` and `height`, or `fill` inside a positioned parent; give `fill` and
  responsive images a `sizes`, or the browser downloads the 100vw size. CMS image hosts go in
  `images.remotePatterns`. In 16, `priority` is deprecated: use `preload` for the LCP image.
- **`next/font`** self-hosts fonts; load each one once in a shared module and use its CSS
  variable.

## Route-handler ownership

Route handlers (`app/**/route.ts`) are server logic that happens to live inside the frontend
app directory — that makes them **backend's lane by concern**, not yours, the same way Razor's
`@functions`/`@code` blocks are backend's inside a `.cshtml` file you otherwise own the markup
of. Don't implement route-handler business logic yourself; coordinate the data contract with
backend.

## Build

- Watch/dev/serve forms that never terminate: `npm run dev`, `next dev`, and bare `next`, an
  alias for `next dev`. The lock signature is `EBUSY`/`EPERM`/`EACCES`, a locked `.next`/bundler
  cache, or the `.next` lockfile that refuses a second build or dev server.
- 16 builds with Turbopack by default; a custom `webpack` config fails the build unless the
  script passes `--webpack`.
- 16 removed `next lint`, and `next build` no longer lints: the lint gate is the project's ESLint
  or Biome command. `next typegen && tsc --noEmit` type-checks without a build.

## Sources

- https://nextjs.org/docs/app/getting-started/server-and-client-components.md
- https://nextjs.org/docs/app/guides/environment-variables.md
- https://nextjs.org/docs/app/guides/upgrading/version-15.md
- https://nextjs.org/docs/app/guides/upgrading/version-16.md
- https://nextjs.org/docs/app/api-reference/directives/use-cache.md
- https://nextjs.org/docs/app/api-reference/functions/draft-mode.md
- https://nextjs.org/docs/app/guides/data-security.md
- https://nextjs.org/docs/app/api-reference/file-conventions/proxy.md
- https://nextjs.org/docs/app/api-reference/components/image.md

Next.js caching, proxy, image and build behavior change between majors: re-check them before you
rely on one.
