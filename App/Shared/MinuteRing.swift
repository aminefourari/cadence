import SwiftUI

/// The interval as a ring of minutes: one segment per minute, going out as time passes.
/// Drawn by the widget (whose timeline redraws it as each segment ends) and the menu bar.
struct MinuteRing: View {
    let segments: Int
    let lit: Int
    let color: Color
    let track: Color
    var lineWidth: CGFloat = 9

    /// Minutes per segment: 1 up to an hour, then more so segments stay readable.
    static func minutesPerSegment(totalSeconds: Int) -> Int {
        max(1, Int((Double(totalSeconds) / 3600).rounded(.up)))
    }

    var body: some View {
        Canvas { context, size in
            let radius = (min(size.width, size.height) - lineWidth) / 2
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let step = 2 * Double.pi / Double(segments)
            // A constant gap in points, but never more than a third of a short segment.
            let gap = segments == 1 ? 0 : min(2.5 / radius, step * 0.34)
            for index in 0..<segments {
                let start = Double(index) * step - .pi / 2 + gap / 2
                var path = Path()
                path.addArc(
                    center: center, radius: radius,
                    startAngle: .radians(start), endAngle: .radians(start + step - gap), clockwise: false
                )
                context.stroke(path, with: .color(index < lit ? color : track), lineWidth: lineWidth)
            }
        }
        .accessibilityHidden(true)
    }
}
