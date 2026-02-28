# DeepLAPI

[![](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fatacan%2FDeepLAPI%2Fbadge%3Ftype%3Dswift-versions)](https://swiftpackageindex.com/atacan/DeepLAPI)
[![](https://img.shields.io/endpoint?url=https%3A%2F%2Fswiftpackageindex.com%2Fapi%2Fpackages%2Fatacan%2FDeepLAPI%2Fbadge%3Ftype%3Dplatforms)](https://swiftpackageindex.com/atacan/DeepLAPI)

A Swift package providing a type-safe client for the [DeepL API](https://developers.deepl.com/docs), generated from the official OpenAPI specification using [swift-openapi-generator](https://github.com/apple/swift-openapi-generator).

## Requirements

- Swift 5.9+ / Xcode 15+

## Installation

Add the package to your `Package.swift`:

```swift
.package(url: "https://github.com/atacan/DeepLAPI", branch: "main"),
```

Then add the dependency to your target. Use `DeepLAPI` for the full client, or `DeepLAPITypes` if you only need the types (no networking dependency):

```swift
.target(
    name: "MyTarget",
    dependencies: [
        .product(name: "DeepLAPI", package: "DeepLAPI"),
    ]
),
```

## API Key

Get your API key from [deepl.com/account](https://www.deepl.com/account/summary). Free-tier keys end with `:fx` and use a different base URL than Pro keys — see the client example below.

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

## Dependencies

| Package | Role |
|---|---|
| [swift-openapi-runtime](https://github.com/apple/swift-openapi-runtime) | Runtime support for the generated client |
| [swift-openapi-async-http-client](https://github.com/swift-server/swift-openapi-async-http-client) | `AsyncHTTPClient`-backed transport |
