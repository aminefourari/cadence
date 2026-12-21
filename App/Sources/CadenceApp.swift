import AppKit
import Carbon
import SwiftUI

@main
struct CadenceApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    // Held, not observed: the model publishes every second, and re-running the scene body
    // would rebuild the menus and redraw the menu bar item each time.
    private let model: AppModel
    private let player: YouTubePlayerController

    init() {
        let player = YouTubePlayerController()
        // Built now, not lazily on first render: App Intents need AppModel.shared at launch.
        let model = AppModel(player: player)
        self.player = player
        self.model = model
    }

    var body: some Scene {
        Window("Cadence", id: "main") {
            RootView()
                .environmentObject(model)
                .environmentObject(player)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentMinSize)
        .defaultSize(width: 1080, height: 760)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Quick Add Task…") {
                    model.showQuickAdd()
                }
                .keyboardShortcut("n", modifiers: .command)
            }

            CommandGroup(after: .appInfo) {
                Button("Check for Updates…") {
                    model.openSettings(.updates)
                    Task { await Updater.shared.check() }
                }
            }

            CommandGroup(replacing: .appSettings) {
                Button("Preferences…") {
                    model.openSettings()
                }
                .keyboardShortcut(",", modifiers: .command)
            }

            CommandMenu("Timer") {
                TimerToggleCommand(state: model.menuBar, action: model.requestTimerToggle)

                Button("Reset Timer") {
                    model.resetTimer()
                }
                .keyboardShortcut("r", modifiers: .command)

                Button("Skip Interval") {
                    model.skipTimer()
                }
                .keyboardShortcut(.rightArrow, modifiers: .command)

                Button("Add 5 Minutes") {
                    model.extendInterval(minutes: 5)
                }
                .keyboardShortcut("=", modifiers: .command)

                Menu("Preset") {
                    ForEach(TimerPreset.all) { preset in
                        Button("\(preset.title) · \(preset.summary)") { model.applyPreset(preset) }
                    }
                }

                Divider()

                MiniTimerCommand(model: model)
            }

            CommandMenu("Navigate") {
                Button("Focus") {
                    model.selectTab(.focus)
                }
                .keyboardShortcut("1", modifiers: .command)

                Button("Tasks") {
                    model.selectTab(.tasks)
                }
                .keyboardShortcut("2", modifiers: .command)

                Button("Music") {
                    model.selectTab(.music)
                }
                .keyboardShortcut("3", modifiers: .command)

                Button("History") {
                    model.selectTab(.history)
                }
                .keyboardShortcut("4", modifiers: .command)

                Divider()

                Button("Week in Review") {
                    model.showWeeklyReview = true
                }
                .keyboardShortcut("r", modifiers: [.command, .shift])

                Button("End the Day…") {
                    model.openShutdown()
                }
                .keyboardShortcut("e", modifiers: [.command, .shift])

                Button("Toggle Theme") {
                    model.toggleTheme()
                }
                .keyboardShortcut("t", modifiers: [.command, .shift])
            }
        }

        MenuBarExtra {
            MenuBarWidgetView()
                .environmentObject(model)
                .environmentObject(player)
        } label: {
            MenuBarLabel(state: model.menuBar)
        }
        .menuBarExtraStyle(.window)
    }
}

private struct TimerToggleCommand: View {
    @ObservedObject var state: MenuBarState
    let action: () -> Void

    var body: some View {
        Button(state.content.mark == .running ? "Pause Timer" : "Start Timer", action: action)
            .keyboardShortcut(.return, modifiers: .command)
    }
}

private struct MiniTimerCommand: View {
    @ObservedObject var model: AppModel

    var body: some View {
        Toggle("Mini Timer", isOn: $model.miniTimerVisible)
            .keyboardShortcut("m", modifiers: [.command, .shift])
    }
}

extension NSApplication {
    /// AppKit refuses `terminate(_:)` while a sheet (Settings, task editor…) is attached,
    /// before even asking the delegate. That silently broke "Restart & install", which is
    /// clicked inside the Settings sheet. Dismiss sheets first, quit once they're gone.
    func quitClosingSheets(attempt: Int = 0) {
        let sheets = windows.compactMap(\.attachedSheet)
        // A sheet detaches when its close animation ends; stop waiting after ~2 s.
        guard !sheets.isEmpty, attempt < 40 else {
            terminate(nil)
            return
        }
        if attempt == 0 {
            // SwiftUI owns its sheets: endSheet(_:) is ignored, but they dismiss on cancel (Esc).
            sheets.forEach { $0.cancelOperation(nil) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            self.quitClosingSheets(attempt: attempt + 1)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    /// Before launch finishes, so a `cadence://` link that launched the app is not missed.
    func applicationWillFinishLaunching(_ notification: Notification) {
        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(handleGetURL(_:withReplyEvent:)),
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL)
        )
    }

    @objc private func handleGetURL(_ event: NSAppleEventDescriptor, withReplyEvent reply: NSAppleEventDescriptor) {
        guard let text = event.paramDescriptor(forKeyword: keyDirectObject)?.stringValue,
              let url = URL(string: text) else { return }
        MainActor.assumeIsolated {
            AppModel.shared?.handle(url: url)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationWillTerminate(_ notification: Notification) {
        MainActor.assumeIsolated {
            Updater.shared.installOnQuit()
        }
    }
}
