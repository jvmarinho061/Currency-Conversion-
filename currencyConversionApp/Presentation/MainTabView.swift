import SwiftUI

/// A estrutura principal do app: as três abas do Figma.
///
/// Favoritas e Histórico ainda não existem; mostram "Em breve" até virarem
/// funcionalidades de verdade.
struct MainTabView: View {
    let home: HomeView
    let themeViewModel: ThemeViewModel

    var body: some View {
        TabView {
            Tab("Início", systemImage: "house") {
                home
            }
            Tab("Favoritas", systemImage: "star") {
                comingSoon(systemImage: "star", description: "Suas moedas favoritas vão aparecer aqui.")
            }
            Tab("Histórico", systemImage: "clock.arrow.circlepath") {
                comingSoon(systemImage: "clock.arrow.circlepath", description: "O histórico das cotações vai aparecer aqui.")
            }
        }
        // A cor de destaque do Figma (links, aba ativa), herdada por todas as telas.
        .tint(.positive)
        // As cores dos assets têm versão clara e escura; o sistema troca sozinho.
        .preferredColorScheme(preferredColorScheme)
    }

    /// `nil` (nenhuma escolha ainda) deixa o app seguir o modo do aparelho.
    private var preferredColorScheme: ColorScheme? {
        switch themeViewModel.theme {
        case .light: .light
        case .dark: .dark
        case nil: nil
        }
    }

    private func comingSoon(systemImage: String, description: String) -> some View {
        ContentUnavailableView("Em breve", systemImage: systemImage, description: Text(description))
            .background(.appBackground)
    }
}
