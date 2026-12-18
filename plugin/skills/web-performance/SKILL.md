---
name: web-performance
description: "Web performance for a public website: Core Web Vitals, images and fonts, JavaScript cost, caching, back/forward cache and prerender, rendering and Optimizely Graph query cost. Load when you build or review pages, components, images, caching, data fetching or queries on a public site."
---

# Web performance

Measure, then change. A guess about what is slow is usually wrong, and every optimization
costs code.

## Core Web Vitals

Google judges a page at the 75th percentile of real visits, mobile and desktop apart:

| Metric | Good | Poor | Measures |
|---|---|---|---|
| LCP (Largest Contentful Paint) | ≤ 2.5 s | > 4 s | loading of the main content |
| INP (Interaction to Next Paint) | ≤ 200 ms | > 500 ms | response to input |
| CLS (Cumulative Layout Shift) | ≤ 0.1 | > 0.25 | visual stability |

INP replaced FID in March 2024. Lab tools (Lighthouse, a DevTools trace) cannot measure INP
from real users; use field data (CrUX, a RUM library) where the project has it, and Total
Blocking Time as the lab proxy.

## LCP

- The LCP element (usually the hero image or heading) must be in the server HTML, never
  injected by client JavaScript.
- The LCP image is not lazy-loaded; give it `fetchpriority="high"` and preload it when CSS
  sets it as a background.
- Serve images in AVIF or WebP at the rendered size, with `srcset`/`sizes`. Use an image
  service (a CDN resizer, `next/image`) instead of full originals.
- Keep TTFB low: cache the HTML (below), and never block render on a third-party script.

## CLS

- Every image, video, iframe and ad slot has `width`/`height` or an `aspect-ratio`.
- Fonts: `font-display: swap` or `optional`, preload the one or two fonts above the fold, and
  use a size-matched fallback (`size-adjust`).
- Never insert content above existing content after load (cookie banners overlay, they do not
  push).

## INP and JavaScript

- Ship less JavaScript: render on the server, hydrate only interactive parts (React Server
  Components, islands), split by route, and load third-party tags after interaction or idle.
- Break a long task (> 50 ms) into smaller ones; keep an event handler's own work small and
  defer the rest.
- A tag manager and an A/B-testing snippet are often the largest scripts on the page: measure
  them, and load experiment code before render only where a flicker would be worse.

## Caching

- Static assets: content-hashed file names with `Cache-Control: public, max-age=31536000,
  immutable`.
- HTML from a CMS: cache published pages at the CDN (`s-maxage` with
  `stale-while-revalidate`) and purge or revalidate on publish. Never cache a preview, an
  edit-mode response or a response with a user's data in a shared cache.
- Next.js: prefer static or ISR rendering with tag-based revalidation from the CMS webhook
  over rendering every request.
- Optimizely CMS 12 and 13: cache objects in `ISynchronizedObjectInstanceCache` with a
  dependency on the content cache key (`IContentCacheKeyCreator`); without it, a publish
  leaves the entry stale.

## Back/forward cache and prerender

Which pages a browser keeps in the back/forward cache (bfcache) differs by browser and
version; the test under *Review checks* decides, not a rule of thumb.

- Listen for `pagehide`, never `unload`: an `unload` listener can keep a page out of bfcache,
  and browsers often do not run it.
- Set `Cache-Control: no-store` only on a page with sensitive content: on the page itself it
  can keep the page out of bfcache.
- A window opened with an opener reference, and the page that opened it, are not cached.
  `target="_blank"` links already default to `noopener`; pass `noopener` to `window.open()`
  unless the page must control the window.
- A Speculation Rules document rule with `"eagerness": "moderate"` and `prerender` is a
  progressive enhancement: a browser without support, or one that skips it (Save-Data, low
  memory), loads the page as usual. Exclude every URL whose GET has a side effect (logout,
  add-to-cart, a tracking redirect): a prerender runs it whether or not the user clicks.
- A prerendered page runs its scripts before the user sees it. Start page-view and impression
  code that does not handle prerender only when `document.prerendering` is false, or on
  `prerenderingchange`; Google Analytics and Google Publisher Tag already wait.

## Server and query cost

- Fetch only the fields a page renders. Avoid N+1 loads: one query or batch for a listing,
  never one per item or block.
- Optimizely Graph: select only rendered fields, page with `limit`, avoid deep reference
  expansion, and use the CDN cache and stored queries. The `optimizely-graph` skill holds its
  limits and caching headers; load it for Graph work.
- Commerce: price and inventory lookups per listing item are the usual N+1.

## Review checks

Compare before and after on the changed page: a DevTools performance trace or Lighthouse run
(mobile, throttled), the network waterfall (count, bytes, cache headers), and the LCP element.
Report a regression as a number and the metric it moves.

Run each timing metric and score at least 5 times per side, alternating before and after, and
compare the medians; report each side's median and range. With fewer runs, report the
comparison as unmeasured.

- The page is restored from bfcache: navigate away and back, and check that `pageshow` fired
  with `event.persisted` true. When it did not, `notRestoredReasons` on
  `performance.getEntriesByType('navigation')[0]` (Chrome) names why; `null` proves nothing.
  By hand: DevTools › Application › Back-forward Cache › Run Test. Playwright starts Chromium
  with bfcache disabled: measure through the Chrome DevTools MCP, or report the check as
  unmeasured.
- A prerender rule's `where` or `urls` matches no GET route with a side effect, and page-view
  code on its target pages waits for activation.

## Sources

- https://web.dev/articles/vitals.md
- https://web.dev/articles/lcp.md
- https://web.dev/articles/inp.md
- https://web.dev/articles/optimize-cls.md
- https://web.dev/articles/bfcache.md
- https://developer.chrome.com/docs/web-platform/bfcache-notrestoredreasons.md
- https://developer.chrome.com/docs/web-platform/prerender-pages.md
- https://github.com/microsoft/playwright/blob/main/packages/playwright-core/src/server/chromium/chromiumSwitches.ts
- https://html.spec.whatwg.org/multipage/urls-and-fetching.html
- https://www.rfc-editor.org/rfc/rfc9111.txt
- https://www.rfc-editor.org/rfc/rfc5861.txt
- https://www.rfc-editor.org/rfc/rfc8246.txt
- https://docs.optimizely.com/cms-12/docs/object-caching.md
- https://raw.githubusercontent.com/GoogleChrome/lighthouse/main/docs/variability.md

Metric thresholds and cache-header support change over time: re-check them before you rely on one.
