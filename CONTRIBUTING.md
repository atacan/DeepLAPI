# Contributing

## Requirements

- Swift 5.9+ / Xcode 15+
- [uv](https://docs.astral.sh/uv/) — Python package manager used to run the bootstrapper
- A local clone of [swift-package-generator-based-on-openapi](https://github.com/atacan/swift-package-generator-based-on-openapi) at `/Users/atacan/Developer/Repositories/swift-package-generator-based-on-openapi`

## How the Code is Generated

The Swift client is fully generated — do not edit files under `GeneratedSources/`. The pipeline runs in this order:

```
original_openapi.json          ← downloaded from DeepLcom/openapi, committed as-is
        ↓
  Python transformations        ← op1–op9 in swift-package-generator-based-on-openapi
        ↓
  openapi-overlay.json          ← manual patches for spec-specific issues
        ↓
  openapi.json                  ← final spec (committed)
        ↓
  make generate                 ← produces Types.swift and Client.swift
```

To regenerate everything from the latest upstream spec:

```bash
make regenerate
```

To regenerate Swift code only (when `openapi.json` is already up to date):

```bash
make generate
```

## Fixing Generation Errors

When `make generate` fails, the fix goes in one of two places.

### Fix in `openapi-overlay.json`

Use this for issues specific to one or a few endpoints — a missing `description`, a wrong type on a single field, etc. The overlay uses JSONPath to target nodes and merge updates.

Example — adding a missing response description:

```json
{
  "target": "$.paths['/v2/some-endpoint'].get.responses['200']",
  "update": {
    "description": "Successful response."
  }
}
```

See `.claude/skills/openapi-overlay/SKILL.md` for full syntax reference.

### Fix in the Python transformer tool

Use this for systematic issues that affect many parts of the spec (wrong field structure, misplaced definitions, etc.). The tool lives in a separate repository.

Write a markdown spec file in this repo describing:
- The exact error from `make generate`
- Where in the spec the problem is
- The transformation rule (before/after examples)
- Suggested function name and registration order

See `header-schema-fix-spec.md` and `misplaced-schemas-in-headers-spec.md` for examples.

## Running Tests

Tests make live API calls against the DeepL API.

```bash
cp .env.example .env
# edit .env and set DEEPL_API_KEY
swift test
```

Free-tier keys end with `:fx` and are automatically routed to `api-free.deepl.com`.

## Custom Code

Generated files are read-only. Add custom logic in the non-generated files:

| File | Purpose |
|---|---|
| `Sources/DeepLAPITypes/DeepLAPITypes.swift` | Type extensions, convenience computed properties |
| `Sources/DeepLAPITypes/AuthenticationMiddleware.swift` | Auth header injection |
| `Sources/DeepLAPI/DeepLAPI.swift` | Client helper functions |

## Dependency Versions

Package versions are pinned in `Package.resolved`. To update all dependencies to their latest allowed versions:

```bash
swift package update
```

Commit the updated `Package.resolved` together with any code changes it requires.
