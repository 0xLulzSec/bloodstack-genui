# Changelog

All notable changes to this package are documented in this file.
The format follows Keep a Changelog, and versions follow semantic versioning.

## [Unreleased]

### Security

- Hardening (audit GENUI-01..05 + Rumi batch45): URL extension and
  traversal checks decode percent-encoding until stable (bounded,
  fail-closed past the bound), so quadruple-encoded `.svg` and
  `../` forms are rejected; plain `http` URLs and parent-directory
  traversal are rejected (breaking: use `https` / non-traversing
  relative references); duplicate field names within a form are
  rejected (breaking for same-name checkbox groups); id uniqueness
  is Map-based (linear, not quadratic); stored prop names are capped
  during validation; `form` gains `autocomplete` (`off`/`on`) and
  optional host-supplied `csrf_token` rendered as hidden `_csrf`.

- Audit fix: `to_json`/`json_escape` no longer panics on non-ASCII
  text (verbatim runs instead of per-byte slicing); a lone high
  surrogate in a JSON spec no longer consumes the following
  `\uXXXX` escape; document-extension URL checks decode repeatedly
  so double-encoded `.svg`/`?`/`#` forms are rejected, while
  `https://host?query` and `https://host#frag` stay accepted.

- `to_json` output is now safe to embed in HTML / `<script
  type="application/json">`: `<`, `>`, `&`, `'`, DEL, and
  U+2028/U+2029 are `\uXXXX`-escaped, so `</script>` in text cannot
  break out. `to_json` caps depth/nodes at the default limits
  (empty-stack placeholder beyond them); new `to_json_with` validates
  first and returns errors instead.
- URL policy: loopback/private/link-local/CGNAT/reserved IP literals,
  `localhost`, `.local`/`.internal` and single-label intranet hosts,
  and non-canonical numeric hosts (`2130706433`, `127.1`,
  `0177.0.0.1`) are rejected, so a spec cannot make the viewer's
  browser fetch intranet or cloud-metadata addresses. Hosts must be
  dotted names with an alphabetic TLD or public dotted quads; ports
  must be numeric 1–65535 (single colon). `https://host?query` and
  `https://host#frag` are now accepted. `mailto:` is one plain
  address (no `?subject=`/`&bcc=` headers, no percent-encoding);
  `tel:` needs at least 3 digits and a leading `+` only; data-image
  payloads must be well-formed base64 (length, padding position).
- Duplicate `id`s are rejected; form-control names that clobber the
  form element (`submit`, `action`, `method`, `elements`,
  `requestSubmit`, `constructor`, …) and action segments
  `constructor`/`prototype` are rejected.
- C0/C1 control and bidi/format characters are rejected in text
  props (label spoofing); `escape_html` replaces them with U+FFFD.
  A password input inside a `get` form is rejected.
- Validation errors escape/truncate echoed component/prop/key names
  and are capped (unknown-prop, child-type, and total error caps);
  JSON parsing caps total values and node conversion stops at the
  node cap, so hostile specs cannot amplify into unbounded errors or
  allocation. Caller `Limits` are clamped to hard ceilings (depth
  512, 100,000 nodes, 10,000 children, 1,000,000-byte text).
- `http(s)` links render `rel="noreferrer"` (external links keep
  `target="_blank" rel="noopener noreferrer"`) and images render
  `referrerpolicy="no-referrer"`.
- Images are raster only by URL as well as by data URI: an image
  `src` path naming an `svg`/`svgz`/`xml`/`xhtml`/`html`/`htm`/
  `mhtml` document (percent-encoded and double-extension forms
  included) and a link `href` to an `svg`/`svgz` document are
  rejected, so a spec cannot route the viewer to a script-bearing
  document through an image or a link. SVG/MathML component names
  (`svg`, `math`, `foreignObject`, `annotation-xml`, …), `style`
  props on every component, image `srcset`/`sizes`, and
  `formaction`-family props were already rejected by the allowlists
  and are now pinned by named negative tests.
- Action names are capped at eight segments, and past the first
  segment `apply`/`call`/`bind`/`caller`/`callee`/`arguments` are
  rejected alongside `constructor`/`prototype`, so a name cannot
  traverse onto a function object's machinery (`save.call`).
- The form-clobbering field-name list now also covers the
  element/node and control APIs a host reads back (`dataset`,
  `style`, `classList`, `innerHTML`, `textContent`, `children`,
  `formAction`, `labels`, `validity`, `options`, `files`, …).
- A password input must not preset `value`, and an `autocomplete`
  token must match the input `kind` (`current-password` only on a
  password field, `one-time-code` only on text/number/tel, …).

### Added

- Table components (`table`, `thead`, `tbody`, `tr`, `th`, `td`)
  join the allowlist with structural validation only: optional
  `thead` first (at most one), at least one `tbody`, header rows
  take only `th`, cells are escaped-text leaves (no children, links,
  handlers, URLs, or `colspan`/`rowspan` props), every row the same
  width, hard caps of 500 rows and 64 columns independent of caller
  `Limits`. `table` takes an optional escaped `caption`; `th` takes
  an allowlisted `scope` and both cells an allowlisted `align`.
- `input` gains an allowlisted `autocomplete` prop (`email`,
  `username`, `current-password`, `new-password`, `one-time-code`,
  …), rendered as the `autocomplete` attribute.
- `to_json_with(node, limits)`.

### Changed (breaking)

- Specs that were previously accepted are now rejected if they use
  private/loopback/intranet or single-label hosts, non-canonical
  numeric hosts, bad ports, `mailto:` header parameters, short or
  malformed `tel:`/`data:` URLs, duplicate ids, form-clobbering
  field names, `constructor`/`prototype` action segments, control or
  bidi characters in text, or a password input in a `get` form.
  Also rejected now: image sources and link targets naming
  script-bearing documents (`.svg` and friends, above), action names
  over eight segments or with function-machinery segments past the
  first (`coupon.apply` must be renamed, e.g. `coupon.redeem`; a
  leading `call.start` stays legal), the expanded clobbering
  field names, a preset password `value`, and `autocomplete` tokens
  that do not match the input `kind`.
  Rendered HTML for links/images gains `rel`/`referrerpolicy`
  attributes, and `to_json` escapes `<>&'` and truncates trees
  beyond the default limits.

- Library shape for registry listing (bloodbank): removed `entry` from the
  library manifest, declared `caps: []` (smallest true set; see manifest),
  moved the example program to the `examples/` workspace member, and pinned
  the toolchain in `workspace.blood`.

## [0.1.1] - 2027-01-01

### Changed

- Workspace toolchain pin moved from Blood 0.0.28 to Blood 0.0.29; package patch version bumped for the 0.0.29 retest.

## [0.1.0] - 2027-01-01

### Added

- Typed component tree (`Node`, `PropValue`) with builder helpers for
  all twenty allowlisted components.
- Allowlist validation for components and props with type, enum,
  range, identifier, action-name, child-structure, and size-limit
  checks; every problem is reported with its path in the tree.
- Safe HTML rendering with full text and attribute escaping, semantic
  elements, stable `genui-*` class hooks, and `data-action` hooks
  instead of inline handlers.
- URL policy for links and images: http/https, same-site relative
  references, mailto/tel, and base64 raster data URIs for images;
  script-bearing and smuggled schemes are rejected.
- Strict JSON spec parsing (`parse_spec`, `render_json`) and
  serialization (`to_json`) with round-trip support.
- Component catalog introspection (`components`, `allowed_props`,
  `catalog_json`) for describing the allowlist to spec producers.

Tested with Blood toolchain 0.0.28.
