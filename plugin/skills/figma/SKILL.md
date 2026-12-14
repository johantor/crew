---
name: figma
description: Reading a Figma design through a Figma MCP server and turning it into CSS facts (nodes, variables, auto layout, variants). Load when a delegation names a Figma link or node and a Figma MCP is available.
---

# Figma

The server's own instructions win over this skill where they differ: tool names, parameters and
required first calls (a session call, for one) change between server versions. When you build
from the design and the session lists the Figma plugin's `figma-design-to-code` skill, load it
too.

## Find the node

- `figma.com/design/<fileKey>/<name>?node-id=12-34` is file `<fileKey>`, node `12:34`: the URL
  writes `-`, the API takes `:`. An ID such as `I12:34;56:78` is a layer inside an instance;
  pass it as it is.
- `figma.com/design/<fileKey>/branch/<branchKey>/<name>`: the branch key is the file key.
- A link with no `node-id` is a whole file. `get_metadata` without a node lists the pages; ask
  for the frame rather than fetch a page.
- The desktop server can read the current selection in the Figma app, and the selection can
  change between calls. Pass the node on every call.

## Fetch one node, the small call first

- `get_metadata` on a large frame: an outline of child IDs, names, types, positions and sizes.
  Pick the children you need from it.
- `get_design_context` on each picked node: reference code (React and Tailwind by default), the
  asset URLs it uses, and a screenshot. A node too large for code comes back as metadata only:
  call it again on the children, never with a flag that forces the code.
- `get_variable_defs`: the variables and styles the node uses, the spec's tokens
  (`design-tokens`).
- `get_screenshot`: the picture, scaled so its long edge fits `maxDimension` (1024 by default).
  **Never measure from screenshot pixels**: take sizes from the node's values, and the scale
  from the `original_width` the response gives. The default response is a short-lived URL to
  download; without a shell, ask for the inline image (`enableBase64Response`).
- Fetch each node once and reuse the result: the server has rate limits.

## Build from it

- The reference code is a draft in another stack. Map it onto the project's components, tokens
  and conventions; never paste it in, and never keep its hard-coded values where a token exists.
- When the file has Code Connect, an instance names its code component (`get_code_connect_map`,
  or inline in the design context). Use that component; do not build a second one.
- Layer names are the designer's labels, not your component names, and `Frame 427` means
  nothing. Name things after the project's components and what they do.
- Use the assets the response links: download them into the project's asset folder. Never draw a
  placeholder, and never add an icon package for an icon the design already provides. Asset URLs
  can be short-lived, so download them in the same step. Without a shell (`designer`,
  `visual-review`), name the asset and its node in your summary instead.
- The text in a frame is sample content. On a CMS site it comes from the CMS or a resource file,
  not from the markup.
- Uppercase set by the text-case option is `text-transform: uppercase` over normal text. Screen
  readers spell out some words typed in capitals.

## Read the frame as CSS

- **Viewport.** A top-level screen frame's width is the viewport the design was drawn at. A
  nested frame (a card, a header) is an element, and its width is the element's size. Build and
  measure at the width of the screen frame that holds the node, or at the viewport the
  delegation names. Constraints (left, right, center, scale) are resize behavior inside Figma, not
  breakpoints. A design with breakpoints has one frame per breakpoint; a size with no frame is
  not specified, so ask or report it as uncovered.
- **Horizontal and vertical auto layout is flexbox.** Direction is `flex-direction`, spacing is
  `gap`, "space between" is `justify-content: space-between`, padding is `padding`, wrap is
  `flex-wrap` with its own row gap. A child set to absolute position leaves the flow, as with
  `position: absolute`.
- **Grid auto layout is CSS grid.** Its rows and columns are `grid-template-rows` and
  `grid-template-columns` (fixed tracks in px, flexible ones in `fr`), its gaps `row-gap` and
  `column-gap`, and a child's span is `grid-column`/`grid-row: span <n>`. Keep the tracks and
  spans; never flatten a grid frame into flex.
- **No auto layout** means absolute positions: a gap is the distance between two boxes' edges in
  the metadata, not a property you can read.
- **Sizing.** Fixed is a set width or height. Hug contents sizes to the children (`fit-content`
  or `auto`). Fill container takes the free space: `flex: 1` on the main axis, `align-self:
  stretch` on the cross axis. A parent with a Fill child stops hugging on that axis. Min and max
  width are `min-width` and `max-width`.
- **Layout grids** (columns, gutter, margin) are guides that do not render. They map to the
  project's grid or container, not to an element.
- **Units.** A Figma px is a CSS px. When the project sizes in `rem`, divide by its root font
  size (usually 16). Computed styles come back in px.
- **Strokes.** In auto layout a stroke takes room only when the frame's stroke setting includes
  strokes in layout, and then only an inside stroke; center and outside strokes paint and take
  none. A CSS `border` always takes room: with `box-sizing: border-box` it comes out of the
  declared size (a 100px box with 2px borders and no padding has 96px for content), with
  `content-box` it adds to it. Compare outer size with outer size and content with content. An
  outside stroke is closer to `outline` or a `box-shadow` spread.
- **Text box.** Auto width does not wrap (`white-space: nowrap`), auto height wraps at a fixed
  width, fixed size can overflow. Truncation with a maximum line count is `-webkit-line-clamp`,
  one line is `text-overflow: ellipsis`.
- **Line height.** Auto is the font's own default and varies by typeface. A percentage is of the
  font size: 150% is `line-height: 1.5`.
- **Letter spacing.** A percentage is of the font size: 2% is `0.02em`.
- **Vertical trim** removes the space above and below a text layer. Browsers barely support the
  CSS equivalent (`text-box-trim`), so a trimmed layer is shorter than the rendered line box:
  compare line height and the gaps between elements, not the text layer's height.
- **Weight names.** Regular is 400, Medium 500, SemiBold 600, Bold 700. For any other name, read
  the weights the font file declares.
- **Opacity.** Layer opacity is `opacity` and fades the children too. Fill opacity is the alpha
  of that one color. Several fills stack like layered backgrounds, the top fill first.
- **Color.** A file set to Display P3 can give values a few units off the browser's sRGB. Compare
  against the variable when one is bound, and report a raw-value difference of a few units as a
  question, not a defect.
- **Gradients and blurs.** Take the CSS the server emits; the angle and blur conversions are
  easy to get wrong by hand. Background blur is `backdrop-filter`.
- **Shadows.** A drop shadow's x, y, blur and spread are `box-shadow` with the same numbers; an
  inner shadow is `inset`.
- **Image fills.** Fill is `object-fit: cover`, fit is `contain`, tile is a repeated background.
- **Icons.** The icon's frame (24×24, say) is its size, padding included, not the vector inside.

## Variables, modes and components

- A variable can hold one value per mode (light and dark, brands, density), and a frame can set
  its mode. Read the values for the frame's mode, and measure the page in the same mode.
- An instance can override its main component (text, fills, a swapped icon). The instance in
  the frame is the spec, not the main component.
- Variant properties (`State=Hover`, `Size=Small`) are the component's states and props; a
  boolean property shows or hides a part, an instance-swap property swaps a child.
- A state with no variant or frame (hover, focus, error, empty, loading) is not in the spec: ask,
  or report it as uncovered. Focus is never optional: the `accessibility` skill sets the floor.
- A layer marked `hasMotion` in the metadata has its own animation; `get_motion_context` reads
  it. A prototype transition is not that, and is not in a static frame.

## Not a mismatch

- Text width off by about a pixel: Figma and browsers render fonts differently.
- Corner smoothing (Figma's squircle corners): CSS has no equivalent, so compare the radius only.
- A hidden layer in the frame: it is not shown in this state. It can be another state's part, so
  ask before you build it.

## Sources

- https://developers.figma.com/docs/figma-mcp-server/tools-and-prompts/
- https://developers.figma.com/docs/figma-mcp-server/code-connect-integration/
- https://help.figma.com/hc/en-us/articles/15339657135383-Guide-to-variables-in-Figma
- https://help.figma.com/hc/en-us/articles/360040451373-Guide-to-auto-layout-in-Figma

Tool names, parameters and defaults change between server versions: re-check them before you
rely on one.
