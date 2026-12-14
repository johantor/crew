---
name: seo
description: "Search-engine optimization for a public website: meta tags, canonical URLs, hreflang, structured data (JSON-LD), sitemaps, and headless/CMS pitfalls. Load when you write or review page metadata, routing, page templates or copy on a public site."
---

# SEO

A page is found only when a crawler can fetch it, understand it and pick the right URL for it.
Most SEO defects are a wrong default, not a missing trick.

## Per page

- **Title**: unique per page, the page's subject first and the site name last, about 50–60
  characters before a search result cuts it.
- **Meta description**: unique, a summary that makes someone click, about 150–160 characters.
  Search engines may rewrite it; a missing one is still a defect.
- **One `h1`** that names the page, and headings in order (`h2` under `h1`, no skipped level).
  Headings are structure, not styling.
- **Link text** names the target ("Pricing for teams", not "Read more"). An image link's `alt`
  is its link text.
- **Image `alt`** says what the image shows; a decorative image has `alt=""`.
- **Language**: `<html lang>` matches the page's locale.

## Indexing

- **Canonical**: every indexable page has a `<link rel="canonical">` to its own clean,
  absolute URL (no tracking parameters, no session IDs, one trailing-slash form). Filter,
  sort and paging variants point to the right canonical, never all to page 1.
- **Robots**: `noindex` only on purpose (search results, preview, thank-you pages, staging).
  A preview or staging host must never be indexable, and the production host must never ship
  the staging `noindex`. `robots.txt` blocks crawling, not indexing: a page that must stay out
  of search needs `noindex` and must stay crawlable.
- **Status codes**: a missing page returns 404 (not a 200 "not found" page); a moved page
  returns 301 to its new URL, in one hop.
- **Sitemap**: lists only canonical, indexable, 200 URLs, with `lastmod` from the content's
  real change date. A CMS generates it from published content, never from a static file.

## Locales

- **hreflang**: each locale variant lists every variant, itself included, with absolute URLs,
  plus `x-default`. The links are reciprocal: a one-way link is ignored.
- One URL per locale (`/sv/…`, `sv.example.com`), never a locale chosen by cookie or
  `Accept-Language` on the same URL.

## Structured data and sharing

- JSON-LD in the page, matching visible content: `Organization`, `BreadcrumbList`, `Article`,
  `Product` with `Offer`. Use only types in Google's current search gallery: Google drops a
  rich result now and then, and markup for a dropped one earns nothing. Markup that claims what
  the page does not show is a policy violation, not a bonus.
- Open Graph and Twitter tags: `og:title`, `og:description`, `og:image` (absolute URL, about
  1200×630), `og:url` equal to the canonical.

## AI Overviews and AI Mode

- Google's AI features use the Search controls: `nosnippet` or `max-snippet:0` keeps a page's
  text from being a direct input, `data-nosnippet` keeps one passage out, and `noindex` removes
  the page from Search and its AI features. A positive `max-snippet` only caps the text, and
  `-1` allows all of it.
- `Google-Extended` in `robots.txt` does not affect Search or its AI features, and Google Search
  does not read `llms.txt`.
- No special markup, AI text file or chunking is needed: a page that is good for Search is good
  for its AI features.

## Headless and CMS-driven sites

- Metadata must be in the server-rendered HTML. A title set only in client JavaScript is seen
  late or not at all.
- Editor fields drive SEO: give each page type a title, description, `noindex` and share-image
  field with sensible fallbacks (page name → title, teaser → description), and never index
  the fallback as a duplicate.
- Next.js: use the `metadata` export or `generateMetadata`, `alternates.canonical` and
  `alternates.languages`; generate `sitemap.ts` and `robots.ts` from the content source.
- Optimizely: a page's URL comes from its route segment; a rename changes the URL, so the old
  URL needs a redirect. Never index the edit or preview host.

## Review checks

Fetch the HTML as a crawler gets it (no JavaScript) and check: title, description, canonical,
robots, hreflang, `h1`, JSON-LD validity, and the status code. A changed route needs a
redirect from the old URL.

## Sources

- https://developers.google.com/search/docs/appearance/snippet.md
- https://developers.google.com/search/docs/crawling-indexing/consolidate-duplicate-urls.md
- https://developers.google.com/search/docs/crawling-indexing/robots-meta-tag.md
- https://developers.google.com/search/docs/crawling-indexing/robots/intro.md
- https://developers.google.com/search/docs/crawling-indexing/sitemaps/build-sitemap.md
- https://developers.google.com/search/docs/specialty/international/localized-versions.md
- https://developers.google.com/search/docs/appearance/structured-data/search-gallery.md
- https://developers.google.com/search/docs/fundamentals/gen-ai-controls.md
- https://developers.google.com/search/docs/fundamentals/ai-optimization-guide.md
- https://ogp.me/
- https://nextjs.org/docs/app/api-reference/functions/generate-metadata.md

Google's rich-result gallery, robots controls and AI-feature guidance change often: re-check them
before you rely on one.
