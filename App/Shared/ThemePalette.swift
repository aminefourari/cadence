import SwiftUI

// Colors and type of each theme, shared by the app and its desktop widget.

enum AppThemeMode: String, CaseIterable, Identifiable {
    case dynamic
    case cozy
    case blossom
    case coder

    var id: String { rawValue }
    /// Themes with no light palette; they ignore the Light/Dark/System setting.
    var isDarkOnly: Bool { self == .coder }
    var title: String {
        switch self {
        case .dynamic: return "Dynamic"
        case .cozy: return "Cozy"
        case .blossom: return "Blossom"
        case .coder: return "Coder"
        }
    }
    var subtitle: String {
        switch self {
        case .dynamic: return "Crisp type, coral light"
        case .cozy: return "Firelight, serif warmth, slower rhythm"
        case .blossom: return "Rose petals, rounded softness"
        case .coder: return "Night city, terminal green"
        }
    }

    /// Bundled Unsplash photo (Assets.xcassets) used by the "Theme photo" background.
    var photoName: String {
        switch self {
        case .dynamic: return "ThemeDynamic"
        case .cozy: return "ThemeCozy"
        case .blossom: return "ThemeBlossom"
        case .coder: return "ThemeCoder"
        }
    }

    var photoCredit: String {
        switch self {
        case .dynamic: return "Lison Zhao on Unsplash"
        case .cozy: return "Clay Banks on Unsplash"
        case .blossom: return "Anita Austvika on Unsplash"
        case .coder: return "Caroline Ross on Unsplash"
        }
    }
}

struct ThemePalette {
    let ink: Color
    let inkDeep: Color
    let surface: Color
    let surfaceHigh: Color
    let backgroundEnd: Color
    let cream: Color
    let muted: Color
    let mutedDim: Color
    let accent: Color
    let accentLight: Color
    let amber: Color
    let mint: Color
    let sky: Color
    let danger: Color
    let hairline: Color
    let panelFill: Color
    let onAccent: Color
    let controlFill: Color
    let controlFillHover: Color
    let controlStroke: Color
    let strongFill: Color
    let shadow: Color
    let imageVeil: Color

    static let dynamic = ThemePalette(
        ink: Color(hex: 0x12100D),
        inkDeep: Color(hex: 0x0C0B09),
        surface: Color(hex: 0x1B1712),
        surfaceHigh: Color(hex: 0x26201A),
        backgroundEnd: Color(hex: 0x17130F),
        cream: Color(hex: 0xF6EEE1),
        muted: Color(hex: 0xA99D8D),
        mutedDim: Color(hex: 0x70665A),
        accent: Color(hex: 0xF36F4D),
        accentLight: Color(hex: 0xFFA57F),
        amber: Color(hex: 0xE7BE6B),
        mint: Color(hex: 0x9DC9A9),
        sky: Color(hex: 0x91B9D0),
        danger: Color(hex: 0xE57B65),
        hairline: Color.white.opacity(0.075),
        panelFill: Color(hex: 0x1D1813).opacity(0.86),
        onAccent: Color(hex: 0x12100D),
        controlFill: Color.white.opacity(0.05),
        controlFillHover: Color.white.opacity(0.09),
        controlStroke: Color.white.opacity(0.075),
        strongFill: Color.white.opacity(0.085),
        shadow: Color.black.opacity(0.3),
        imageVeil: Color(hex: 0x0C0B09).opacity(0.72)
    )

    static let cozy = ThemePalette(
        ink: Color(hex: 0x23130A),
        inkDeep: Color(hex: 0x160B05),
        surface: Color(hex: 0x2E1A0D),
        surfaceHigh: Color(hex: 0x3D2414),
        backgroundEnd: Color(hex: 0x33180A),
        cream: Color(hex: 0xFCEBD2),
        muted: Color(hex: 0xD2AE88),
        mutedDim: Color(hex: 0x977353),
        accent: Color(hex: 0xF28F4A),
        accentLight: Color(hex: 0xFFC48A),
        amber: Color(hex: 0xF6C46C),
        mint: Color(hex: 0xB3C99A),
        sky: Color(hex: 0xC9B8A6),
        danger: Color(hex: 0xE07A5F),
        hairline: Color(hex: 0xFFD9A8).opacity(0.1),
        panelFill: Color(hex: 0x2A160A).opacity(0.8),
        onAccent: Color(hex: 0x1E0F06),
        controlFill: Color(hex: 0xFFD9A8).opacity(0.06),
        controlFillHover: Color(hex: 0xFFD9A8).opacity(0.11),
        controlStroke: Color(hex: 0xFFD9A8).opacity(0.1),
        strongFill: Color(hex: 0xFFD9A8).opacity(0.1),
        shadow: Color(hex: 0x0A0402).opacity(0.4),
        imageVeil: Color(hex: 0x160B05).opacity(0.5)
    )

    static let dynamicLight = ThemePalette(
        ink: Color(hex: 0xF4EBDD),
        inkDeep: Color(hex: 0xECE0CF),
        surface: Color(hex: 0xF8F1E6),
        surfaceHigh: Color(hex: 0xFFFBF4),
        backgroundEnd: Color(hex: 0xEADCC9),
        cream: Color(hex: 0x241C15),
        muted: Color(hex: 0x6E6154),
        mutedDim: Color(hex: 0x998A79),
        accent: Color(hex: 0xD95A3E),
        accentLight: Color(hex: 0xB8442D),
        amber: Color(hex: 0x94651C),
        mint: Color(hex: 0x4E7D5F),
        sky: Color(hex: 0x4D7287),
        danger: Color(hex: 0xB84F3D),
        hairline: Color.black.opacity(0.075),
        panelFill: Color(hex: 0xFFFAF2).opacity(0.9),
        onAccent: Color(hex: 0x1B120D),
        controlFill: Color.black.opacity(0.035),
        controlFillHover: Color.black.opacity(0.065),
        controlStroke: Color.black.opacity(0.08),
        strongFill: Color.black.opacity(0.07),
        shadow: Color.black.opacity(0.12),
        imageVeil: Color(hex: 0xF4EBDD).opacity(0.66)
    )

    static let blossom = ThemePalette(
        ink: Color(hex: 0x1E1219),
        inkDeep: Color(hex: 0x150C12),
        surface: Color(hex: 0x281821),
        surfaceHigh: Color(hex: 0x35202C),
        backgroundEnd: Color(hex: 0x25131D),
        cream: Color(hex: 0xFBE9F0),
        muted: Color(hex: 0xC9A3B5),
        mutedDim: Color(hex: 0x8F6A7D),
        accent: Color(hex: 0xF27BA8),
        accentLight: Color(hex: 0xFFB3CF),
        amber: Color(hex: 0xF2C38B),
        mint: Color(hex: 0xA8D5C2),
        sky: Color(hex: 0xBBA9EA),
        danger: Color(hex: 0xE77A8A),
        hairline: Color.white.opacity(0.08),
        panelFill: Color(hex: 0x2A1822).opacity(0.88),
        onAccent: Color(hex: 0x1E1018),
        controlFill: Color.white.opacity(0.055),
        controlFillHover: Color.white.opacity(0.1),
        controlStroke: Color.white.opacity(0.08),
        strongFill: Color.white.opacity(0.09),
        shadow: Color.black.opacity(0.3),
        imageVeil: Color(hex: 0x150C12).opacity(0.72)
    )

    static let blossomLight = ThemePalette(
        ink: Color(hex: 0xFBEAF0),
        inkDeep: Color(hex: 0xF5DDE7),
        surface: Color(hex: 0xFDF2F6),
        surfaceHigh: Color(hex: 0xFFF9FB),
        backgroundEnd: Color(hex: 0xF2D4E1),
        cream: Color(hex: 0x3A1B2B),
        muted: Color(hex: 0x84576D),
        mutedDim: Color(hex: 0xAD8498),
        accent: Color(hex: 0xDB4F86),
        accentLight: Color(hex: 0xB8336A),
        amber: Color(hex: 0x9A6A2A),
        mint: Color(hex: 0x3F7D66),
        sky: Color(hex: 0x6D5BB5),
        danger: Color(hex: 0xC0475C),
        hairline: Color.black.opacity(0.07),
        panelFill: Color(hex: 0xFFF7FA).opacity(0.9),
        onAccent: Color(hex: 0xFFFFFF),
        controlFill: Color.black.opacity(0.035),
        controlFillHover: Color.black.opacity(0.065),
        controlStroke: Color.black.opacity(0.08),
        strongFill: Color.black.opacity(0.07),
        shadow: Color(hex: 0x6B2347).opacity(0.12),
        imageVeil: Color(hex: 0xFBEAF0).opacity(0.66)
    )

    static func resolve(_ mode: AppThemeMode, light: Bool) -> ThemePalette {
        switch (mode, light) {
        case (.dynamic, false): return .dynamic
        case (.dynamic, true): return .dynamicLight
        case (.cozy, false): return .cozy
        case (.cozy, true): return .cozyLight
        case (.blossom, false): return .blossom
        case (.blossom, true): return .blossomLight
        case (.coder, _): return .coder
        }
    }

    static let coder = ThemePalette(
        ink: Color(hex: 0x0B110D),
        inkDeep: Color(hex: 0x070B08),
        surface: Color(hex: 0x0F1712),
        surfaceHigh: Color(hex: 0x16211A),
        backgroundEnd: Color(hex: 0x0C1610),
        cream: Color(hex: 0xE3F2E7),
        muted: Color(hex: 0x8FA898),
        mutedDim: Color(hex: 0x5A6E61),
        accent: Color(hex: 0x4ADE80),
        accentLight: Color(hex: 0x86EFAC),
        amber: Color(hex: 0xF2C14E),
        mint: Color(hex: 0x5EEAD4),
        sky: Color(hex: 0x7DD3FC),
        danger: Color(hex: 0xFF6B6B),
        hairline: Color(hex: 0xBBF7D0).opacity(0.08),
        panelFill: Color(hex: 0x0C130E).opacity(0.82),
        onAccent: Color(hex: 0x04110A),
        controlFill: Color(hex: 0xBBF7D0).opacity(0.05),
        controlFillHover: Color(hex: 0xBBF7D0).opacity(0.1),
        controlStroke: Color(hex: 0xBBF7D0).opacity(0.08),
        strongFill: Color(hex: 0xBBF7D0).opacity(0.09),
        shadow: Color.black.opacity(0.45),
        imageVeil: Color(hex: 0x070B08).opacity(0.45)
    )

    static let cozyLight = ThemePalette(
        ink: Color(hex: 0xF3E7D2),
        inkDeep: Color(hex: 0xEBDCC4),
        surface: Color(hex: 0xF8EEDB),
        surfaceHigh: Color(hex: 0xFFF8EA),
        backgroundEnd: Color(hex: 0xE6D2B5),
        cream: Color(hex: 0x2A1D12),
        muted: Color(hex: 0x765F48),
        mutedDim: Color(hex: 0x9E8264),
        accent: Color(hex: 0xC77A2C),
        accentLight: Color(hex: 0x9A5A1C),
        amber: Color(hex: 0x93651E),
        mint: Color(hex: 0x5E7D50),
        sky: Color(hex: 0x617A8E),
        danger: Color(hex: 0xAF4D3C),
        hairline: Color.black.opacity(0.085),
        panelFill: Color(hex: 0xFFF7E9).opacity(0.9),
        onAccent: Color(hex: 0x1B120D),
        controlFill: Color.black.opacity(0.035),
        controlFillHover: Color.black.opacity(0.07),
        controlStroke: Color.black.opacity(0.085),
        strongFill: Color.black.opacity(0.075),
        shadow: Color.black.opacity(0.14),
        imageVeil: Color(hex: 0xF3E7D2).opacity(0.68)
    )
}

struct ThemeStyle {
    let fontDesign: Font.Design
    let typeScale: CGFloat
    let spacingScale: CGFloat
    let radiusScale: CGFloat

    static let dynamic = ThemeStyle(
        fontDesign: .default,
        typeScale: 1,
        spacingScale: 1,
        radiusScale: 1
    )

    static let cozy = ThemeStyle(
        fontDesign: .serif,
        typeScale: 1.035,
        spacingScale: 1.12,
        radiusScale: 1.18
    )

    static let blossom = ThemeStyle(
        fontDesign: .rounded,
        typeScale: 1.02,
        spacingScale: 1.06,
        radiusScale: 1.4
    )

    static let coder = ThemeStyle(
        fontDesign: .monospaced,
        typeScale: 0.94,
        spacingScale: 1,
        radiusScale: 0.75
    )

    static func resolve(_ mode: AppThemeMode) -> ThemeStyle {
        switch mode {
        case .dynamic: return .dynamic
        case .cozy: return .cozy
        case .blossom: return .blossom
        case .coder: return .coder
        }
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        let red = Double((hex >> 16) & 0xFF) / 255
        let green = Double((hex >> 8) & 0xFF) / 255
        let blue = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }
}
