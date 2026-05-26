import SwiftUI

@main
struct PomodoroTimerApp: App {
    @StateObject private var tm = TimerManager()

    var body: some Scene {
        MenuBarExtra {
            ContentView()
                .environmentObject(tm)
        } label: {
            labelView
        }
        .menuBarExtraStyle(.window)

        Window("设置", id: "settings") {
            SettingsView()
                .environmentObject(tm)
        }
        .windowResizability(.contentSize)

        Settings {
            SettingsView()
                .environmentObject(tm)
        }
    }

    @ViewBuilder
    private var labelView: some View {
        if tm.state == .idle {
            Text("🍅")
        } else {
            Text(tm.formattedTime)
                .fontDesign(.monospaced)
                .foregroundStyle(
                    tm.mode == .focus
                        ? (tm.state == .paused ? Color.orange.opacity(0.5) : Color.orange)
                        : (tm.state == .paused ? Color.green.opacity(0.5) : Color.green)
                )
        }
    }
}
