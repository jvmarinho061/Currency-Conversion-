import UIKit

/// Faz a troca de tema com um cross-dissolve nativo do UIKit.
///
/// O SwiftUI não anima a mudança de `preferredColorScheme` nem as cores
/// dinâmicas do asset catalog: ele apenas re-renderiza com a nova resolução.
/// Por isso a aparência atual é congelada em um snapshot, o tema é trocado e o
/// snapshot some com um fade.
enum ThemeTransition {
    /// O snapshot que está fazendo o fade, para não empilhar overlays quando a
    /// pessoa toca no botão várias vezes seguidas.
    private static var activeOverlay: UIView?

    /// Aplica `change` e dissolve a aparência anterior sobre a nova.
    ///
    /// Com Reduce Motion ativo, a troca é instantânea, como o sistema pede.
    static func perform(_ change: () -> Void) {
        guard let window = keyWindow, !UIAccessibility.isReduceMotionEnabled else {
            change()
            return
        }

        activeOverlay?.removeFromSuperview()
        let snapshot = window.snapshotView(afterScreenUpdates: false)

        change()

        guard let snapshot else { return }

        snapshot.frame = window.bounds
        snapshot.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        snapshot.isUserInteractionEnabled = false
        window.addSubview(snapshot)
        activeOverlay = snapshot

        UIView.animate(
            withDuration: 0.3,
            delay: 0,
            options: [.curveEaseInOut, .allowUserInteraction]
        ) {
            snapshot.alpha = 0
        } completion: { _ in
            snapshot.removeFromSuperview()
            if activeOverlay === snapshot {
                activeOverlay = nil
            }
        }
    }

    /// A janela que está na tela. O teclado e a status bar ficam em janelas do
    /// sistema, então não entram no cross-dissolve.
    private static var keyWindow: UIWindow? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }
    }
}
