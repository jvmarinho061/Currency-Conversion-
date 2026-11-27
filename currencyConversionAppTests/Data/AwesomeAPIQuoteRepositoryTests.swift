import Foundation
import Testing
@testable import currencyConversionApp

@MainActor
struct AwesomeAPIQuoteRepositoryTests {
    let httpClient = HTTPClientStub()

    // Formatos copiados de respostas reais da AwesomeAPI (reduzidas).
    static let availableJSON = """
    {"USD-BRL": "Dólar Americano/Real Brasileiro", "USD-EUR": "Dólar Americano/Euro", "EUR-BRL": "Euro/Real Brasileiro"}
    """

    static let latestJSON = """
    {
      "USDBRL": {"code": "USD", "codein": "BRL", "name": "Dólar Americano/Real Brasileiro", "high": "5.8254", "low": "5.7115",
                 "varBid": "-0.0745", "pctChange": "-1.279851", "bid": "5.7465", "ask": "5.748",
                 "timestamp": "1795716365", "create_date": "2026-11-26 15:06:05"},
      "USDEUR": {"code": "USD", "codein": "EUR", "name": "Dólar Americano/Euro", "high": "0.91259998", "low": "0.90990001",
                 "varBid": "-0.00002", "pctChange": "-0.002197", "bid": "0.91156", "ask": "0.9116",
                 "timestamp": "1795716357", "create_date": "2026-11-26 15:05:57"}
    }
    """

    init() {
        httpClient.responses = [
            "json/available": .init(statusCode: 200, body: Self.availableJSON),
            "json/last": .init(statusCode: 200, body: Self.latestJSON),
        ]
    }

    @Test func converteOsTextosDaAPIParaDecimalEDate() async throws {
        let repository = AwesomeAPIQuoteRepository(httpClient: httpClient)

        let quotes = try await repository.latestQuotes(base: .usd, targets: [.brl, .eur])
        let brl = try #require(quotes.first { $0.target == .brl })

        #expect(brl.base == .usd)
        #expect(brl.bid == Decimal(string: "5.7465"))
        #expect(brl.percentChange == Decimal(string: "-0.01279851"))  // -1,279851% como fração
        #expect(brl.updatedAt == Date(timeIntervalSince1970: 1_795_716_365))
    }

    @Test func pedeSoOsParesQueExistemNaAPI() async throws {
        let repository = AwesomeAPIQuoteRepository(httpClient: httpClient)

        // USD-BTC não está na lista de disponíveis; pedir esse par derrubaria a requisição.
        _ = try await repository.latestQuotes(base: .usd, targets: [.brl, .eur, .btc])

        let lastURL = try #require(httpClient.requestedURLs.last)
        #expect(lastURL.path().hasSuffix("json/last/USD-BRL,USD-EUR"))
    }

    @Test func naoChamaACotacaoQuandoNenhumParExiste() async throws {
        let repository = AwesomeAPIQuoteRepository(httpClient: httpClient)

        let quotes = try await repository.latestQuotes(base: .jpy, targets: [.btc])

        #expect(quotes.isEmpty)
        #expect(httpClient.requestCount(containing: "json/last") == 0)
    }

    @Test func cotaParesComBasesDiferentesNumaRequisicao() async throws {
        httpClient.responses["json/last"] = .init(statusCode: 200, body: """
        {"USDBRL": {"code": "USD", "codein": "BRL", "bid": "5.24", "pctChange": "0.32", "timestamp": "1795716365"},
         "EURBRL": {"code": "EUR", "codein": "BRL", "bid": "5.67", "pctChange": "-0.18", "timestamp": "1795716365"}}
        """)
        let repository = AwesomeAPIQuoteRepository(httpClient: httpClient)

        let quotes = try await repository.latestQuotes(for: [
            CurrencyPair(base: .usd, target: .brl),
            CurrencyPair(base: .eur, target: .brl),
        ])

        #expect(httpClient.requestCount(containing: "json/last") == 1)
        let eur = try #require(quotes.first { $0.base == .eur })
        #expect(eur.target == .brl)
        #expect(eur.bid == Decimal(string: "5.67"))
    }

    @Test func chamadasSimultaneasCompartilhamAListaDePares() async throws {
        let repository = AwesomeAPIQuoteRepository(httpClient: httpClient)

        async let first = repository.latestQuotes(base: .usd, targets: [.brl])
        async let second = repository.latestQuotes(base: .usd, targets: [.eur])
        _ = try await (first, second)

        #expect(httpClient.requestCount(containing: "json/available") == 1)
    }

    @Test func baixaAListaDeParesUmaVezSo() async throws {
        let repository = AwesomeAPIQuoteRepository(httpClient: httpClient)

        _ = try await repository.latestQuotes(base: .usd, targets: [.brl])
        _ = try await repository.latestQuotes(base: .usd, targets: [.eur])

        #expect(httpClient.requestCount(containing: "json/available") == 1)
        #expect(httpClient.requestCount(containing: "json/last") == 2)
    }

    @Test func transformaStatusDeErroEmNetworkError() async {
        httpClient.responses["json/last"] = .init(
            statusCode: 404,
            body: #"{"status": 404, "code": "CoinNotExists", "message": "moeda nao encontrada USD-XYZ"}"#
        )
        let repository = AwesomeAPIQuoteRepository(httpClient: httpClient)

        await #expect(throws: NetworkError.httpStatus(404)) {
            try await repository.latestQuotes(base: .usd, targets: [.brl])
        }
    }

    @Test func rejeitaValorQueNaoEhNumero() async {
        httpClient.responses["json/last"] = .init(statusCode: 200, body: """
        {"USDBRL": {"code": "USD", "codein": "BRL", "bid": "abc", "pctChange": "0.1", "timestamp": "1795716365"}}
        """)
        let repository = AwesomeAPIQuoteRepository(httpClient: httpClient)

        await #expect(throws: NetworkError.invalidResponse) {
            try await repository.latestQuotes(base: .usd, targets: [.brl])
        }
    }
}
