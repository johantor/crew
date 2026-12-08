---
name: optimizely-opal
description: Optimizely Mark (formerly Opal, the Optimizely Agent Platform) concepts and the custom-tool contract that does not depend on an SDK — agents, specialized and workflow agents, skills (formerly instructions), tool types, the discovery endpoint and its JSON, the call and response shapes, registering a tool registry, the registry bearer token and user OAuth with per-requirement `auth_credentials`, hosting, naming, limits, testing, and the SDK table. Load when a project builds or changes a Mark or Opal custom tool (`Optimizely.Opal.Tools`, `@optimizely-opal/opal-tools-sdk`, `optimizely-opal.opal-tools-sdk`, or a hand-written `/discovery` endpoint); when an SDK is used, load its skill too.
---

# Optimizely Mark (formerly Opal)

Mark (Optimizely Agent Platform), formerly Opal, is Optimizely's agent platform. The docs say
Mark; the SDK packages, the `/discovery` contract and the `x-opal-*` headers keep `opal`. A
**custom tool** is an HTTP service your team hosts: Mark reads its manifest from a discovery
endpoint and calls it when an agent or chat needs it. The SDK skills
(`optimizely-opal-tools-dotnet`, `-node`, `-python`) cover the code; this skill covers the
contract and the Mark side.

## Detect

| Language | Package | Skill |
|---|---|---|
| C# | `Optimizely.Opal.Tools` (the docs' `OptimizelyOpal.OpalToolsSDK` is deprecated) | `optimizely-opal-tools-dotnet` |
| JS/TS | `@optimizely-opal/opal-tools-sdk` | `optimizely-opal-tools-node` |
| Python | `optimizely-opal.opal-tools-sdk` (import `opal_tools_sdk`) | `optimizely-opal-tools-python` |

All three SDKs are pre-1.0 (the npm and PyPI releases are `-dev`/`.dev`): pin the version, and
read the installed package's README before you rely on an API. A tool built on OCP uses
`@optimizely-opal/opal-tool-ocp-sdk` instead; load `optimizely-ocp`.

Optimizely's own Commerce Connect tools for Mark ship as `Optimizely.Commerce.Mark.Tools` (2.1.0,
November 2026). `Optimizely.Commerce.Opal.Tools` is deprecated: update the package reference.

## Concepts

- **Agents** combine tools (actions) with **skills** (behavior guidelines; called
  *instructions* before May 2026). A **specialized agent** has a prompt template with
  `[[variables]]`; it uses the tools added in its *Tools* section, which the prompt names in
  backticks. A **workflow agent**
  chains triggers, logic and specialized agents.
- **Tool types:** system tools, connector tools, and custom tools (yours). Remote MCP servers
  are added as *External Providers*, not as a tool registry.
- In chat, Mark picks a tool from its **description**. Each tool can be *Active* and,
  separately, *Enabled in Chat*.

## The contract

- **Discovery:** `GET /discovery` returns
  `{"functions": [{"name", "description", "parameters": [{"name", "type", "description",
  "required"}], "endpoint", "http_method", "auth_requirements"?}]}`. Parameter types:
  `string`, `integer`, `number`, `boolean`, `array`, `object` (nested schemas since April 2026).
- **Call:** Mark sends `POST <endpoint>` with `{"parameters": {...}}`, plus `auth` (and
  `auth_credentials`, see *Security*) when the tool declares an auth requirement, and
  `environment` (`execution_mode`: `headless` or
  `interactive`). Headers such as `x-opal-thread-id` identify the conversation.
- **Response:** JSON. Return what the agent needs to answer, not a raw upstream payload: the
  model reads every byte. The C# and Python SDKs return 400 on invalid input; the Node SDK does
  not validate at all. All three return 500 on an exception.
- No sync timeout or payload limit is documented: keep a call to seconds, and use the SDK's
  async mode (202, then a callback) for long work.

## Registering and changing a tool

- *Connectors > Registries > Add tool registry*: a name, the **discovery URL**, and an optional
  **bearer token**.
- After a change to a tool's name, description or parameters, run *More > Sync* on the
  registry; Mark does not see new or changed tools until then.
- Tool names must be unique in the instance. Use `snake_case` names. The C# and Node SDKs map
  `get_events` to the endpoint `/tools/get-events`; Python keeps the underscore. Read the
  endpoint from `/discovery` rather than building it.
- The release notes have both capped active tools (128, November 2025) and lifted a 128-tool
  limit (May 2026): check the instance before you add many. Fewer, well-described tools beat
  many narrow ones either way.

## Naming and descriptions

- The description is how Mark chooses the tool: say what it does, when to use it, and what it
  returns. Describe every parameter, including format and units. Never put secrets or internal
  hostnames in a description: Mark and its users see it.

## Security

- **Registry token:** Mark sends `Authorization: Bearer <token>` on calls. **Every SDK is open
  by default:** with no auth mode configured, any call runs. Turn the token check on as the SDK
  skill says, and test that a call without the token gets 401. `/discovery` stays public; the
  other SDK routes are gated, health checks included, so give the deploy probe `/discovery`.
  Exception: the Python SDK's `/debug-routes` stays public, so block it at the proxy.
- **User auth:** a tool declares `auth_requirements` (`provider`, `scope_bundle`, `required`);
  Mark then sends `auth: { provider, credentials: { access_token, ... } }` in the body. **No SDK
  enforces `required`:** the handler runs without it, so refuse the call yourself when `auth` is
  missing or names another provider. Never log the token. The docs say only Opti ID is
  supported for tool authentication, while the SDK examples show other providers: check the
  provider with the operator.
- **Per-requirement status:** current requests also carry `auth_credentials` (older servers
  omit the key), one entry per declared requirement in declaration order, each with a
  `status`: `delivered` (has `credentials`), `missing` (has a `reason`: `provider_missing`,
  `bundle_token_unset`, `scope_bundle_missing` or `no_connected_account`) or `duplicate`
  (repeats an earlier delivered provider and scope bundle, no credentials). `auth` holds only
  the first delivered one. Check every required entry: refuse when one is `missing` or absent (no
  key, an empty list, or fewer entries than declarations), and treat a status the SDK does not
  know as missing. With one requirement, `auth` alone is enough. The C# (0.7.11+) and Python (0.2.x) SDKs expose the
  list; the Node SDK (0.1.41-dev) does not pass it to the handler.
- `/discovery` must be reachable from the internet, and so are the tool endpoints: the token
  check is the only gate. Never expose an admin or debug route on the same host.

## Testing

- Test the tool function, and its HTTP route with the framework's test client; assert on the
  discovery JSON too, since a missing description or a wrong `required` flag changes how Mark
  calls the tool.
- Before registering: `curl` the deployed `/discovery`, then `POST` one tool with a sample
  body and the bearer token, and once without it (expect 401).
- In Mark, ask a question that should trigger the tool, and read the agent log (Execution
  Memory) to see the call.

## Deploy and verify

- Deploy, run *Sync* on the registry, and check that the tools appear with the expected
  parameters. Rotate the bearer token by changing it on both sides in one change window.

## Sources

https://docs.optimizely.com/agent-platform/docs ("Mark (Agent Platform) docs": create custom
tools, add a custom tool, manage tools, custom tools FAQ, release notes), the Commerce Connect 15
release notes (the `Optimizely.Commerce.Mark.Tools` rename), and the published SDK packages
(`Optimizely.Opal.Tools` 0.7.11, `optimizely-opal.opal-tools-sdk` 0.2.5.dev0,
`@optimizely-opal/opal-tools-sdk` 0.1.41-dev, checked 2026-12-08). The platform moves fast:
check the release notes before you rely on a limit or a UI path.
