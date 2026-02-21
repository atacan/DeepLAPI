import Testing
import DeepLAPI
import DeepLAPITypes
import OpenAPIAsyncHTTPClient
import OpenAPIRuntime
import UsefulThings
#if os(Linux)
@preconcurrency import struct Foundation.URL
@preconcurrency import struct Foundation.Data
@preconcurrency import struct Foundation.Date
#else
import struct Foundation.URL
import struct Foundation.Data
import struct Foundation.Date
#endif

// MARK: - Client factory

private func makeClient() throws -> Client {
    let envFileUrl = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent(".env")

    guard let apiKey = getEnvironmentVariable("DEEPL_API_KEY", from: envFileUrl) else {
        throw TestError.missingEnvironmentVariable("DEEPL_API_KEY")
    }

    let isFree = apiKey.hasSuffix(":fx")
    let serverURL = try isFree ? Servers.Server2.url() : Servers.Server1.url()

    return Client(
        serverURL: serverURL,
        transport: AsyncHTTPClientTransport(),
        middlewares: [AuthenticationMiddleware(apiKey: "DeepL-Auth-Key \(apiKey)")]
    )
}

private enum TestError: Error {
    case missingEnvironmentVariable(String)
    case unexpectedResponse
}

// MARK: - Tests

struct DeepLAPITests {

    @Test func translateTextFromEnglishToGerman() async throws {
        let client = try makeClient()

        let response = try await client.translateText(
            body: .json(.init(
                text: ["Hello, world!"],
                source_lang: .EN,
                target_lang: .DE
            ))
        )

        let ok = try response.ok
        let translations = try #require(ok.body.json.translations)
        #expect(translations.count == 1)
        let translated = try #require(translations.first?.text)
        #expect(!translated.isEmpty)
    }

    @Test func translateMultipleTexts() async throws {
        let client = try makeClient()

        let texts = ["Good morning", "Good night"]
        let response = try await client.translateText(
            body: .json(.init(
                text: texts,
                target_lang: .DE
            ))
        )

        let translations = try #require(try response.ok.body.json.translations)
        #expect(translations.count == texts.count)
        for translation in translations {
            #expect(translation.text?.isEmpty == false)
        }
    }

    @Test func translateDetectsSourceLanguage() async throws {
        let client = try makeClient()

        let response = try await client.translateText(
            body: .json(.init(
                text: ["Bonjour le monde"],
                target_lang: .EN_hyphen_GB
            ))
        )

        let translation = try #require(try response.ok.body.json.translations?.first)
        #expect(translation.detected_source_language?.value1 == .FR)
        #expect(translation.text?.isEmpty == false)
    }
}
