# Transformer Spec: Move Misplaced Schemas from `components.headers` to `components.schemas`

## Problem

After running `swift-openapi-generator`, the following error occurs:

```
Error: Failed to look up a JSON Reference. 'StyleId' was not found in schemas.
```

Several schema definitions are placed in `components.headers` in the DeepL OpenAPI spec, but are only ever referenced via `$ref: '#/components/schemas/...'` — they are **never** referenced as `$ref: '#/components/headers/...'`. The generator correctly rejects `$ref: '#/components/schemas/StyleId'` because `StyleId` does not exist under `components.schemas`.

## Affected Items in the DeepL Spec (as of Feb 2026)

| Name | Location in spec | Referenced as |
|---|---|---|
| `ConfiguredRules` | `components.headers` | `#/components/schemas/ConfiguredRules` |
| `CustomInstruction` | `components.headers` | `#/components/schemas/CustomInstruction` |
| `StyleId` | `components.headers` | `#/components/schemas/StyleId` |
| `StyleRuleLanguage` | `components.headers` | `#/components/schemas/StyleRuleLanguage` |
| `StyleRuleList` | `components.headers` | `#/components/schemas/StyleRuleList` |
| `StyleRuleName` | `components.headers` | `#/components/schemas/StyleRuleName` |

None of these 6 items are referenced as `#/components/headers/...` anywhere in the spec. Only `X-Trace-ID` is actually used as a proper header component ref.

## Root Cause

A bug in the upstream DeepL OpenAPI spec: schema definitions were accidentally written into `components.headers` instead of `components.schemas`.

## Required Transformation

Add a new transformer (suggested name: `op9_promote_schemas_from_headers.py`) that runs **after** op7 (header schema wrapping) and **before** op8 (or after op8 — order relative to op8 does not matter).

### Algorithm

1. Collect all `$ref` values in the spec matching `#/components/schemas/{name}`.
2. For each `{name}`:
   - If `{name}` is **missing** from `components.schemas` AND `{name}` **exists** in `components.headers`:
     - Extract the schema: if the header has a `schema` sub-key (added by op7), use that value; otherwise use the raw header object.
     - Add `{name}: <extracted_schema>` to `components.schemas`.
     - Remove `{name}` from `components.headers`.

### Example — Before (after op7 has run)

```json
"components": {
  "headers": {
    "StyleId": {
      "description": "A unique ID assigned to a style rule.",
      "example": "bd0a38f3-1831-440b-a8dd-2c702e2325ab",
      "schema": {
        "type": "string",
        "description": "A unique ID assigned to a style rule.",
        "example": "bd0a38f3-1831-440b-a8dd-2c702e2325ab"
      }
    }
  },
  "schemas": {}
}
```

And somewhere in the spec:
```json
{ "$ref": "#/components/schemas/StyleId" }
```

### Example — After

```json
"components": {
  "headers": {
    // StyleId has been removed
  },
  "schemas": {
    "StyleId": {
      "type": "string",
      "description": "A unique ID assigned to a style rule.",
      "example": "bd0a38f3-1831-440b-a8dd-2c702e2325ab"
    }
  }
}
```

## Implementation Notes

- The detection is purely data-driven: scan for `#/components/schemas/{name}` refs in the full spec, then check if the name is absent from `schemas` but present in `headers`. No hardcoded names needed.
- Extract from `header["schema"]` if present (i.e., after op7), falling back to the header object itself.
- This transformer should register as `op9` in `manager.py`.
- Suggested entry point: `promote_misplaced_schemas(spec: dict) -> dict`.
- Does **not** need `recursive_walk` — the schema promotion targets `components` directly, while the `$ref` scan can use a simple recursive search or `json.dumps` + regex.

## Relation to op7

op7 and this transformer address the same broken headers but from different angles:
- **op7** fixes headers that are missing `schema`/`content` by wrapping their keys — this makes them valid Header Objects.
- **This transformer** then notices that some of those headers are actually schemas (referenced via `#/components/schemas/...`), extracts their schema, and moves them to the right place.

Running op7 first simplifies this transformer: after op7, the schema to extract is always at `header["schema"]`.
