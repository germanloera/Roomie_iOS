import SwiftUI

// MARK: - Roomie Typography

/// Escala tipográfica de la app: Fraunces para títulos y cifras, DM Sans para lo demás.
/// Todos los estilos crecen con el tamaño de texto del sistema.
public enum RoomieTextStyle {
    /// Cifras grandes y bienvenida.
    case display
    /// Título de pantalla.
    case title
    /// Título de hoja o de tarjeta.
    case heading
    case body
    /// Nombres, montos y botones.
    case bodyStrong
    /// Texto secundario.
    case caption
    /// Etiquetas, chips y acciones pequeñas.
    case captionStrong
    /// Encabezado de sección; se muestra en mayúsculas.
    case section

    public var font: Font {
        switch self {
        case .display: .fraunces(.regular, size: 32, relativeTo: .largeTitle)
        case .title: .fraunces(.semiBold, size: 24, relativeTo: .title)
        case .heading: .fraunces(.semiBold, size: 20, relativeTo: .title3)
        case .body: .dmSans(.regular, size: 15, relativeTo: .body)
        case .bodyStrong: .dmSans(.semiBold, size: 15, relativeTo: .body)
        case .caption: .dmSans(.regular, size: 13, relativeTo: .footnote)
        case .captionStrong, .section: .dmSans(.semiBold, size: 13, relativeTo: .footnote)
        }
    }

    public var tracking: CGFloat { self == .section ? 0.65 : 0 }

    /// Se suma al interlineado propio de la fuente.
    public var lineSpacing: CGFloat {
        switch self {
        case .body, .bodyStrong: 2
        default: 0
        }
    }
}

public extension View {
    func roomieFont(_ style: RoomieTextStyle) -> some View {
        font(style.font)
            .tracking(style.tracking)
            .lineSpacing(style.lineSpacing)
            .textCase(style == .section ? .uppercase : nil)
    }
}
