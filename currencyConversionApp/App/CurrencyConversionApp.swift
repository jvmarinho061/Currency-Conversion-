import SwiftUI

/// Ponto de entrada do app. Só cria o container e mostra a primeira tela.
@main
struct CurrencyConversionApp: App {
    private let container = AppContainer()

    var body: some Scene {
        WindowGroup {
            container.makeMainView()
        }
    }
}
