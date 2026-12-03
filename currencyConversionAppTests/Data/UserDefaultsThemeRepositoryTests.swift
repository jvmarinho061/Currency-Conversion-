import Foundation
import Testing
@testable import currencyConversionApp

@MainActor
struct UserDefaultsThemeRepositoryTests {
    /// Cada teste usa uma suite própria, apagada no fim, para não tocar nas preferências do app.
    private func withRepository(_ body: (UserDefaultsThemeRepository) throws -> Void) throws {
        let suite = "theme-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        try body(UserDefaultsThemeRepository(defaults: defaults))
    }

    @Test func devolveOTemaSalvo() throws {
        try withRepository { repository in
            repository.save(.dark)
            #expect(repository.savedTheme() == .dark)
        }
    }

    @Test func semValorSalvoDevolveNil() throws {
        try withRepository { #expect($0.savedTheme() == nil) }
    }

    @Test func valorInvalidoDevolveNil() throws {
        try withRepository { repository in
            repository.defaults.set("sepia", forKey: UserDefaultsThemeRepository.key)
            #expect(repository.savedTheme() == nil)
        }
    }
}
