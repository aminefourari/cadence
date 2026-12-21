# Cadence

Native macOS focus app: SwiftUI UI + Rust core over a JSON-over-C ABI.

## Commands

- `make run` — build Debug (Xcode pre-build compiles the Rust core) and open the app
- `make release` — Release build into `dist/Cadence.app`; `make zip` packages it
- `make mcp` — build `core/target/release/cadence-mcp`, the stdio MCP server for AI agents (`core/src/bin/cadence-mcp.rs`; tools call `cadence_core::process_request`). The "Embed cadence-mcp" post-build phase in `project.yml` copies and signs it into `Cadence.app/Contents/MacOS/`; the Settings → AI Agents pane documents setup
- `make test` — Rust unit tests (`core/`, uses `.cargo-home`)
- `cd core && CARGO_HOME=../.cargo-home cargo test --offline` — same, without make
- `scripts/release.sh <version>` — bump version, test, commit, tag, push; `.github/workflows/release.yml` builds on macOS and publishes the GitHub release (the in-app updater in `Updater.swift` reads releases from `CadenceUpdateRepository` in `App/Info.plist`)
- Releases are Developer ID signed (team `T7A3N2UXYN`) and notarized in `release.yml` from repo secrets `MACOS_CERTIFICATE_P12`/`_PASSWORD`, `NOTARY_API_KEY_P8`/`_ID`, `NOTARY_API_ISSUER_ID`; local `make` builds stay ad-hoc. `Updater.swift` only installs bundles signed by that team. Key material lives in `~/.cadence-signing/`.
- CI: `.github/workflows/ci.yml` (Rust tests on Linux, Release build on macOS, artifact upload)
- `make project` — regenerate `Cadence.xcodeproj` from `project.yml` (needs xcodegen; checked-in project is used otherwise)
- No Swift tests, no linter. `json_contract_matches_swift_models` (lib.rs) guards the JSON shape Swift decodes.
- After adding/removing Swift files run `make project` (xcodegen) so the Xcode project picks them up.
- `MARKETING_VERSION`/`CURRENT_PROJECT_VERSION` are set once at project level in `project.yml` (shared by app and widget); `scripts/release.sh` expects exactly one of each.

## Layout

- `core/src/lib.rs` — C ABI (`cadence_core_invoke/free/abi_version`) + command router (`timer.*`, `tasks.*`, `sessions.list`, `plan.build`/`plan.setTarget`/`plan.ics`)
- `core/src/timer.rs` — Pomodoro state machine; `tasks.rs` — tasks (priority, in-progress, archived, position for the Kanban board), day planner; `storage.rs` — JSON persistence (`~/Library/Application Support/Cadence/core-state.json`)
- `App/Sources/CoreClient.swift` — Swift wrapper for the ABI; `AppModel.swift` — main `ObservableObject`, 4 Hz heartbeat ticks the core
- `App/Sources/CadenceIntents.swift` — App Intents (Shortcuts/Siri) and the macOS Focus filter (`CadenceFocusFilter`); they call `AppModel.shared`
- `AppModel.handle(url:)` — `cadence://` links (scheme in `App/Info.plist`, Apple Event handler in `AppDelegate`)
- `App/Sources/GlobalHotKeys.swift` — ⌃⌥ system-wide shortcuts via Carbon `RegisterEventHotKey` (no Accessibility permission); bindings live in `AppModel.configureHotKeys`
- `App/Sources/FloatingPanels.swift` — always-on-top mini timer and quick-add field (`NSPanel`s hosting SwiftUI)
- Away detection: `AppModel.checkAway` (idle via `CGEventSource`) and the sleep observer pause focus back-dated to when the user left; `resumeAfterAway(counting:)` resumes back-dated to count it
- Weekly goal: core `week.summary`/`goals.setWeekly` (Swift passes the ISO week's day strings); `WeeklyReviewView.swift`
- `App/Shared/ThemePalette.swift` — theme colors and type, compiled into both the app and the widget
- Widget: `Widget/` is the `CadenceWidget` app-extension target (sandboxed). The app writes `App/Shared/WidgetSnapshot.swift` into App Group `T7A3N2UXYN.com.amine.cadence`, only when Developer ID signed (ad-hoc builds would trigger a macOS permission prompt; `--share-widget` forces it)
- `App/Sources/YouTubePlayer.swift` — embedded WKWebView YouTube player; `BraveImporter.swift` — pulls the current video from Brave via osascript
- `AppModel.focusActivityChanged` — single hook for focus start/stop side effects (music follows timer, `FocusGuard.swift`, Shortcuts)
- Views: `FocusView`, `TasksView`, `MusicView`, `HistoryView`, `SettingsView`, `ShutdownRitualView`, `IntentionCheckInView`, `MenuBarWidgetView`, `SidebarView`; shared styling in `DesignSystem.swift`

## Conventions

- Business logic lives in Rust; Swift renders state and sends intents. New commands: add to `AppCore::handle` + a `CoreClient` method.
- JSON is camelCase (`#[serde(rename_all = "camelCase", default)]`); enums are snake_case.
- Persisted structs carry `#[serde(flatten)] extra: Map<String, Value>` so fields from a newer version survive an older process's save. New persisted structs need it too.
- Every core mutation calls `self.save()`. The state file is shared with `cadence-mcp`: `AppCore::handle` takes a file lock, reloads if the file's mtime changed, and bumps `externalRevision` so the app reloads tasks.
- Ambient animation goes through `AmbientTimeline` (`DesignSystem.swift`), never `TimelineView(.animation)` or `repeatForever`: those update the window at the display's full rate whatever fps is asked for. It stops when the window is hidden or its tab isn't showing (`\.animationsPaused`).
- Errors surface in the UI via `AppModel.showToast(..., tint: Theme.amber)`.
- Debug launch args: `--demo-data`, `--tab=`, `--theme=`, `--show-settings`, `--video=` etc. (see `AppModel.init`).
