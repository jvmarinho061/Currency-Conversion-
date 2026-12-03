import SwiftUI

/// O botão de lua/sol que alterna entre os modos claro e escuro.
///
/// Parte do modo que está na tela, então funciona também quando o app ainda
/// está seguindo o aparelho. Só esta view lê o `colorScheme`.
struct ThemeToggleButton: View {
    @Environment(\.colorScheme) private var colorScheme
    let onSelect: (AppTheme) -> Void

    var body: some View {
        Button {
            onSelect(isDark ? .light : .dark)
        } label: {
            Image(systemName: isDark ? "sun.max.fill" : "moon.fill")
                .font(.body.weight(.semibold))
                .foregroundStyle(.brand)
                .frame(width: 44, height: 44)
                .background(.cardBackground, in: .circle)
                .overlay { Circle().strokeBorder(.cardBorder) }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isDark ? "Ativar modo claro" : "Ativar modo escuro")
    }

    private var isDark: Bool {
        colorScheme == .dark
    }
}

#Preview {
    ThemeToggleButton(onSelect: { _ in })
        .padding()
        .background(.appBackground)
}
