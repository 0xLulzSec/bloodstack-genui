# Changelog

All notable changes to this package are documented in this file.
The format follows Keep a Changelog, and versions follow semantic versioning.

## [Unreleased]

- Library shape for registry listing (bloodbank): removed `entry` from the
  library manifest, declared `caps: []` (smallest true set; see manifest),
  moved the example program to the `examples/` workspace member, and pinned
  the toolchain in `workspace.blood`.

## [0.1.0] - 2026-12-31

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
