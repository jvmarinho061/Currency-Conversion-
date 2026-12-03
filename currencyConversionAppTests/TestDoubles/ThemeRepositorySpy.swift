@testable import currencyConversionApp

/// Guarda o tema em memória e registra o que foi salvo.
@MainActor
final class ThemeRepositorySpy: ThemeRepository {
    var theme: AppTheme?
    private(set) var savedThemes: [AppTheme] = []

    init(theme: AppTheme? = nil) {
        self.theme = theme
    }

    func savedTheme() -> AppTheme? {
        theme
    }

    func save(_ theme: AppTheme) {
        self.theme = theme
        savedThemes.append(theme)
    }
}
