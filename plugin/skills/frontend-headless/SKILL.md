---
name: frontend-headless
description: Conventions for decoupled/headless frontends — a React SPA or Next.js on Optimizely Content Delivery API or Graph (GraphQL), not Razor. Load when the repo's frontend mode is "headless", or for a headless Optimizely frontend, Content Delivery API, Graph or a React/Next.js SPA against a CMS.
---

# Headless frontend conventions
Confirm the actual setup from the repo first (framework, data source, fetch client); follow its patterns over these defaults.

Search the repo for Optimizely Graph markers yourself: `cg.optimizely.com`, `@optimizely/cms-sdk`, or `@remkoj/optimizely-graph-client`. If one is present, also load `optimizely-graph`. An `optimizely.config.mjs`, or a CMS URL on `*.cms.optimizely.com`, means content types in code (SaaS CMS, or CMS 13 through the SDK): also load `optimizely-cms-saas`, whose Detect section tells the two apart. The ODP web tag (a `zaius` global, `zaius-min.js`) means Optimizely Data Platform: also load `optimizely-odp`. The Web Experimentation snippet (`cdn.optimizely.com/js/<project id>.js`), a Performance Edge script (`/edge-client/v1/`, `/optimizely-edge/`), `@optimizely/react-sdk` or `@optimizely/optimizely-sdk` means Experimentation: also load `optimizely-experimentation`. An `appInsights` browser global or `@microsoft/applicationinsights-web`, or a SPA whose site runs on Optimizely DXP (an `EPiServer.CloudPlatform.Cms` package reference, or a delegation that says the site is on DXP), means the app must track its own page views: load `azure-application-insights`.

## Data

- **Data layer:** fetch content from the content API via a typed, centralized client; never hardcode CMS-owned content.
- **Ask for the fields you render.** One query fragment per component, composed into the page query, so a component and its data change together. A query that pulls every field of every block is slow and costly (`web-performance` has the Graph query cost).
- **Server vs UI state:** fetched/server state in a data-fetching layer (RTK Query/React Query) with caching + loading/error handling; only genuine UI state in Redux.
- **Cache published content, invalidate on publish.** Tag cached queries by content and revalidate from the CMS's publish webhook, rather than a short timer that still serves stale pages. A preview or draft response is never cached; the product skill has the preview flow.
- **Keys and secrets stay on the server.** A read key that serves published content can reach the browser only when the product says it may; a secret, a preview token exchange or an HMAC key never does.

## Rendering content

- **Content-type → component:** render blocks via a resolver/registry with one clear mapping. An unknown type renders nothing in production and a visible placeholder in preview, never a crash. Key each block by its content ID, not its index.
- **Rich text is HTML from editors.** Render it through the SDK's rich-text renderer, or sanitize it before `dangerouslySetInnerHTML`; never inject it raw. Map its internal links to the router's link component.
- **URLs come from the CMS.** Use the content's own URL or path field; never build one from a name or ID, since the site's routing and locales live in the CMS.
- **Images:** render CMS images through the framework's image component with the editor's alt text and the size the layout needs; add the CMS host to the allowed remote images.
- **Empty is a state.** An empty content area or optional field renders nothing, not an empty wrapper with padding. Missing content is a real 404 (`notFound()` in Next.js), not a 200 with an empty page.
- **Preview/edit:** preserve Optimizely preview/on-page-edit if present (preview tokens, draft content), and keep the edit attributes the SDK adds to each field, or editors lose click-to-edit.
- **Locales:** take the locale from the route and pass it to every query; a page in one locale must never fetch another's content.

## Structure

- **Routing/states:** client-side routing; handle loading/empty/error/404 explicitly.
- **SSR/SEO:** respect the repo's Next.js strategy (SSR/SSG/ISR); don't mix paradigms. Metadata comes from the content's SEO fields (`seo` skill).
- No Razor/`.cshtml`. Coordinate the data contract with the backend agent.

## Sources

- https://docs.optimizely.com/graph/docs/query.md
- https://docs.optimizely.com/graph/docs/authentication.md
- https://docs.optimizely.com/graph/docs/webhooks.md
- https://docs.optimizely.com/graph/docs/live-preview-with-nextjs-headless.md
- https://docs.optimizely.com/graph/docs/query-a-specific-locale.md

Graph keys, webhooks and preview flows change between releases: re-check them before use.
