import Observation

/// O tema atual do app. Lê a escolha salva uma vez, ao ser criado.
@Observable
final class ThemeViewModel {
    /// `nil` até a primeira escolha: o app segue o modo do aparelho.
    private(set) var theme: AppTheme?

    private let saveTheme: SaveThemeUseCase

    init(loadTheme: LoadThemeUseCase, saveTheme: SaveThemeUseCase) {
        self.saveTheme = saveTheme
        theme = loadTheme.execute()
    }

    func select(_ theme: AppTheme) {
        self.theme = theme
        saveTheme.execute(theme)
    }
}
