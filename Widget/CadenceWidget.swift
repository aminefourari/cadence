import SwiftUI
import WidgetKit

struct CadenceEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
}

struct CadenceProvider: TimelineProvider {
    func placeholder(in context: Context) -> CadenceEntry {
        CadenceEntry(date: .now, snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (CadenceEntry) -> Void) {
        completion(CadenceEntry(date: .now, snapshot: context.isPreview ? .placeholder : WidgetSnapshot.load() ?? .placeholder))
    }

    /// The app reloads timelines whenever what the widget shows changes. A running interval
    /// gets an entry per ring segment; the 30-minute refresh catches the new day.
    func getTimeline(in context: Context, completion: @escaping (Timeline<CadenceEntry>) -> Void) {
        let snapshot = WidgetSnapshot.load()
        let now = Date.now
        let dates = [now] + (snapshot.map { WidgetFace.redraws(for: $0, from: now) } ?? [])
        completion(Timeline(
            entries: dates.map { CadenceEntry(date: $0, snapshot: snapshot) },
            policy: .after(now.addingTimeInterval(30 * 60))
        ))
    }
}

struct CadenceWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: CadenceEntry

    var body: some View {
        // The desktop's faded mode drops the background and keeps only brightness, so it
        // needs the dark palettes' light text.
        let faded = renderingMode != .fullColor
        var snapshot = entry.snapshot ?? .placeholder
        if faded { snapshot.appearance = "dark" }
        let face = WidgetFace(snapshot: snapshot, date: entry.date, systemIsLight: colorScheme == .light)

        return Group {
            if entry.snapshot == nil {
                Text("Open Cadence to set up your timer.")
                    .font(face.font(13, .medium))
                    .foregroundStyle(face.palette.cream)
                    .multilineTextAlignment(.center)
            } else if family == .systemSmall {
                SmallTimerLayout(face: face)
            } else {
                MediumTimerLayout(face: face)
            }
        }
        .containerBackground(for: .widget) {
            LinearGradient(colors: [face.palette.ink, face.palette.backgroundEnd], startPoint: .top, endPoint: .bottom)
        }
        .widgetURL(URL(string: "cadence://open"))
    }
}

@main
struct CadenceWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "CadenceTimer", provider: CadenceProvider()) { entry in
            CadenceWidgetView(entry: entry)
        }
        .configurationDisplayName("Cadence")
        .description("The focus timer, today's progress and this week's goal.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
