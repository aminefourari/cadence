import AppKit
import SwiftUI

enum Theme {
    static var mode: AppThemeMode = .dynamic
    static var appearance: AppAppearance = .system

    static var style: ThemeStyle {
        .resolve(mode)
    }

    static var fontDesign: Font.Design { style.fontDesign }

    /// Theme-aware type. Monospaced faces stay monospaced in every theme.
    static func font(
        _ size: CGFloat,
        _ weight: Font.Weight = .regular,
        design: Font.Design? = nil
    ) -> Font {
        let resolved: Font.Design
        if design == .monospaced {
            resolved = .monospaced
        } else if mode != .dynamic {
            resolved = style.fontDesign
        } else {
            resolved = design ?? .default
        }
        return .system(size: size * style.typeScale, weight: weight, design: resolved)
    }

    /// Theme-aware padding and stack spacing.
    static func s(_ value: CGFloat) -> CGFloat {
        guard value != 0 else { return 0 }
        return (value * style.spacingScale * 2).rounded() / 2
    }

    /// Theme-aware corner radii: tighter in Dynamic, softer in Cozy.
    static func radius(_ value: CGFloat) -> CGFloat {
        guard value != 0 else { return 0 }
        return (value * style.radiusScale * 2).rounded() / 2
    }

    static var isLight: Bool {
        if mode.isDarkOnly { return false }
        switch appearance {
        case .light: return true
        case .dark: return false
        case .system:
            return NSApplication.shared.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .aqua
        }
    }

    static var palette: ThemePalette {
        .resolve(mode, light: isLight)
    }

    static var isCozy: Bool { mode == .cozy }
    static var ink: Color { palette.ink }
    static var inkDeep: Color { palette.inkDeep }
    static var surface: Color { palette.surface }
    static var surfaceHigh: Color { palette.surfaceHigh }
    static var backgroundEnd: Color { palette.backgroundEnd }
    static var cream: Color { palette.cream }
    static var muted: Color { palette.muted }
    static var mutedDim: Color { palette.mutedDim }
    static var accent: Color { palette.accent }
    static var accentLight: Color { palette.accentLight }
    static var amber: Color { palette.amber }
    static var mint: Color { palette.mint }
    static var sky: Color { palette.sky }
    static var danger: Color { palette.danger }
    static var hairline: Color { palette.hairline }
    static var panelFill: Color { palette.panelFill }
    static var onAccent: Color { palette.onAccent }
    static var controlFill: Color { palette.controlFill }
    static var controlFillHover: Color { palette.controlFillHover }
    static var controlStroke: Color { palette.controlStroke }
    static var strongFill: Color { palette.strongFill }
    static var shadow: Color { palette.shadow }
    static var imageVeil: Color { palette.imageVeil }
}

extension PomodoroPhase {
    var accent: Color {
        switch self {
        case .focus: return Theme.accent
        case .shortBreak: return Theme.mint
        case .longBreak: return Theme.sky
        }
    }
}

struct AppBackground: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if model.backgroundStyle == .theme, let image = NSImage(named: model.themeMode.photoName) {
                imageBackground(image)
                if model.themeMode == .blossom {
                    PetalFall()
                } else if model.themeMode == .cozy {
                    Firelight()
                } else if model.themeMode == .coder {
                    CodeScreen(imageSize: image.size)
                }
            } else if model.backgroundStyle == .image, let image = model.backgroundImage {
                imageBackground(image)
            } else if model.backgroundStyle == .video, let url = model.backgroundVideoURL {
                LoopingVideoView(url: url)
                    .overlay { Theme.imageVeil }
                    .overlay {
                        LinearGradient(
                            colors: [Theme.inkDeep.opacity(0.3), .clear, Theme.inkDeep.opacity(0.6)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    }
            } else {
                AnimatedBackgroundView(scene: model.animatedBackground)
            }

            LinearGradient(
                colors: [
                    Color.black.opacity(Theme.isLight ? 0.025 : 0.12),
                    .clear,
                    Color.black.opacity(Theme.isLight ? 0.06 : 0.2)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.5), value: model.backgroundStyle)
        .animation(.easeInOut(duration: 0.5), value: model.animatedBackground)
        .animation(.easeInOut(duration: 0.5), value: model.themeMode)
    }

    private func imageBackground(_ image: NSImage) -> some View {
        GeometryReader { geometry in
            Image(nsImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: geometry.size.width, height: geometry.size.height)
                .clipped()
                .overlay {
                    Theme.imageVeil
                }
                .overlay {
                    LinearGradient(
                        colors: [
                            Theme.inkDeep.opacity(Theme.isLight ? 0.36 : 0.42),
                            .clear,
                            Theme.inkDeep.opacity(Theme.isLight ? 0.62 : 0.7)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
                .overlay {
                    RadialGradient(
                        colors: [Theme.accent.opacity(Theme.isLight ? 0.12 : 0.1), .clear],
                        center: .topTrailing,
                        startRadius: 20,
                        endRadius: 700
                    )
                }
        }
    }
}

struct AnimatedBackgroundView: View {
    let scene: AnimatedBackground
    var compact = false

    var body: some View {
        // The landscape only sways and drifts a few points per second, so it redraws at
        // 10 fps; falling rain and snow need the full rate and get their own cheap layer.
        ZStack {
            layer(.scenery, fps: 10)
            layer(.weather, fps: compact ? 12 : 30)
        }
        .clipped()
    }

    private func layer(_ part: SceneLayer, fps: Double) -> some View {
        AmbientTimeline(fps: fps) { time in
            switch scene {
            case .rainyForest:
                ForestScene(layer: part, time: time, compact: compact, weather: .rain)
            case .rainyCafe:
                CafeRainScene(layer: part, time: time, compact: compact)
            case .cityRain:
                CityRainScene(layer: part, time: time, compact: compact)
            case .snowyForest:
                ForestScene(layer: part, time: time, compact: compact, weather: .snow)
            }
        }
    }
}

/// Redraws `content` at `fps`, stopping for Reduce Motion and whenever it can't be seen.
///
/// Not a `TimelineView`: while one is active, SwiftUI updates the window at the display's
/// full rate whatever the schedule asks for (a constant ~26% of an M1 core, even at 10 fps).
struct AmbientTimeline<Content: View>: View {
    let fps: Double
    var paused = false
    @ViewBuilder let content: (Double) -> Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.animationsPaused) private var animationsPaused
    @State private var time = Date.timeIntervalSinceReferenceDate

    var body: some View {
        let stopped = paused || reduceMotion || animationsPaused
        content(time)
            .task(id: stopped) {
                while !stopped && !Task.isCancelled {
                    let now = Date.timeIntervalSinceReferenceDate
                    time = now
                    // Wake on whole multiples of the interval, so timelines share their wake-ups.
                    let next = ((now * fps).rounded(.down) + 1) / fps
                    try? await Task.sleep(for: .seconds(next - now), tolerance: .milliseconds(2))
                }
            }
    }
}

/// Cherry petals drifting over the Blossom theme photo.
private struct PetalFall: View {
    var body: some View {
        AmbientTimeline(fps: 30) { time in
            Canvas { context, size in
                for index in 0..<28 {
                    let r = { (salt: Double) in fract(sin(Double(index) * 12.9898 + salt * 78.233) * 43758.5453) }
                    let speed = 0.025 + r(1) * 0.03
                    let progress = fract(time * speed + r(2))
                    let sway = sin(time * (0.5 + r(3) * 0.6) + r(4) * 6) * size.width * 0.04
                    let x = size.width * (r(5) * 1.2 - 0.1) + progress * size.width * 0.18 + sway
                    let y = size.height * (progress * 1.15 - 0.08)
                    let scale = 5 + r(6) * 7
                    let spin = Angle.radians(time * (0.6 + r(7)) + r(8) * 6)
                    // Flutter: squash the petal's width as it turns.
                    let flutter = 0.45 + abs(sin(time * (1.2 + r(9)) + r(10) * 5)) * 0.55

                    var petal = context
                    petal.translateBy(x: x, y: y)
                    petal.rotate(by: spin)
                    petal.scaleBy(x: flutter, y: 1)
                    let rect = CGRect(x: -scale * 0.6, y: -scale, width: scale * 1.2, height: scale * 2)
                    petal.fill(
                        Path(ellipseIn: rect),
                        with: .color(Color(hex: index.isMultiple(of: 3) ? 0xFFE3EE : 0xF9B6CF).opacity(0.55 + r(11) * 0.3))
                    )
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func fract(_ value: Double) -> Double { value - floor(value) }
}

/// Flickering hearth glow and rising embers over the Cozy theme photo.
private struct Firelight: View {
    var body: some View {
        AmbientTimeline(fps: 30) { time in
            // Two detuned sines read as an uneven flame rather than a pulse.
            let flicker = 0.8 + 0.12 * sin(time * 7.3) + 0.08 * sin(time * 12.9 + 1.7)
            GeometryReader { geometry in
                let size = geometry.size
                ZStack {
                    RadialGradient(
                        colors: [Color(hex: 0xFF9A45).opacity(0.32 * flicker), Color(hex: 0xC2501C).opacity(0.12 * flicker), .clear],
                        center: UnitPoint(x: 0.6, y: 0.68),
                        startRadius: 0,
                        endRadius: max(size.width, size.height) * 0.6
                    )
                    .blendMode(.screen)

                    Canvas { context, size in
                        for index in 0..<22 {
                            let r = { (salt: Double) in fract(sin(Double(index) * 12.9898 + salt * 78.233) * 43758.5453) }
                            let progress = fract(time * (0.03 + r(1) * 0.04) + r(2))
                            let sway = sin(time * (0.8 + r(3)) + r(4) * 6) * size.width * 0.025
                            let x = size.width * (0.42 + r(5) * 0.36) + sway
                            let y = size.height * (0.8 - progress * 0.9)
                            let radius = 1 + r(6) * 1.8
                            // Embers brighten as they leave the fire and fade as they cool.
                            let glow = sin(progress * .pi) * (0.6 + 0.4 * sin(time * (5 + r(7) * 4) + r(8) * 6))
                            let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
                            context.fill(Path(ellipseIn: rect.insetBy(dx: -radius * 1.5, dy: -radius * 1.5)),
                                         with: .color(Color(hex: 0xFF8A3D).opacity(0.18 * glow)))
                            context.fill(Path(ellipseIn: rect), with: .color(Color(hex: 0xFFD08A).opacity(0.85 * glow)))
                        }
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func fract(_ value: Double) -> Double { value - floor(value) }
}

/// Code typing on the monitor and a build running on the laptop in the Coder theme photo.
private struct CodeScreen: View {
    let imageSize: CGSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Screen corners in ThemeCoder.jpg as fractions of the photo: top-left, top-right, bottom-right, bottom-left.
    private static let monitor = [CGPoint(x: 1072, y: 850), CGPoint(x: 1425, y: 925), CGPoint(x: 1422, y: 1305), CGPoint(x: 1070, y: 1105)]
        .map { CGPoint(x: $0.x / 2400, y: $0.y / 1600) }
    private static let laptop = [CGPoint(x: 735, y: 1020), CGPoint(x: 930, y: 1025), CGPoint(x: 925, y: 1145), CGPoint(x: 735, y: 1142)]
        .map { CGPoint(x: $0.x / 2400, y: $0.y / 1600) }
    /// Logical size the screens are drawn at before being warped onto the photo.
    private static let canvas = CGSize(width: 480, height: 330)

    var body: some View {
        GeometryReader { geometry in
            // Same math as `scaledToFill` + center crop in `AppBackground.imageBackground`.
            let scale = max(geometry.size.width / imageSize.width, geometry.size.height / imageSize.height)
            let origin = CGPoint(
                x: (geometry.size.width - imageSize.width * scale) / 2,
                y: (geometry.size.height - imageSize.height * scale) / 2
            )
            let place = { (corners: [CGPoint]) in
                corners.map { CGPoint(x: origin.x + $0.x * imageSize.width * scale, y: origin.y + $0.y * imageSize.height * scale) }
            }

            AmbientTimeline(fps: 20) { now in
                // Reduce Motion freezes on a finished frame.
                let time = reduceMotion ? 40 : now
                ZStack(alignment: .topLeading) {
                    screen(CodeLine.editor, rows: 14, speed: 24, time: time, corners: place(Self.monitor))
                    screen(CodeLine.terminal, rows: 9, speed: 18, time: time + 7, corners: place(Self.laptop))
                }
                .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
            }
        }
        .allowsHitTesting(false)
    }

    private func screen(_ script: [CodeLine], rows: Int, speed: Double, time: Double, corners: [CGPoint]) -> some View {
        Canvas { context, size in
            Self.draw(script, rows: rows, speed: speed, time: time, in: &context, size: size)
        }
        .frame(width: Self.canvas.width, height: Self.canvas.height)
        .projectionEffect(Self.projection(from: Self.canvas, to: corners))
    }

    private static func draw(_ script: [CodeLine], rows: Int, speed: Double, time: Double, in context: inout GraphicsContext, size: CGSize) {
        let bounds = CGRect(origin: .zero, size: size)
        context.fill(Path(bounds), with: .color(Color(hex: 0x050A07).opacity(0.9)))
        context.fill(Path(bounds), with: .radialGradient(
            Gradient(colors: [Color(hex: 0x4ADE80).opacity(0.08), .clear]),
            center: CGPoint(x: size.width * 0.3, y: size.height * 0.3), startRadius: 0, endRadius: size.width
        ))

        // Typing loops: the whole script, then a short pause before it clears.
        let length = script.reduce(0) { $0 + $1.cost }
        let typed = Int((time * speed).truncatingRemainder(dividingBy: Double(length) + speed * 3))
        var remaining = typed
        var visible: [(CodeLine, Int)] = []
        for line in script where remaining > 0 {
            visible.append((line, line.instant ? line.length : min(remaining, line.length)))
            remaining -= line.cost
        }
        visible = Array(visible.suffix(rows))

        let lineHeight = size.height / CGFloat(rows + 1)
        // Background ambience: dim enough that UI text drawn over the screens stays readable.
        context.opacity = 0.45
        for (row, entry) in visible.enumerated() {
            let (line, shown) = entry
            var text = Text("")
            var left = shown
            for token in line.tokens where left > 0 {
                text = text + Text(String(token.0.prefix(left))).foregroundColor(Color(hex: token.1))
                left -= token.0.count
            }
            if row == visible.count - 1, sin(time * 6) > 0 {
                text = text + Text("█").foregroundColor(Color(hex: 0x4ADE80))
            }
            context.draw(
                text.font(.system(size: lineHeight * 0.74, weight: .medium, design: .monospaced)),
                at: CGPoint(x: size.width * 0.04, y: lineHeight * (CGFloat(row) + 0.75)),
                anchor: .leading
            )
        }
    }

    /// Homography taking a `size` rect onto the quad `corners` (TL, TR, BR, BL), as a SwiftUI projection.
    static func projection(from size: CGSize, to corners: [CGPoint]) -> ProjectionTransform {
        let (p0, p1, p2, p3) = (corners[0], corners[1], corners[2], corners[3])
        let dx1 = p1.x - p2.x, dx2 = p3.x - p2.x, dx3 = p0.x - p1.x + p2.x - p3.x
        let dy1 = p1.y - p2.y, dy2 = p3.y - p2.y, dy3 = p0.y - p1.y + p2.y - p3.y
        let den = dx1 * dy2 - dx2 * dy1
        let g = (dx3 * dy2 - dx2 * dy3) / den
        let h = (dx1 * dy3 - dx3 * dy1) / den
        // Unit square -> quad, pre-scaled so the input is in points.
        var m = CATransform3DIdentity
        m.m11 = (p1.x - p0.x + g * p1.x) / size.width
        m.m21 = (p3.x - p0.x + h * p3.x) / size.height
        m.m41 = p0.x
        m.m12 = (p1.y - p0.y + g * p1.y) / size.width
        m.m22 = (p3.y - p0.y + h * p3.y) / size.height
        m.m42 = p0.y
        m.m14 = g / size.width
        m.m24 = h / size.height
        m.m44 = 1
        return ProjectionTransform(m)
    }
}

private struct CodeLine {
    let tokens: [(String, UInt32)]
    var instant = false

    var length: Int { tokens.reduce(0) { $0 + $1.0.count } }
    /// Output lines appear at once but still hold the screen for a beat.
    var cost: Int { instant ? 10 : max(length, 4) }

    static let kw: UInt32 = 0x4ADE80, fn: UInt32 = 0x86EFAC, str: UInt32 = 0xFDE68A
    static let num: UInt32 = 0x5EEAD4, plain: UInt32 = 0xD1FAE5, dim: UInt32 = 0x5B7A66, ok: UInt32 = 0x4ADE80

    static let editor: [CodeLine] = [
        CodeLine(tokens: [("// deep work, one block at a time", dim)]),
        CodeLine(tokens: [("use ", kw), ("cadence::{", plain), ("Timer", num), (", ", plain), ("Task", num), ("};", plain)]),
        CodeLine(tokens: [("", plain)]),
        CodeLine(tokens: [("fn ", kw), ("focus", fn), ("(task: &", plain), ("mut ", kw), ("Task", num), (") -> ", plain), ("Result", num), (" {", plain)]),
        CodeLine(tokens: [("    let ", kw), ("timer = ", plain), ("Timer", num), ("::", plain), ("new", fn), ("(", plain), ("25", num), (");", plain)]),
        CodeLine(tokens: [("    while ", kw), ("timer.", plain), ("running", fn), ("() {", plain)]),
        CodeLine(tokens: [("        task.", plain), ("advance", fn), ("()?;", plain)]),
        CodeLine(tokens: [("        if ", kw), ("task.", plain), ("blocked", fn), ("() { ", plain), ("break", kw), ("; }", plain)]),
        CodeLine(tokens: [("    }", plain)]),
        CodeLine(tokens: [("    log!(", fn), ("\"shipped {}\"", str), (", task.name);", plain)]),
        CodeLine(tokens: [("    ", plain), ("Ok", num), ("(task.", plain), ("ship", fn), ("())", plain)]),
        CodeLine(tokens: [("}", plain)]),
        CodeLine(tokens: [("", plain)]),
        CodeLine(tokens: [("#[test]", dim)]),
        CodeLine(tokens: [("fn ", kw), ("ships_on_time", fn), ("() {", plain)]),
        CodeLine(tokens: [("    assert!(", fn), ("focus", fn), ("(&", plain), ("mut ", kw), ("demo", fn), ("()).", plain), ("is_ok", fn), ("());", plain)]),
        CodeLine(tokens: [("}", plain)]),
    ]

    static let terminal: [CodeLine] = [
        CodeLine(tokens: [("$ ", ok), ("cargo test", plain)]),
        CodeLine(tokens: [("   Compiling ", ok), ("cadence v1.8.0", plain)], instant: true),
        CodeLine(tokens: [("    Finished ", ok), ("test in 2.41s", plain)], instant: true),
        CodeLine(tokens: [("running 42 tests", plain)], instant: true),
        CodeLine(tokens: [("test focus ... ", plain), ("ok", ok)], instant: true),
        CodeLine(tokens: [("test ships_on_time ... ", plain), ("ok", ok)], instant: true),
        CodeLine(tokens: [("result: ", plain), ("ok", ok), (". 42 passed", plain)], instant: true),
        CodeLine(tokens: [("$ ", ok), ("git push", plain)]),
        CodeLine(tokens: [("   main -> main", dim)], instant: true),
        CodeLine(tokens: [("$ ", ok)]),
    ]
}

/// The active theme, published through the environment so views with no other inputs
/// (which SwiftUI would otherwise never re-render) redraw when `Theme.mode` changes.
private struct ThemeModeKey: EnvironmentKey {
    static let defaultValue: AppThemeMode = .dynamic
}

extension EnvironmentValues {
    var themeMode: AppThemeMode {
        get { self[ThemeModeKey.self] }
        set { self[ThemeModeKey.self] = newValue }
    }
}

struct CadenceMark: View {
    var size: CGFloat = 38
    // Read only to subscribe to theme changes; the colors come from `Theme`.
    @Environment(\.themeMode) private var themeMode

    /// A "C" drawn as the timer ring, with a rhythm pulse leaving through its opening.
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.29, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0x2A241E), Color(hex: 0x15120E)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            RoundedRectangle(cornerRadius: size * 0.29, style: .continuous)
                .fill(
                    RadialGradient(
                        colors: [Theme.accent.opacity(0.22), .clear],
                        center: UnitPoint(x: 0.75, y: 0.5),
                        startRadius: 0,
                        endRadius: size * 0.55
                    )
                )
            RoundedRectangle(cornerRadius: size * 0.29, style: .continuous)
                .strokeBorder(Color(hex: 0xF6EEE1).opacity(0.1), lineWidth: 1)

            Circle()
                .trim(from: 0.11, to: 0.89)
                .stroke(Color(hex: 0xF6EEE1), style: StrokeStyle(lineWidth: size * 0.085, lineCap: .round))
                .frame(width: size * 0.56, height: size * 0.56)

            MarkPulse()
                .stroke(Theme.accent, style: StrokeStyle(lineWidth: size * 0.065, lineCap: .round, lineJoin: .round))

            Circle()
                .fill(Theme.accentLight)
                .frame(width: size * 0.1, height: size * 0.1)
                .position(x: size * 0.84, y: size * 0.5)
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.35), radius: size * 0.2, x: 0, y: size * 0.14)
    }
}

/// The heartbeat line in `CadenceMark`, in unit coordinates of the mark.
private struct MarkPulse: Shape {
    func path(in rect: CGRect) -> Path {
        let points = [(0.30, 0.5), (0.44, 0.5), (0.50, 0.34), (0.57, 0.66), (0.63, 0.5), (0.84, 0.5)]
            .map { CGPoint(x: rect.minX + $0.0 * rect.width, y: rect.minY + $0.1 * rect.height) }
        var path = Path()
        path.addLines(points)
        return path
    }
}

struct PanelBackground: ViewModifier {
    var cornerRadius: CGFloat = 26
    var tint: Color = .white

    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                tint.opacity(0.055),
                                tint.opacity(0.018)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .background {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(Theme.surface.opacity(0.88))
                    }
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Theme.cream.opacity(0.11), Theme.cream.opacity(0.025)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .shadow(color: Theme.shadow, radius: 28, x: 0, y: 16)
    }
}

extension View {
    func panel(cornerRadius: CGFloat = 26, tint: Color = Theme.cream) -> some View {
        modifier(PanelBackground(cornerRadius: cornerRadius, tint: tint))
    }
}

struct PressableStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.96

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressedScale : 1)
            .brightness(configuration.isPressed ? -0.03 : 0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct CircleControlStyle: ButtonStyle {
    var size: CGFloat
    var accent: Color = Theme.cream
    var filled: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.font(size * 0.34, .semibold))
            .foregroundStyle(filled ? Theme.onAccent : accent.opacity(0.9))
            .frame(width: size, height: size)
            .background {
                Circle()
                    .fill(filled ? accent : Theme.strongFill)
            }
            .overlay {
                Circle()
                    .strokeBorder(
                        filled ? accent.opacity(0.5) : Theme.controlStroke,
                        lineWidth: 1
                    )
            }
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .brightness(configuration.isPressed ? -0.04 : 0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct UtilityIconButton: View {
    let icon: String
    var help: String = ""
    var tint: Color = Theme.cream
    var action: () -> Void

    @State private var hovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(Theme.font(13, .semibold))
                .foregroundStyle(tint.opacity(hovered ? 1 : 0.68))
                .frame(width: 34, height: 34)
                .background {
                    Circle().fill(hovered ? Theme.controlFillHover : Theme.controlFill)
                }
                .overlay {
                    Circle().strokeBorder(hovered ? Theme.cream.opacity(0.14) : Theme.controlStroke, lineWidth: 1)
                }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .help(help)
    }
}

struct AccentButton: View {
    let title: String
    var icon: String? = nil
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.s(6)) {
                if let icon {
                    Image(systemName: icon)
                        .font(Theme.font(10, .semibold))
                }
                Text(title)
                    .font(Theme.font(11, .semibold))
            }
            .foregroundStyle(Theme.onAccent)
            .padding(.horizontal, Theme.s(14))
            .frame(height: 34)
            .background { Capsule().fill(Theme.accent) }
            .shadow(color: Theme.accent.opacity(0.22), radius: 11, x: 0, y: 5)
            .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle())
    }
}

struct QuietButton: View {
    let title: String
    var icon: String? = nil
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.s(6)) {
                if let icon {
                    Image(systemName: icon)
                        .font(Theme.font(10, .medium))
                }
                Text(title)
                    .font(Theme.font(11, .medium))
            }
            .foregroundStyle(Theme.cream.opacity(0.72))
            .padding(.horizontal, Theme.s(13))
            .frame(height: 34)
            .background { Capsule().fill(Theme.controlFill) }
            .overlay { Capsule().strokeBorder(Theme.controlStroke, lineWidth: 1) }
            .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle())
    }
}

struct SectionLabel: View {
    let text: String
    var tint: Color = Theme.mutedDim

    var body: some View {
        Text(text.uppercased())
            .font(Theme.font(10, .semibold, design: .default))
            .tracking(1.5)
            .foregroundStyle(tint)
    }
}

struct StatusPill: View {
    let text: String
    var color: Color = Theme.mint
    var pulsing: Bool = false

    var body: some View {
        HStack(spacing: Theme.s(6)) {
            ZStack {
                if pulsing {
                    // Capped frame rate: `repeatForever` would redraw at the display's full rate.
                    AmbientTimeline(fps: 15) { time in
                        let progress = time.truncatingRemainder(dividingBy: 1.6) / 1.6
                        let eased = 1 - (1 - progress) * (1 - progress)
                        Circle().fill(color.opacity(0.25))
                            .frame(width: 14, height: 14)
                            .scaleEffect(0.8 + 0.7 * eased)
                            .opacity(0.8 * (1 - eased))
                    }
                }
                Circle()
                    .fill(color)
                    .frame(width: 5.5, height: 5.5)
                    .shadow(color: color.opacity(0.8), radius: 4)
            }
            .frame(width: 8, height: 8)

            Text(text)
                .font(Theme.font(11, .medium))
                .foregroundStyle(Theme.cream.opacity(0.72))
        }
        .padding(.horizontal, Theme.s(10))
        .padding(.vertical, Theme.s(7))
        .background {
            Capsule().fill(Theme.controlFill)
        }
        .overlay {
            Capsule().strokeBorder(Theme.controlStroke, lineWidth: 1)
        }
    }
}

struct ToastView: View {
    let toast: ToastMessage

    var body: some View {
        HStack(spacing: Theme.s(12)) {
            ZStack {
                Circle().fill(toast.tint.opacity(0.14)).frame(width: 36, height: 36)
                Image(systemName: toast.icon)
                    .font(Theme.font(14, .semibold))
                    .foregroundStyle(toast.tint)
            }

            VStack(alignment: .leading, spacing: Theme.s(2)) {
                Text(toast.title)
                    .font(Theme.font(13, .semibold))
                    .foregroundStyle(Theme.cream)
                Text(toast.message)
                    .font(Theme.font(11.5))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(2)
            }

            Spacer(minLength: 4)
        }
        .padding(.horizontal, Theme.s(14))
        .padding(.vertical, Theme.s(11))
        .frame(width: 380, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: Theme.radius(16), style: .continuous)
                .fill(Theme.surfaceHigh.opacity(0.97))
        }
        .overlay {
            RoundedRectangle(cornerRadius: Theme.radius(16), style: .continuous)
                .strokeBorder(toast.tint.opacity(0.24), lineWidth: 1)
        }
        .shadow(color: Theme.shadow, radius: 24, x: 0, y: 12)
    }
}

struct VisualEffectView: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .sidebar
    var blendingMode: NSVisualEffectView.BlendingMode = .withinWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}

private final class WindowAttachmentView: NSView {
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard let window else { return }
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.styleMask.insert(.fullSizeContentView)
        window.titlebarSeparatorStyle = .none
        window.isMovableByWindowBackground = true
        window.tabbingMode = .disallowed
        window.backgroundColor = NSColor(
            calibratedRed: 0.07,
            green: 0.062,
            blue: 0.052,
            alpha: 1
        )
        window.minSize = NSSize(width: 940, height: 700)
    }
}

private struct AnimationsPausedKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// True while a view can't be seen (window hidden or covered, another tab showing).
    var animationsPaused: Bool {
        get { self[AnimationsPausedKey.self] }
        set { self[AnimationsPausedKey.self] = newValue }
    }
}

extension View {
    /// Stops ambient animation below this view while its window is hidden, minimized or fully covered.
    func pausesAnimationsWhenWindowHidden() -> some View {
        modifier(WindowVisibilityModifier())
    }
}

private struct WindowVisibilityModifier: ViewModifier {
    @State private var windowVisible = true

    func body(content: Content) -> some View {
        content
            .environment(\.animationsPaused, !windowVisible)
            .background(WindowVisibilityReader(visible: $windowVisible))
    }
}

private struct WindowVisibilityReader: NSViewRepresentable {
    @Binding var visible: Bool

    func makeNSView(context: Context) -> ReaderView {
        let view = ReaderView()
        view.onChange = { visible = $0 }
        return view
    }

    func updateNSView(_ nsView: ReaderView, context: Context) {}

    final class ReaderView: NSView {
        var onChange: ((Bool) -> Void)?

        override func viewWillMove(toWindow newWindow: NSWindow?) {
            super.viewWillMove(toWindow: newWindow)
            let center = NotificationCenter.default
            center.removeObserver(self)
            guard let newWindow else { return }
            center.addObserver(
                self,
                selector: #selector(occlusionChanged),
                name: NSWindow.didChangeOcclusionStateNotification,
                object: newWindow
            )
        }

        @objc private func occlusionChanged() {
            guard let window else { return }
            onChange?(window.occlusionState.contains(.visible))
        }
    }
}

struct WindowConfigurator: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        WindowAttachmentView()
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}

struct ShortcutHint: View {
    let text: String

    var body: some View {
        Text(text)
            .font(Theme.font(10, .medium, design: .monospaced))
            .foregroundStyle(Theme.muted)
            .padding(.horizontal, Theme.s(6))
            .padding(.vertical, Theme.s(3))
            .background {
                RoundedRectangle(cornerRadius: Theme.radius(5), style: .continuous)
                    .fill(Theme.controlFill)
            }
            .overlay {
                RoundedRectangle(cornerRadius: Theme.radius(5), style: .continuous)
                    .strokeBorder(Theme.controlStroke, lineWidth: 1)
            }
    }
}
