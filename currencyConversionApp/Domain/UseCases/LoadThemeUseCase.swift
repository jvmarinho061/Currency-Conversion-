/// Lê o tema escolhido pela pessoa; `nil` significa seguir o aparelho.
struct LoadThemeUseCase {
    let repository: any ThemeRepository

    func execute() -> AppTheme? {
        repository.savedTheme()
    }
}
