import Foundation

struct Currency: Identifiable, Hashable {
    let code: String
    let name: String
    var id: String { code }
}

extension Currency {
    static let brl = Currency(code: "BRL", name: "Real Brasileiro")
    static let usd = Currency(code: "USD", name: "Dólar Americano")
    static let eur = Currency(code: "EUR", name: "Euro")
    static let gbp = Currency(code: "GBP", name: "Libra Esterlina")
    static let jpy = Currency(code: "JPY", name: "Iene Japonês")
    static let cad = Currency(code: "CAD", name: "Dólar Canadense")
    static let chf = Currency(code: "CHF", name: "Franco Suíço")
    static let aud = Currency(code: "AUD", name: "Dólar Australiano")
    static let cny = Currency(code: "CNY", name: "Yuan Chinês")
    static let ars = Currency(code: "ARS", name: "Peso Argentino")
    static let btc = Currency(code: "BTC", name: "Bitcoin")

    static let supported: [Currency] = [.brl, .usd, .eur, .gbp, .jpy, .cad, .chf, .aud, .cny, .ars, .btc]
}
