import Foundation

/// Guarda o tema escolhido no `UserDefaults`.
struct UserDefaultsThemeRepository: ThemeRepository {
    static let key = "appTheme"

    let defaults: UserDefaults

    func savedTheme() -> AppTheme? {
        defaults.string(forKey: Self.key).flatMap(AppTheme.init(rawValue:))
    }

    func save(_ theme: AppTheme) {
        defaults.set(theme.rawValue, forKey: Self.key)
    }
}
