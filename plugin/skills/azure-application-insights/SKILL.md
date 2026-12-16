---
name: azure-application-insights
description: Azure Application Insights, above all on Optimizely DXP. Load when a project references `Microsoft.ApplicationInsights.*`, `Microsoft.OpenTelemetry`, `Azure.Monitor.OpenTelemetry*`, `TelemetryClient` or `appInsights`, or a task adds logging or telemetry to a site with `EPiServer.CloudPlatform.Cms`.
---

# Azure Application Insights

On Optimizely DXP, Application Insights is set up for you, and its page views are a DXP
consumption metric. A site on frontend hosting is billed on visits, which Cloudflare counts
at the edge, not Application Insights. Two traps: a second Application Insights setup beside
the package's, and page views that are miscounted.

## Detect

- **DXP:** a package reference to `EPiServer.CloudPlatform.Cms` (1.x on the CMS 12 line, 13.x on
  CMS 13). It configures Application Insights for every DXP site, so the project needs no
  Application Insights registration of its own.
- **Classic SDK:** `Microsoft.ApplicationInsights.AspNetCore`, `TelemetryClient`,
  `ITelemetryInitializer`.
- **Connection string:** `APPLICATIONINSIGHTS_CONNECTION_STRING`, for either SDK.
- **Distro:** `Microsoft.OpenTelemetry` (the Microsoft OpenTelemetry Distro), or the older
  Azure Monitor Distro, `Azure.Monitor.OpenTelemetry.AspNetCore` (or another
  `Azure.Monitor.OpenTelemetry*`).
- **Browser:** an `appInsights` global, or `@microsoft/applicationinsights-web`.
- Neighbours: `optimizely-cms12` / `optimizely-cms13` describe the DXP registration.

## SDK position

- The package already configures Application Insights, so on DXP the project registers no SDK
  of its own. It depends on `Microsoft.ApplicationInsights.AspNetCore` below 3.0 (13.7.1 needs
  `>= 2.23.0 && < 3.0.0`; 1.10.0 needs `>= 2.21.0 && < 3.0.0`): a 3.x reference breaks that
  constraint, so do not move to 3.x.
- Microsoft retires the classic 2.x SDK on 2027-03-31. On DXP that move is Optimizely's: read
  the package's release notes, do not make it in the project.
- Off DXP, a new .NET app uses the Microsoft OpenTelemetry Distro, not the classic SDK. An app on
  the Azure Monitor Distro need not move. Never initialize both distros in one app.

## Telemetry from code

- On DXP, `ILogger` reaches Application Insights with no extra code. Only Warning and above go
  there by default. To send more, set `Logging:ApplicationInsights:LogLevel`.
- On the classic 2.x SDK, which DXP uses, add a property to every item with an
  `ITelemetryInitializer`, not per call. SDK 3.x removed that interface: on 3.x or a Distro,
  add the property as a span attribute in a `BaseProcessor<Activity>`.
- To control volume, sample. Dropping items in a telemetry processor skews counts and breaks
  correlation.

## Sampling

- The settings need package 1.7.4 or later. Package 1.7.2 and 1.7.3 drop all successful CMS
  database telemetry, with no setting to stop it.
- The section is `EPiServer:Cms:ApplicationInsightsTelemetry`, with `DatabaseSamplingPercentage`
  (successful SQL calls to the CMS databases) and `ServiceBusSamplingPercentage`. Each takes 0 to
  100 and defaults to 5. Startup fails outside that range.
- Sampling applies to successful calls only. Application Insights receives every failed call.
- As an app setting in the PaaS portal, `__` replaces `:`:
  `EPiServer__Cms__ApplicationInsightsTelemetry__DatabaseSamplingPercentage`. The next deployment
  to that environment applies it. In code, use
  `services.Configure<ApplicationInsightsTelemetryOptions>(...)`.

## Client telemetry and page views

- **Page views count** (see the top), and so does bot traffic that the default Cloudflare WAF
  rules do not block. A missed or a doubled page view changes the bill. A SPA tracks its route
  changes in one way, never both: `enableAutoRouteTracking: true` in the SDK config, which sends
  a page view on each route change, hash changes included; or its own `trackPageView` call.
  With `enableAutoRouteTracking` on, pass no `history` to the React plugin's config: Microsoft
  says that also sends several page views per route change.
  - With a loader script (the one DXP adds, or Microsoft's snippet), the SDK is the
    `appInsights` global:
    `if (typeof appInsights !== 'undefined') appInsights.trackPageView({ name })`.
  - An app that imports `@microsoft/applicationinsights-web` may have no global: call
    `trackPageView` on the instance it created.
  - Pass an object, because version 3 of the JavaScript SDK removed the `trackPageView(name)`
    string form.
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
    and 13.7.1 (CMS 13). Set them to `false` only to troubleshoot failed browser calls or to
    trace browser calls to the server: they record every full URL and create high-volume data.
  - `DisableUnloadEvent`: stops use of the deprecated `unload` event.
- Configure the server with a connection string, not an instrumentation key. Instrumentation
  keys are deprecated, and on CMS 13, package 13.7.1 and later warns when a key is set with no
  connection string. The exception is a page that adds the JavaScript SDK by hand: Optimizely
  says to use the instrumentation key from the `APPINSIGHTS_INSTRUMENTATIONKEY` environment
  variable, and an external frontend uses the key from the Azure Portal.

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
- https://learn.microsoft.com/azure/azure-monitor/app/opentelemetry-enable
- https://learn.microsoft.com/azure/azure-monitor/app/opentelemetry-add-modify
- https://learn.microsoft.com/azure/azure-monitor/app/javascript-sdk
- https://learn.microsoft.com/azure/azure-monitor/app/javascript-sdk-configuration
- https://github.com/microsoft/ApplicationInsights-dotnet/blob/main/BreakingChanges.md
- https://github.com/microsoft/ApplicationInsights-JS/blob/main/docs/upgrade/v3_BreakingChanges.md
