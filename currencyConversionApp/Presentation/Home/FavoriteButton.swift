import SwiftUI

/// A estrela do conversor: preenchida quando a conversão atual é favorita.
struct FavoriteButton: View {
    let isFavorite: Bool
    let onToggle: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: onToggle) {
            Image(systemName: isFavorite ? "star.fill" : "star")
                .font(.body.weight(.semibold))
                .foregroundStyle(isEnabled ? .brand : .textSecondary)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isFavorite ? "Remover das favoritas" : "Adicionar às favoritas")
    }
}

#Preview {
    @Previewable @State var isFavorite = false

    HStack {
        FavoriteButton(isFavorite: isFavorite) { withAnimation { isFavorite.toggle() } }
        FavoriteButton(isFavorite: false, onToggle: {})
            .disabled(true)
    }
    .padding()
}
