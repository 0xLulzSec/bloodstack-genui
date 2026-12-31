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

```bash
blood pkg add github:0xLulzSec/bloodstack-genui@v0.1.0 --name bloodstack_genui
```

Or vendor the package and add it as a path dependency in `package.blood`.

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
`textarea`, `select`, `option`, `checkbox`, `progress`), and
`with_text_prop` / `with_bool_prop` / `with_int_prop` / `with_child`
adjust any node.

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
round-trip.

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
| `form` | `id`, `action`*, `method` (`get,post`) | any, but no nested `form` |
| `input` | `id`, `name`*, `label`*, `kind` (`text,email,password,number,tel,url,search,date`), `placeholder`, `value`, `required`, `disabled` | none |
| `textarea` | `id`, `name`*, `label`*, `placeholder`, `value`, `rows` (1–50), `required`, `disabled` | none |
| `select` | `id`, `name`*, `label`*, `required`, `disabled` | `option` only, at least one |
| `option` | `label`*, `value`*, `selected` | none |
| `checkbox` | `id`, `name`*, `label`*, `checked`, `disabled` | none |
| `progress` | `id`, `label`*, `value`* , `max`* (`value` ≤ `max`) | none |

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

- **Components**: only the twenty names above. `script`, `iframe`,
  `div`, and everything else are rejected.
- **Props**: only the listed names per component. Handler props
  (`onclick`, `onerror`, …), `style`, `class`, and raw-markup props
  (`html`, `innerHTML`) are not on any list, so they are rejected.
- **URLs** (`href`, `src`): `http`/`https` with a plain host,
  same-site relative references (`/path`, `./a`, `../a`, `#frag`,
  `page.html`), plus `mailto:`/`tel:` for links and base64
  `data:image/png|jpeg|gif|webp` for images. Every other scheme —
  `javascript:`, `vbscript:`, `data:text/html`, `file:` — is
  rejected, along with protocol-relative `//host` references,
  whitespace or control-character smuggling, quotes, angle brackets,
  backslashes, entity references (`&#…;`), and credentials embedded
  in the authority (`https://user@host/`).
- **Actions**: `button` and `form` carry a dotted lowercase action
  name (`save`, `cart.checkout`) rendered as `data-action`, never as
  code or a URL. Your client code decides what an action does.
- **Identifiers**: `id` and field `name` must match
  `[A-Za-z][A-Za-z0-9_-]*`.
- **Escaping**: text and attribute output escape `& < > " '`
  (`escape_html` is public). External links also get
  `target="_blank" rel="noopener noreferrer"`.
- **Structure**: leaf components take no children, `list` takes only
  `list_item`, `select` takes only `option`, `option` and
  `list_item` belong only inside their parents, and forms do not
  nest.

## Limits

`default_limits()` caps a tree at depth 32, 1,000 nodes, 200 children
per node, and 10,000 bytes per text prop. Pass your own `Limits` to
`validate_with`, `render_with`, or `parse_spec_with` to tighten or
loosen those bounds.

## Rendering

Output is semantic HTML with stable class hooks for your stylesheet:
every element carries `genui genui-<component>`, and enum props add
classes such as `genui-gap-md`, `genui-tone-success`, or
`genui-variant-danger`. Layout, color, and spacing are entirely your
CSS — the spec carries structure and intent, never style. Form
controls render inside their `<label>`, headings use the real
`h1`–`h6` level, and lists use `ul`/`ol` as requested.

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
Tested with Blood toolchain 0.0.28.

## License

MIT. See `LICENSE`.
