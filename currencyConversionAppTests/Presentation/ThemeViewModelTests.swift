import Testing
@testable import currencyConversionApp

@MainActor
struct ThemeViewModelTests {
    private func makeViewModel(_ repository: ThemeRepositorySpy) -> ThemeViewModel {
        ThemeViewModel(
            loadTheme: LoadThemeUseCase(repository: repository),
            saveTheme: SaveThemeUseCase(repository: repository)
        )
    }

    @Test func comecaComOTemaSalvo() {
        #expect(makeViewModel(ThemeRepositorySpy(theme: .dark)).theme == .dark)
    }

    @Test func semEscolhaSegueOAparelho() {
        let repository = ThemeRepositorySpy()
        #expect(makeViewModel(repository).theme == nil)
        #expect(repository.savedThemes.isEmpty)
    }

    @Test func selecionarAtualizaESalva() {
        let repository = ThemeRepositorySpy(theme: .light)
        let viewModel = makeViewModel(repository)

        viewModel.select(.dark)

        #expect(viewModel.theme == .dark)
        #expect(repository.savedThemes == [.dark])
    }
}
