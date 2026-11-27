import SwiftUI

/// A estrutura principal do app: as três abas do Figma.
///
/// Favoritas e Histórico ainda não existem; mostram "Em breve" até virarem
/// funcionalidades de verdade.
struct MainTabView: View {
    let home: HomeView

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
        // O design só define cores claras. Até existir um tema escuro,
        // o app fica no modo claro para não misturar os dois.
        .preferredColorScheme(.light)
    }

    private func comingSoon(systemImage: String, description: String) -> some View {
        ContentUnavailableView("Em breve", systemImage: systemImage, description: Text(description))
            .background(.appBackground)
    }
}
