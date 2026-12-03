import SwiftUI

extension View {
    /// O "card" do design: fundo de card, borda fina e cantos arredondados.
    ///
    /// Um modificador compartilhado evita repetir o mesmo trio de modificadores
    /// no conversor e nos gráficos, e mantém os cards iguais entre si.
    func cardStyle(cornerRadius: CGFloat) -> some View {
        background(.cardBackground, in: .rect(cornerRadius: cornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(.cardBorder)
            }
    }
}
