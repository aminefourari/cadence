import SwiftUI
import WidgetKit

/// Everything the layouts draw, worked out from one snapshot at one moment.
struct WidgetFace {
    let snapshot: WidgetSnapshot
    let date: Date
    let palette: ThemePalette
    let design: Font.Design

    init(snapshot: WidgetSnapshot, date: Date, systemIsLight: Bool) {
        self.snapshot = snapshot
        self.date = date
        let mode = snapshot.theme.flatMap(AppThemeMode.init(rawValue:)) ?? .dynamic
        let light = snapshot.appearance.map { $0 == "light" } ?? systemIsLight
        palette = .resolve(mode, light: light)
        design = ThemeStyle.resolve(mode).fontDesign
    }

    /// The end of a countdown still in progress.
    var countdownEnd: Date? {
        guard snapshot.running, let end = snapshot.endsAt, end > date else { return nil }
        return end
    }

    var isOver: Bool { snapshot.running && countdownEnd == nil }

    var remainingSeconds: Int {
        if let countdownEnd { return Int(countdownEnd.timeIntervalSince(date).rounded(.up)) }
        return isOver ? 0 : snapshot.remainingSeconds
    }

    var totalSeconds: Int { max(snapshot.totalSeconds ?? 0, remainingSeconds, 60) }

    var accent: Color {
        switch snapshot.phase {
        case "short_break": return palette.mint
        case "long_break": return palette.sky
        default: return palette.accent
        }
    }

    var segmentSeconds: Int { MinuteRing.minutesPerSegment(totalSeconds: totalSeconds) * 60 }
    var segments: Int { Int((Double(totalSeconds) / Double(segmentSeconds)).rounded(.up)) }
    var lit: Int { Int((Double(remainingSeconds) / Double(segmentSeconds)).rounded(.up)) }

    /// What the interval is for: the task while focusing, otherwise the phase.
    var title: String {
        snapshot.isFocus ? snapshot.taskTitle ?? snapshot.phaseTitle : snapshot.phaseTitle
    }

    var status: String {
        if isOver { return "Time's up" }
        if let countdownEnd { return "until \(countdownEnd.formatted(date: .omitted, time: .shortened))" }
        return snapshot.remainingSeconds >= totalSeconds ? "Ready" : "Paused"
    }

    func font(_ size: CGFloat, _ weight: Font.Weight) -> Font {
        .system(size: size, weight: weight, design: design)
    }

    /// Moments the ring loses a segment, ending with the end of the interval.
    static func redraws(for snapshot: WidgetSnapshot, from now: Date) -> [Date] {
        let face = WidgetFace(snapshot: snapshot, date: now, systemIsLight: false)
        guard let end = face.countdownEnd else { return [] }
        return (0..<face.lit).reversed()
            .map { end.addingTimeInterval(-Double($0 * face.segmentSeconds)) }
            .filter { $0 > now }
    }
}

struct TimerDialView: View {
    let face: WidgetFace

    var body: some View {
        ZStack {
            MinuteRing(segments: face.segments, lit: face.lit, color: face.accent, track: face.palette.cream.opacity(0.13))
                .widgetAccentable()
            VStack(spacing: 1) {
                Group {
                    if let end = face.countdownEnd {
                        Text(timerInterval: face.date...end, countsDown: true, showsHours: false)
                    } else {
                        Text(String(format: "%d:%02d", face.remainingSeconds / 60, face.remainingSeconds % 60))
                    }
                }
                .font(face.font(27, .semibold))
                .monospacedDigit()
                .multilineTextAlignment(.center)
                .foregroundStyle(face.palette.cream)
                Text(face.status)
                    .font(face.font(10, .medium))
                    .foregroundStyle(face.palette.muted)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 15)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

struct SmallTimerLayout: View {
    let face: WidgetFace

    var body: some View {
        VStack(spacing: 7) {
            TimerDialView(face: face)
            Text(face.title)
                .font(face.font(11.5, .semibold))
                .foregroundStyle(face.palette.cream)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct MediumTimerLayout: View {
    let face: WidgetFace

    private var snapshot: WidgetSnapshot { face.snapshot }

    var body: some View {
        HStack(spacing: 18) {
            TimerDialView(face: face)
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(face.title)
                            .font(face.font(14, .semibold))
                            .foregroundStyle(face.palette.cream)
                            .lineLimit(2)
                        if let next = snapshot.nextBlockTitle {
                            Text("Next: \(next)")
                                .font(face.font(10.5, .medium))
                                .foregroundStyle(face.palette.muted)
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    toggle
                }
                Spacer(minLength: 6)
                WeekBars(face: face)
                Text("\(Self.hours(snapshot.todayMinutes)) of \(Self.hours(snapshot.dailyTargetMinutes)) today")
                    .font(face.font(10.5, .medium))
                    .foregroundStyle(face.palette.muted)
                    .lineLimit(1)
                    .padding(.top, 3)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var toggle: some View {
        let running = face.countdownEnd != nil
        return Link(destination: URL(string: "cadence://toggle")!) {
            Image(systemName: running ? "pause.fill" : "play.fill")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(face.palette.onAccent)
                .frame(width: 30, height: 30)
                .background(Circle().fill(face.accent))
        }
        .accessibilityLabel(running ? "Pause" : "Start")
    }

    private static func hours(_ minutes: Int) -> String {
        minutes < 60 ? "\(minutes)m" : (minutes % 60 == 0 ? "\(minutes / 60)h" : "\(minutes / 60)h \(minutes % 60)m")
    }
}

/// Monday to Sunday; a full bar is a day that reached the daily target.
struct WeekBars: View {
    let face: WidgetFace

    var body: some View {
        var calendar = Calendar.current
        calendar.firstWeekday = 2
        let today = (calendar.component(.weekday, from: face.date) + 5) % 7
        let letters = calendar.veryShortStandaloneWeekdaySymbols
        let minutes = face.snapshot.weekDayMinutes ?? []
        let target = Double(max(1, face.snapshot.dailyTargetMinutes))

        return HStack(spacing: 6) {
            ForEach(0..<7, id: \.self) { day in
                let done = min(1, Double(minutes.indices.contains(day) ? minutes[day] : 0) / target)
                VStack(spacing: 3) {
                    ZStack(alignment: .bottom) {
                        RoundedRectangle(cornerRadius: 3).fill(face.palette.cream.opacity(0.1))
                        if done > 0 {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(face.palette.accent.opacity(day == today ? 1 : 0.55))
                                .frame(height: max(4, 30 * done))
                        }
                    }
                    .frame(height: 30)
                    Text(letters[(day + 1) % 7])
                        .font(face.font(9, day == today ? .bold : .medium))
                        .foregroundStyle(day == today ? face.palette.cream : face.palette.muted)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("This week: \(face.snapshot.weekMinutes) of \(face.snapshot.weeklyTargetMinutes) minutes")
    }
}
