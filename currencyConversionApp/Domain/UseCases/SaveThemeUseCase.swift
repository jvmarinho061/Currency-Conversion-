/// Guarda o tema escolhido para as próximas aberturas do app.
struct SaveThemeUseCase {
    let repository: any ThemeRepository

    func execute(_ theme: AppTheme) {
        repository.save(theme)
    }
}
