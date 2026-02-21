# DeepLAPI

A Swift package providing a type-safe client for the [DeepL API](https://developers.deepl.com/docs), generated from the official OpenAPI specification using [swift-openapi-generator](https://github.com/apple/swift-openapi-generator).

## Package Structure

```
Sources/
  DeepLAPITypes/          — Generated types + custom extensions
    GeneratedSources/
      Types.swift         — All request/response types (generated, do not edit)
    AuthenticationMiddleware.swift
    DeepLAPITypes.swift   — Add custom type extensions here
  DeepLAPI/               — Generated client + custom utilities
    GeneratedSources/
      Client.swift        — HTTP client (generated, do not edit)
    DeepLAPI.swift        — Add custom client helpers here
Tests/
  DeepLAPITests/
    DeepLAPITests.swift
```

Two library products are exported:

- **`DeepLAPITypes`** — types only, no networking dependency; useful for targets that only need to encode/decode DeepL data.
- **`DeepLAPI`** — full client including `AsyncHTTPClient` transport.

## Requirements

- Swift 5.9+ / Xcode 15+
- [uv](https://docs.astral.sh/uv/) (for regenerating from the OpenAPI spec)

## Setup

Copy `.env.example` to `.env` and set your API key:

```
DEEPL_API_KEY=your_deepl_api_key_here
```

Free-tier keys end with `:fx`. The client detects this automatically and routes to `api-free.deepl.com`.

## Using the Client

```swift
import DeepLAPI
import DeepLAPITypes
import OpenAPIAsyncHTTPClient

let apiKey = "your_key_here"
let isFree = apiKey.hasSuffix(":fx")
let serverURL = try isFree ? Servers.Server2.url() : Servers.Server1.url()

let client = Client(
    serverURL: serverURL,
    transport: AsyncHTTPClientTransport(),
    middlewares: [AuthenticationMiddleware(apiKey: "DeepL-Auth-Key \(apiKey)")]
)

// Translate text
let response = try await client.translateText(
    body: .json(.init(
        text: ["Hello, world!"],
        source_lang: .EN,
        target_lang: .DE
    ))
)

let translations = try response.ok.body.json.translations
```

All request and response types map directly to the [DeepL API reference](https://developers.deepl.com/docs/api-reference/translate). Use Xcode autocomplete or browse `Types.swift` to discover available parameters.

## Running Tests

Tests make live API calls. Ensure `.env` contains a valid `DEEPL_API_KEY`.

```bash
swift test
```

## Code Generation

The Swift code is generated from the official DeepL OpenAPI specification. The pipeline is:

1. `original_openapi.json` — downloaded from the DeepL GitHub repo, committed as-is
2. Python transformations (op1–op9) — fix spec issues incompatible with swift-openapi-generator
3. `openapi-overlay.json` — additional spec patches applied after transformations
4. `openapi.json` — the final spec used for code generation
5. `make generate` — produces `Types.swift` and `Client.swift`

### Regenerate everything from the latest upstream spec

```bash
# Download the latest spec and re-run all transformations + generation
make regenerate
```

This uses the local clone of [swift-package-generator-based-on-openapi](https://github.com/atacan/swift-package-generator-based-on-openapi) via `uv run`. See the `Makefile` for the exact path.

### Regenerate Swift code only (spec already up to date)

```bash
make generate
```

### When the spec changes and generation breaks

Errors from `make generate` fall into two categories:

**Fix in `openapi-overlay.json`** — for issues specific to one endpoint (e.g. a missing `description` on a single response). Use the JSONPath overlay syntax documented in `.claude/skills/openapi-overlay/SKILL.md`.

**Fix in the Python tool** — for systematic issues that affect many parts of the spec (e.g. misplaced schema definitions, wrong field structure). Write a spec file describing the problem and the required transformation, following the pattern of `header-schema-fix-spec.md` and `misplaced-schemas-in-headers-spec.md` in this repo.

## Dependencies

| Package | Role |
|---|---|
| [swift-openapi-generator](https://github.com/apple/swift-openapi-generator) | Generates `Types.swift` and `Client.swift` from `openapi.json` |
| [swift-openapi-runtime](https://github.com/apple/swift-openapi-runtime) | Runtime support for the generated client |
| [swift-openapi-async-http-client](https://github.com/swift-server/swift-openapi-async-http-client) | `AsyncHTTPClient`-backed transport |
| [UsefulThings](https://github.com/atacan/UsefulThings) | `getEnvironmentVariable(_:from:)` for reading `.env` in tests |

Resolved versions are pinned in `Package.resolved`.
