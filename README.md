# bloodstack-genui

A declarative generative-UI spec for **Blood Lang**, written in pure
Blood: a UI is a typed tree of components, every component and prop is
checked against an allowlist, and a valid tree renders to safe,
semantic HTML with all text and attribute values escaped. No FFI and
no dependencies — one package, one binary.

The spec is designed for output you do not fully trust — a model, a
plugin, another service. There is no way to express arbitrary HTML,
inline style, or script in a spec: unknown components, unknown props
(including event-handler and raw-markup prop names), and unsafe URLs
are validation errors, and an invalid tree renders nothing at all.

## Install

No release tag exists yet for this package (local development version 0.1.0), so there is no pinned `blood pkg add github:…@vX.Y.Z` install to copy today. Clone the repository next to your project and vendor it as a path dependency in `package.blood`:

```blood
Dep { name: "bloodstack_genui", source: .Path { path: "../bloodstack-genui" }, caps: [] }
```

Path dependencies must be workspace members: put a `workspace.blood`
at the common ancestor of your project and the clone, declaring both
(a bare `../bloodstack-genui` path dependency without it is refused by the
toolchain):

```blood
Workspace {
    members: ["app", "bloodstack-genui"]
    toolchain: "0.0.29"
}
```

That is, `app/` (your project; replace `app` with its directory name)
sits next to `bloodstack-genui/` under that ancestor, and the `Dep` above goes in
`app/package.blood`. If your layout differs, adjust the member names
and the `Dep` path together so both still resolve to workspace members.

## Quick start

From JSON, the shape a model would emit:

```blood
namespace app

pub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {
    let spec = "{\"component\":\"stack\",\"props\":{\"gap\":\"md\"},\"children\":[{\"component\":\"heading\",\"props\":{\"level\":1,\"text\":\"Weekly report\"}},{\"component\":\"text\",\"text\":\"Revenue grew <strong>12%</strong>.\"},{\"component\":\"button\",\"props\":{\"label\":\"Export\",\"action\":\"report.export\"}}]}"
    match bloodstack_genui.render_json(spec) {
        .Ok(html) => std.sys.Stdio.write_out("${html}\n")?,
        .Err(errors) => {
            for e in errors { std.sys.Stdio.write_out("error: ${e}\n")? }
        },
    }
}
```

The `<strong>` in the text prop renders as `&lt;strong&gt;` — text is
always text. Inside this package the `bloodstack_genui.` prefix can be
dropped, as in `main.blood`.

The same tree with typed builders:

```blood
let tree = stack([
    heading(1, "Weekly report"),
    text_node("Revenue grew."),
    button("Export", "report.export"),
])
let html = render(tree)   // Result<str, Vec<str>>
```

Builders exist for every component (`card`, `row`, `section`, `badge`,
`link`, `image`, `list`, `list_item`, `divider`, `form`, `input`,
`textarea`, `select`, `option`, `checkbox`, `progress`, `table`,
`thead`, `tbody`, `tr`, `th`, `td`), and
`with_text_prop` / `with_bool_prop` / `with_int_prop` / `with_child`
adjust any node. Builders are immutable and clone the tree, so a
long `with_child` chain is O(n²) — build wide trees in one call
with `with_children` or `stack([...])`.

## The spec format

A node is a JSON object with up to four keys:

| Key | Meaning |
|---|---|
| `component` | Required. One of the allowlisted names below. |
| `props` | Object of string, boolean, or integer prop values. |
| `text` | Shorthand for `props.text` (giving both is an error). |
| `children` | Array of child nodes. |

Any other key, a duplicate key, a float or null prop value, or
trailing content after the root object is an error. String escapes
including `\uXXXX` and surrogate pairs are decoded; control
characters inside strings are rejected. Input is capped at
1,000,000 bytes and 64 levels of JSON nesting.

`parse_spec(json)` returns the typed `Node` tree after validation;
`render_json(json)` parses, validates, and renders in one step.
`to_json(node)` serializes a tree back to the same format, so specs
round-trip; its output escapes `<`, `>`, `&`, `'`, and U+2028/U+2029
as `\uXXXX`, so it is safe to embed in an HTML page or a
`<script type="application/json">` block (`</script>` in text cannot
break out). Trees beyond the default limits are truncated with an
empty-stack placeholder instead of recursing without bound;
`to_json_with(node, limits)` validates first and returns the errors
instead.

## Components and props

| Component | Props | Children |
|---|---|---|
| `stack` | `id`, `gap` (`none,sm,md,lg`), `align` (`start,center,end,stretch`) | any |
| `row` | `id`, `gap`, `align`, `justify` (`start,center,end,between`), `wrap` | any |
| `section` | `id`, `aria_label` | any |
| `card` | `id`, `title`, `tone` | any |
| `heading` | `id`, `level` (1–6), `text`*, `align` (`start,center,end`) | none |
| `text` | `id`, `text`*, `tone`, `size` (`sm,md,lg`), `weight` (`normal,medium,bold`) | none |
| `badge` | `id`, `text`*, `tone` | none |
| `button` | `id`, `label`*, `action`*, `variant` (`primary,secondary,ghost,danger`), `disabled` | none |
| `link` | `id`, `label`*, `href`*, `external` | none |
| `image` | `id`, `src`*, `alt`* (may be empty), `width`, `height` (1–4096) | none |
| `list` | `id`, `ordered` | `list_item` only |
| `list_item` | `id`, `text` | any (nested lists work) |
| `divider` | `id` | none |
| `form` | `id`, `action`*, `method` (`get,post`), `autocomplete` (`off,on`), `csrf_token` (16–512 token chars, rendered as hidden `_csrf`) | any, but no nested `form` |
| `input` | `id`, `name`*, `label`*, `kind` (`text,email,password,number,tel,url,search,date`), `placeholder`, `value`, `required`, `disabled`, `autocomplete` (allowlisted tokens such as `email`, `current-password`, `one-time-code`) | none |
| `textarea` | `id`, `name`*, `label`*, `placeholder`, `value`, `rows` (1–50), `required`, `disabled` | none |
| `select` | `id`, `name`*, `label`*, `required`, `disabled` | `option` only, at least one |
| `option` | `label`*, `value`*, `selected` | none |
| `checkbox` | `id`, `name`*, `label`*, `checked`, `disabled` | none |
| `progress` | `id`, `label`*, `value`* , `max`* (`value` ≤ `max`) | none |
| `table` | `id`, `caption` | `thead`? then `tbody`+ only |
| `thead` | `id` | `tr` only, at least one |
| `tbody` | `id` | `tr` only, at least one |
| `tr` | `id` | `th`/`td` only (header rows: `th` only), 1–64 cells |
| `th` | `id`, `text`* (may be empty), `scope` (`col,row,colgroup,rowgroup`), `align` (`start,center,end`) | none |
| `td` | `id`, `text`* (may be empty), `align` (`start,center,end`) | none |

`*` marks a required prop. `tone` is one of
`neutral,primary,success,warning,danger,muted`. Prop values are
type-checked: a string where a boolean or integer belongs is an
error, as is an enum value outside its list.

`components()`, `is_component(name)`, and `allowed_props(component)`
expose the allowlist, and `catalog_json()` returns it as JSON —
handy as instructions for a model that will emit specs.

## Safety rules

Validation collects **every** problem, each with its path in the
tree (`root.children[2]: 'href' is not an allowed URL`), instead of
stopping at the first. `validate(node)` and `is_valid(node)` check a
tree without rendering; `render(node)` validates first and returns
the errors instead of partial markup.

- **Components**: only the twenty-six names above. `script`, `iframe`,
  `div`, `svg`, `math`, `foreignObject`, `annotation-xml`, and
  everything else are rejected, at any depth and in any letter case.
- **Props**: only the listed names per component. Handler props
  (`onclick`, `onerror`, …), `style`, `class`, `srcset`, `sizes`,
  `formaction`, and raw-markup props (`html`, `innerHTML`) are not on
  any list, so they are rejected. An image has a single `src` URL and
  never a candidate list; a comma inside that URL is part of the one
  URL (CDN transform URLs keep working), and a whitespace descriptor
  (`a.png 1x`) is rejected with the rest of URL whitespace.
- **URLs** (`href`, `src`): `https` only (plain `http` is rejected)
  with a public host (a
  dotted name with an alphabetic TLD, or a public dotted-quad IPv4
  literal; optional numeric port 1–65535), same-site relative
  references (`/path`, `./a`, `#frag`, `page.html`; parent-directory
  traversal `../a` is rejected in any percent-encoding layer), plus
  plain `mailto:`/`tel:` for links and strict base64
  `data:image/png|jpeg|gif|webp` for images. Every other scheme —
  `javascript:`, `vbscript:`, `data:text/html`, `file:` — is
  rejected, along with protocol-relative `//host` references,
  whitespace or control-character smuggling, quotes, angle brackets,
  backslashes, entity references (`&#…;`), credentials embedded in
  the authority (`https://user@host/`), and loopback/private/
  link-local/CGNAT/reserved IP literals, `localhost`, intranet
  suffixes (`.local`, `.internal`), single-label intranet names, and
  non-canonical numeric hosts (`2130706433`, `127.1`, `0177.0.0.1`)
  that browsers reinterpret as loopback — a spec must not make the
  viewer's browser fetch intranet or cloud-metadata addresses.
  `mailto:` is one plain address with no header parameters
  (`?subject=`, `&bcc=`), so a spec cannot pre-fill a message.
  Images are raster only: a `src` whose path names an `svg`, `svgz`,
  `xml`, `xhtml`, `html`, `htm`, or `mhtml` document (including
  percent-encoded (decoded until stable, so quadruple-encoded forms
  count too) and double-extension forms such as `/x%2esvg` or
  `/x.svg.png`) is rejected, matching the data-URI policy — document
  script runs if the viewer opens the image directly, even though
  `<img>` would not run it. A link `href` to an `svg`/`svgz` document
  is rejected for the same reason; ordinary page links stay allowed.
  Extension checks look at the path only, never the host, query, or
  fragment.
- **Actions**: `button` and `form` carry a dotted lowercase action
  name (`save`, `cart.checkout`) rendered as `data-action`, never as
  code or a URL. At most eight segments; `constructor`/`prototype`
  segments are rejected anywhere, and past the first segment so are
  `apply`/`call`/`bind`/`caller`/`callee`/`arguments`, so a name
  cannot step onto a function object's machinery (`save.call`). Your
  client code decides what an action does: dispatch through an
  explicit allowlist or `Map` with own-property lookup, never by
  walking a host object path or building a URL from the name — a
  well-formed name such as `admin.delete` is still only a name until
  your table gives it meaning.
- **Identifiers**: `id` and field `name` must match
  `[A-Za-z][A-Za-z0-9_-]*`, ids must be unique across the tree,
  field names must be unique within their form, and
  field names that would clobber the form element in the browser are
  rejected: the form API (`submit`, `action`, `method`, `elements`,
  `requestSubmit`, …), the element/node API a host reads back
  (`dataset`, `style`, `classList`, `innerHTML`, `textContent`,
  `children`, `formAction`, …), and control-API names (`labels`,
  `validity`, `options`, `files`, …). Common field names (`name`,
  `id`, `title`, `type`, `value`) stay allowed, so read fields
  through `FormData` or `form.elements`, never `form.<field>`. Ids
  are checked for uniqueness inside the tree only; they are not
  checked against ids or globals already on the host page.
- **Forms**: the rendered `<form>` has no `action` attribute and
  buttons render `type="button"`; `formaction`-family props and
  submit/image/hidden input kinds do not exist in the spec. Your
  client must intercept submit (`preventDefault`) and dispatch
  `data-action` itself — without that handler a native submit (for
  example Enter in a single-field form) posts to the current page
  URL. A password input must not preset `value`, and an
  `autocomplete` token must match the input `kind`
  (`current-password` only on a password field, `one-time-code` only
  on text/number/tel, and so on), so a spec cannot ask the browser
  or a password manager to fill a credential into a field it can
  read back. A form may carry `autocomplete` (`off`/`on`) and a
  host-supplied `csrf_token`, rendered as a hidden `_csrf` field;
  hosts dispatching state-changing actions must supply one and
  verify it server-side (the library cannot mint or check tokens).
- **Text**: C0/C1 control characters (other than tab/newline) and
  bidi/format controls (U+202A–U+202E, U+2066–U+2069, …) are
  rejected in every text prop, so labels cannot be spoofed by
  reordering. A password input inside a `get` form is rejected, so a
  native submit cannot put the credential in the URL.
- **Escaping**: text and attribute output escape `& < > " '`
  (`escape_html` is public and also replaces control/bidi characters
  with U+FFFD). External links get
  `target="_blank" rel="noopener noreferrer"`, other `https` links
  get `rel="noreferrer"`, and images get
  `referrerpolicy="no-referrer"`, so a spec-chosen host does not
  learn the embedding page URL. Validation errors escape and
  truncate attacker-chosen component/prop names they echo, and error
  lists are capped, so errors are safe to embed and hostile specs
  cannot amplify into unbounded error output.
- **Structure**: leaf components take no children, `list` takes only
  `list_item`, `select` takes only `option`, `option` and
  `list_item` belong only inside their parents, and forms do not
  nest. Tables are structural only — `table` takes an optional
  `thead` (first, at most one) then one or more `tbody`, sections
  take only `tr`, header rows take only `th`, and cells are escaped
  text leaves: no child components, links, handlers, URLs, or
  `colspan`/`rowspan` can be expressed in a cell. Every row of a
  table must have the same number of cells.

## Limits

`default_limits()` caps a tree at depth 32, 1,000 nodes, 200 children
per node, and 10,000 bytes per text prop. Pass your own `Limits` to
`validate_with`, `render_with`, or `parse_spec_with` to tighten or
loosen those bounds, up to hard ceilings no `Limits` can exceed:
depth 512, 100,000 nodes, 10,000 children per node, and 1,000,000
bytes per text prop. Tables additionally cap at 500 rows and 64
columns regardless of caller `Limits`. JSON parsing also caps the
total number of JSON values in proportion to `max_nodes`, and conversion stops at the node
cap instead of building the whole hostile tree first.

## Rendering

Output is semantic HTML with stable class hooks for your stylesheet:
every element carries `genui genui-<component>`, and enum props add
classes such as `genui-gap-md`, `genui-tone-success`, or
`genui-variant-danger`. Layout, color, and spacing are entirely your
CSS — the spec carries structure and intent, never style. Form
controls render inside their `<label>`, headings use the real
`h1`–`h6` level, lists use `ul`/`ol` as requested, and tables use
real `table`/`thead`/`tbody`/`tr`/`th`/`td` with an optional
escaped `caption` and `scope` on header cells.

## Example

`blood run` from the package root renders a JSON report card, the
same idea built with typed helpers, and shows a hostile
`javascript:` link being rejected. See `examples/README.md`.

## Tests

```bash
blood test
```

The suite covers builders, escaping, the component and prop
allowlists, URL policy (including encoded and smuggled schemes),
child rules, limits, JSON parsing strictness, and round-tripping.
Tested with Blood toolchain 0.0.29.

## License

MIT. See `LICENSE`.
