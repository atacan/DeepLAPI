# Transformer Spec: Fix Header Objects Missing `schema` Wrapper

## Problem

When running `swift-openapi-generator` against the DeepL OpenAPI spec, the following error occurs:

```
error: Inconsistency encountered when parsing `Header` in Document.components.headers:
A header parameter must specify either `content` or `schema`.
```

Several header objects in `components.headers` have their schema properties (e.g. `type`, `properties`, `enum`, `example`) placed **directly on the header object** instead of being nested inside a `schema` key. This violates the OpenAPI 3.x specification, which requires that a Header Object must include either a `schema` field or a `content` field.

Additionally, at least one header (`DocumentTranslationError`) is `null`, which is also invalid.

## Affected Headers in the DeepL Spec (as of Feb 2026)

| Header Name | Top-level keys (should be in `schema`) |
|---|---|
| `ConfiguredRules` | `description`, `type`, `properties` |
| `Context` | `description`, `type`, `example` |
| `CreateGlossaryParameters` | `type`, `required`, `properties` |
| `CreateMultilingualGlossaryParameters` | `type`, `required`, `properties` |
| `CustomInstruction` | `description`, `type`, `properties` |
| `StyleRuleList` | `type`, `required`, `properties` |
| `StyleId` | `type`, `description`, `example` |
| `StyleRuleLanguage` | `description`, `type`, `enum` |
| `StyleRuleName` | `description`, `type` |
| `DocumentTranslationError` | `null` (entire header is null) |

## Required Transformation

Add a new transformer (suggested name: `op7_header_schema_wrap.py`) to the pipeline that runs after existing transformations and before the overlay step.

### Rule 1: Wrap bare schema keys into `schema`

For each header object in `$.components.headers`:

- If the header object is **not null** AND has **neither** a `schema` key nor a `content` key:
  - Identify all keys that belong to a JSON Schema / OpenAPI Schema Object: `type`, `properties`, `required`, `items`, `enum`, `format`, `example`, `examples`, `default`, `minimum`, `maximum`, `minLength`, `maxLength`, `pattern`, `additionalProperties`, `allOf`, `anyOf`, `oneOf`, `not`, `title`, `description` (when used as schema description, not header description).
  - Move those keys into a new `schema` sub-object.
  - Keep valid Header Object metadata keys (`description`, `required`, `deprecated`, `allowEmptyValue`, `style`, `explode`, `allowReserved`, `example`, `examples`) at the top level.
  - Note: `description` and `example` are valid at both the header level and inside `schema` — keep them at the header level and also include them in the `schema` object.

**Example — Before:**

```json
"StyleRuleLanguage": {
  "description": "The language for the style rule.",
  "type": "string",
  "enum": ["en", "de", "fr"]
}
```

**Example — After:**

```json
"StyleRuleLanguage": {
  "description": "The language for the style rule.",
  "schema": {
    "description": "The language for the style rule.",
    "type": "string",
    "enum": ["en", "de", "fr"]
  }
}
```

### Rule 2: Remove or replace null headers

For each header in `$.components.headers`:

- If the header value is **null**, remove the header entry entirely from the map.

**Example — Before:**

```json
"DocumentTranslationError": null
```

**Example — After:**

```json
// entry is removed
```

## Implementation Notes

- The fix should only apply to `components.headers`, not to inline `headers` inside response objects (those tend to be well-formed already).
- The set of "schema keys" vs "header meta keys" should be defined explicitly to avoid accidentally moving valid header-level fields.
- This transformer should be registered in `manager.py` as `op7` (between the existing `op6_clean_required` and `op8_multipart_array_ref`).
- Should follow the same pattern as existing transformers: a public entry-point function `fix_header_schemas(spec: dict) -> dict` that directly modifies `spec["components"]["headers"]` (no need for `recursive_walk` since this is a top-level, non-recursive fix).

## Suggested Key Classification

```python
# Keys valid on a JSON Schema Object (move into `schema`)
SCHEMA_KEYS = {
    "type", "properties", "required", "items", "enum", "format",
    "default", "minimum", "maximum", "exclusiveMinimum", "exclusiveMaximum",
    "minLength", "maxLength", "minItems", "maxItems", "pattern",
    "additionalProperties", "allOf", "anyOf", "oneOf", "not",
    "title", "description", "example", "examples",
    "readOnly", "writeOnly", "nullable", "discriminator", "xml", "externalDocs",
}

# Keys valid on a Header Object (keep at top level)
HEADER_META_KEYS = {
    "description", "required", "deprecated", "allowEmptyValue",
    "style", "explode", "allowReserved", "example", "examples",
    "schema", "content",
}
```

## References

- [OpenAPI 3.0 Header Object](https://spec.openapis.org/oas/v3.0.3#header-object)
- [OpenAPI 3.1 Header Object](https://spec.openapis.org/oas/v3.1.0#header-object)
- [swift-openapi-generator](https://github.com/apple/swift-openapi-generator)
