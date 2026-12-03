/// Contrato para guardar a aparência escolhida.
protocol ThemeRepository {
    /// O tema salvo, ou `nil` se a pessoa ainda não escolheu nenhum.
    func savedTheme() -> AppTheme?
    func save(_ theme: AppTheme)
}
