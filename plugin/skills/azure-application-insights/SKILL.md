---
name: azure-application-insights
description: Azure Application Insights conventions, above all on Optimizely DXP. Load when a project references `Microsoft.ApplicationInsights.*`, `Azure.Monitor.OpenTelemetry*`, `TelemetryClient` or `appInsights`, or a task adds logging or telemetry to a site with `EPiServer.CloudPlatform.Cms`.
---

# Azure Application Insights

On Optimizely DXP, Application Insights is set up for you, and its page views are the DXP
consumption metric. Two traps: a second Application Insights setup beside the package's, and
page views that are miscounted.

## Detect

- **DXP:** a package reference to `EPiServer.CloudPlatform.Cms` (1.x on the CMS 12 line, 13.x on
  CMS 13). It configures Application Insights for every DXP site, so the project needs no
  Application Insights registration of its own.
- **Classic SDK:** `Microsoft.ApplicationInsights.AspNetCore`, `TelemetryClient`,
  `ITelemetryInitializer`.
- **Connection string:** `APPLICATIONINSIGHTS_CONNECTION_STRING`, for either SDK.
- **Distro:** `Azure.Monitor.OpenTelemetry.AspNetCore` (or another `Azure.Monitor.OpenTelemetry*`).
- **Browser:** an `appInsights` global, or `@microsoft/applicationinsights-web`.
- Neighbours: `optimizely-cms12` / `optimizely-cms13` describe the DXP registration.

## SDK position

- The package already configures Application Insights, so on DXP the project registers no SDK
  of its own. It depends on `Microsoft.ApplicationInsights.AspNetCore` below 3.0 (13.7.1 needs
  `>= 2.23.0 && < 3.0.0`; 1.10.0 needs `>= 2.21.0 && < 3.0.0`): a 3.x reference breaks that
  constraint, so do not move to 3.x.
- Microsoft retires the classic 2.x SDK on 2027-03-31. On DXP that move is Optimizely's: read
  the package's release notes, do not make it in the project.
- Off DXP, a new app uses the Azure Monitor OpenTelemetry Distro, not the classic SDK.

## Telemetry from code

- On DXP, `ILogger` reaches Application Insights with no extra code. Only Warning and above go
  there by default. To send more, set `Logging:ApplicationInsights:LogLevel`.
- On the classic 2.x SDK, which DXP uses, add a property to every item with an
  `ITelemetryInitializer`, not per call. SDK 3.x removed that interface: on 3.x or the Distro,
  add the property as a span attribute in a `BaseProcessor<Activity>`.
- To control volume, sample. Dropping items in a telemetry processor skews counts and breaks
  correlation.

## Sampling

- The section is `EPiServer:Cms:ApplicationInsightsTelemetry`, with `DatabaseSamplingPercentage`
  (successful SQL calls to the CMS databases) and `ServiceBusSamplingPercentage`. Each takes 0 to
  100 and defaults to 5. Startup fails outside that range.
- Sampling applies to successful calls only. Application Insights receives every failed call.
- Package 1.7.2 and 1.7.3 drop all successful CMS database telemetry, with no setting to stop
  it. Use 1.7.4 or later.
- As an app setting in the PaaS portal, `__` replaces `:`:
  `EPiServer__Cms__ApplicationInsightsTelemetry__DatabaseSamplingPercentage`. The next deployment
  to that environment applies it. In code, use
  `services.Configure<ApplicationInsightsTelemetryOptions>(...)`.

## Client telemetry and page views

- **Page views count:** they are the DXP consumption metric, and bot traffic that the default
  WAF rules do not block is billable. A SPA must track its own page views, so a missed or a
  doubled call changes the count:
  `if (typeof appInsights !== 'undefined') appInsights.trackPageView({ name })`. Pass an object,
  because version 3 of the JavaScript SDK removed the `trackPageView(name)` string form.
- **How the script reaches the page:** on CMS 12, package 1.8.0 and later adds it to `<head>` on
  CMS content pages rendered with Razor. Earlier versions need
  `@Html.RequiredClientResources("Header")` in the layout. Any other page adds the JavaScript SDK
  by hand. A frontend hosted outside DXP sends its client telemetry to the DXP instance with
  that SDK.
- **`InstrumentationOptions`** (`EPiServer:Cms:Instrumentation`, or
  `services.Configure<InstrumentationOptions>(...)`):
  - `DisableCookieUsage`: stops the `ai_session` and `ai_user` cookies. Some user tracking then
    stops; page views do not.
  - `DisableAjaxTracking` and `DisableFetchTracking`: default `true` from package 1.9.0 (CMS 12)
    and 13.7.1 (CMS 13). Set them to `false` only to trace failed browser calls: they record
    every full URL and create high-volume data.
  - `DisableUnloadEvent`: stops use of the deprecated `unload` event.
- Use a connection string, not an instrumentation key. Instrumentation keys are deprecated, and
  on CMS 13, package 13.7.1 and later warns when a key is set with no connection string.

## Security

- No personal data and no secret in a custom property, a log message template or a URL. With
  Ajax and Fetch tracking on, the full URL of each request, query string included, is stored.
- The `ai_session` and `ai_user` cookies are set by the client script. Where consent is
  required and not given, set `DisableCookieUsage` to `true`.
- The API secret is shown once, is valid for 1 year, and generating again removes the earlier
  one. Keep it in a secret store. Never put it in the repo, `appsettings.json` or a log.

## Testing

- Assert on what the code logs through `ILogger` (a fake logger or a captured provider), not on
  what Application Insights receives.
- Do not send test traffic to a DXP environment's instance: its page views count as
  consumption.

## Deploy and verify

- **Access:** the Power-user, Contributor and Analytic roles all get Application Insights
  access. It is requested by form.
- **API access:** the DXP portal, API tab, *Generate API Access* per environment gives a tenant
  id, client id, secret and application id. Get a token with OAuth client credentials from
  `login.microsoftonline.com`, then query
  `https://api.applicationinsights.io/v1/apps/<application id>/query`.
- **Application logs:** in the DXP Management Portal, stream or download; they are kept 90 days.
  Client telemetry is kept 90 days too.
- **Source maps:** put a `*.js.map` beside its `.js` in the code package; each deployment maps
  it. Keep older versions in a version folder (`/dist/v1.5.0/main.js.map`) so their maps still
  resolve.

## Sources

- https://docs.optimizely.com/dxp/docs/application-performance-management.md
- https://docs.optimizely.com/dxp/docs/consumption-metrics.md
- https://docs.optimizely.com/dxp/docs/logging.md
- https://docs.optimizely.com/dxp/docs/access-application-insights-api-for-querying-telemetry.md
- https://docs.optimizely.com/dxp/cms12-docs/create-an-optimizely-cloud-account.md
- https://nuget.optimizely.com/packages/episerver.cloudplatform.cms
- https://learn.microsoft.com/azure/azure-monitor/app/asp-net-core
- https://learn.microsoft.com/azure/azure-monitor/app/opentelemetry-add-modify
- https://github.com/microsoft/ApplicationInsights-dotnet/blob/main/BreakingChanges.md
- https://github.com/microsoft/ApplicationInsights-JS/blob/main/docs/upgrade/v3_BreakingChanges.md
