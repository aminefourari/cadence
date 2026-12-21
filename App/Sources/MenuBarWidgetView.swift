import AppKit
import SwiftUI

// MARK: - Menu bar item

/// What the menu bar item shows, published only when that changes. macOS redraws the item on
/// every SwiftUI update of it, even an identical one, so it must not observe `AppModel`.
@MainActor
final class MenuBarState: ObservableObject {
    struct Content: Equatable {
        var lit = 0
        var segments = 1
        var mark = MenuBarRing.Mark.ready
        /// Nil when nothing is in progress, so an idle Cadence takes little room.
        var time: String?
        var spoken = "Cadence"
    }

    @Published private(set) var content = Content()

    func update(timer: TimerState, showsSeconds: Bool) {
        let mark: MenuBarRing.Mark = timer.running ? .running : timer.isFreshInterval ? .ready : .paused
        let new = Content(
            lit: timer.litSegments,
            segments: timer.ringSegments,
            mark: mark,
            time: mark == .ready ? nil : timer.menuBarTime(showsSeconds: showsSeconds),
            spoken: "Cadence, \(timer.phase.title), \(timer.statusText)"
        )
        if new != content { content = new }
    }
}

/// A ring that drains with the interval, plus the time left.
struct MenuBarLabel: View {
    @ObservedObject var state: MenuBarState

    var body: some View {
        let content = state.content
        HStack(spacing: 4) {
            Image(nsImage: MenuBarRing.image(lit: content.lit, of: content.segments, mark: content.mark))
            if let time = content.time {
                Text(time).monospacedDigit()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(content.spoken)
    }
}

/// Template images for the menu bar, so macOS tints them for any wallpaper.
@MainActor
enum MenuBarRing {
    enum Mark { case ready, running, paused }

    static func image(lit: Int, of segments: Int, mark: Mark) -> NSImage {
        let image = NSImage(size: NSSize(width: 16, height: 16), flipped: false) { rect in
            let center = NSPoint(x: rect.midX, y: rect.midY)
            let track = NSBezierPath(ovalIn: rect.insetBy(dx: 2, dy: 2))
            track.lineWidth = 2.2
            NSColor.black.withAlphaComponent(0.3).setStroke()
            track.stroke()

            NSColor.black.set()
            if lit > 0 {
                let arc = NSBezierPath()
                let sweep = 360 * min(1, CGFloat(lit) / CGFloat(max(1, segments)))
                arc.appendArc(withCenter: center, radius: 6, startAngle: 90, endAngle: 90 - sweep, clockwise: true)
                arc.lineWidth = 2.2
                arc.stroke()
            }
            switch mark {
            case .running:
                break
            case .ready:
                NSBezierPath(ovalIn: NSRect(x: center.x - 1.5, y: center.y - 1.5, width: 3, height: 3)).fill()
            case .paused:
                NSRect(x: center.x - 2.4, y: center.y - 2.5, width: 1.6, height: 5).fill()
                NSRect(x: center.x + 0.8, y: center.y - 2.5, width: 1.6, height: 5).fill()
            }
            return true
        }
        image.isTemplate = true
        return image
    }
}

extension TimerState {
    private var segmentSeconds: Int { MinuteRing.minutesPerSegment(totalSeconds: totalMs / 1000) * 60 }
    var ringSegments: Int { max(1, Int((Double(totalMs) / 1000 / Double(segmentSeconds)).rounded(.up))) }
    var litSegments: Int { Int((Double(remainingSeconds) / Double(segmentSeconds)).rounded(.up)) }

    func menuBarTime(showsSeconds: Bool) -> String {
        if showsSeconds { return formattedRemaining }
        return remainingSeconds > 60 ? "\(Int((Double(remainingSeconds) / 60).rounded(.up)))m" : "\(remainingSeconds)s"
    }

    var statusText: String {
        if running, let endsAtMs {
            let end = Date(timeIntervalSince1970: Double(endsAtMs) / 1000)
            return "until \(end.formatted(date: .omitted, time: .shortened))"
        }
        return isFreshInterval ? "Ready" : "Paused"
    }
}

// MARK: - Popover

struct MenuBarWidgetView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var player: YouTubePlayerController
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismiss) private var dismiss

    private var timer: TimerState { model.timer }
    private var accent: Color { timer.phase.accent }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.s(14)) {
            HStack(spacing: Theme.s(16)) {
                dial
                VStack(alignment: .leading, spacing: Theme.s(4)) {
                    taskTitle
                    if let next {
                        Text("Next: \(next)")
                            .font(Theme.font(10.5, .medium))
                            .foregroundStyle(Theme.muted)
                            .lineLimit(1)
                    }
                    Spacer(minLength: Theme.s(8))
                    controls
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(height: 118)

            if player.hasVideo { musicRow }

            Rectangle()
                .fill(Theme.hairline)
                .frame(height: 1)

            footer
        }
        .padding(Theme.s(16))
        .frame(width: 336)
        .background {
            LinearGradient(colors: [Theme.ink, Theme.backgroundEnd], startPoint: .top, endPoint: .bottom)
        }
        .preferredColorScheme(model.colorScheme)
        .environment(\.themeMode, model.themeMode)
    }

    private var dial: some View {
        ZStack {
            MinuteRing(
                segments: timer.ringSegments, lit: timer.litSegments,
                color: accent, track: Theme.cream.opacity(0.13), lineWidth: 8
            )
            VStack(spacing: 1) {
                Text(timer.formattedRemaining)
                    .font(Theme.font(25, .semibold))
                    .monospacedDigit()
                    .foregroundStyle(Theme.cream)
                Text(timer.statusText)
                    .font(Theme.font(9.5, .medium))
                    .foregroundStyle(Theme.muted)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 14)
        }
        .frame(width: 118, height: 118)
        .accessibilityElement(children: .combine)
    }

    /// The first planned focus block that isn't the current task, as in the desktop widget.
    private var next: String? {
        model.plan.blocks.first { $0.kind.isFocus && $0.taskId != timer.activeTaskId }?.taskTitle
    }

    /// Switching tasks pauses a running timer, so it's offered only while stopped.
    @ViewBuilder private var taskTitle: some View {
        if timer.phase.isBreak {
            titleText(timer.phase.title)
        } else if timer.running || model.openTasks.isEmpty {
            titleText(model.activeTask?.title ?? "Focus")
        } else {
            Menu {
                ForEach(model.openTasks) { task in
                    Button(task.title) { model.assignTask(task) }
                }
                if model.activeTask != nil {
                    Divider()
                    Button("No task") { model.clearActiveTask() }
                }
            } label: {
                HStack(alignment: .firstTextBaseline, spacing: Theme.s(4)) {
                    titleText(model.activeTask?.title ?? "Choose a task")
                    Image(systemName: "chevron.down")
                        .font(Theme.font(8, .bold))
                        .foregroundStyle(Theme.muted)
                }
                .contentShape(Rectangle())
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .help("Choose what to focus on")
        }
    }

    private func titleText(_ text: String) -> some View {
        Text(text)
            .font(Theme.font(13.5, .semibold))
            .foregroundStyle(Theme.cream)
            .lineLimit(2)
            .multilineTextAlignment(.leading)
    }

    private var controls: some View {
        HStack(spacing: Theme.s(6)) {
            // Starts in place: opening the window to ask for an intention would defeat the menu bar.
            Button(action: model.toggleTimerQuietly) {
                Label(primaryTitle, systemImage: timer.running ? "pause.fill" : "play.fill")
                    .font(Theme.font(11, .semibold))
                    .lineLimit(1)
                    .fixedSize()
                    .foregroundStyle(Theme.onAccent)
                    .frame(maxWidth: .infinity)
                    .frame(height: 30)
                    .background { Capsule().fill(accent) }
                    .contentShape(Capsule())
            }
            .buttonStyle(PressableStyle())

            iconButton("goforward.5", help: "Add 5 minutes") { model.extendInterval(minutes: 5) }
            iconButton("forward.end.fill", help: "Skip to the next interval", action: model.skipTimer)
        }
    }

    private var primaryTitle: String {
        if timer.running { return "Pause" }
        return timer.isFreshInterval ? "Start" : "Resume"
    }

    private var musicRow: some View {
        HStack(spacing: Theme.s(8)) {
            Image(systemName: "music.note")
                .font(Theme.font(10, .semibold))
                .foregroundStyle(Theme.muted)
            Text(player.title)
                .font(Theme.font(10.5, .medium))
                .foregroundStyle(Theme.cream)
                .lineLimit(1)
            Spacer(minLength: Theme.s(4))
            iconButton(
                player.isPlaying ? "pause.fill" : "play.fill",
                help: player.isPlaying ? "Pause music" : "Play music",
                action: player.togglePlayback
            )
        }
    }

    private var footer: some View {
        HStack(spacing: Theme.s(6)) {
            Text("\(WeeklyReviewView.hours(timer.todayFocusMinutes)) of \(WeeklyReviewView.hours(model.dailyTargetMinutes)) today")
                .font(Theme.font(10.5, .medium))
                .foregroundStyle(Theme.muted)
                .lineLimit(1)
            Spacer(minLength: Theme.s(4))
            iconButton("plus", help: "Add a task") {
                dismiss()
                model.showQuickAdd()
            }
            iconButton("macwindow", help: "Open Cadence", action: openMain)
            moreMenu
        }
    }

    private var moreMenu: some View {
        Menu {
            Button("Restart Interval", action: model.resetTimer)
            Toggle("Mini Timer", isOn: $model.miniTimerVisible)
            Divider()
            ForEach(AppTab.allCases) { tab in
                Button("Open \(tab.title)") {
                    model.selectTab(tab)
                    openMain()
                }
            }
            Button("Preferences…") {
                model.openSettings()
                openMain()
            }
            Divider()
            Button("Quit Cadence") { NSApp.quitClosingSheets() }
        } label: {
            circleIcon("ellipsis")
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .help("More")
        .accessibilityLabel("More")
    }

    private func iconButton(_ icon: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { circleIcon(icon) }
            .buttonStyle(PressableStyle())
            .help(help)
            .accessibilityLabel(help)
    }

    private func circleIcon(_ icon: String) -> some View {
        Image(systemName: icon)
            .font(Theme.font(10.5, .semibold))
            .foregroundStyle(Theme.cream.opacity(0.8))
            .frame(width: 30, height: 30)
            .background { Circle().fill(Theme.strongFill) }
            .contentShape(Circle())
    }

    private func openMain() {
        openWindow(id: "main")
        NSApp.activate(ignoringOtherApps: true)
        dismiss()
    }
}
