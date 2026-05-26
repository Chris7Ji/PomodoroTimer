# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build & Run

```bash
swift build -c release --product PomodoroTimer         # compile
killall PomodoroTimer 2>/dev/null                       # stop running instance
cp .build/release/PomodoroTimer PomodoroTimer.app/Contents/MacOS/
codesign --force --sign - PomodoroTimer.app              # ad-hoc sign
open PomodoroTimer.app                                   # launch
```

or use the bundled script: `./build.sh`

## Architecture

A macOS menu-bar-only Pomodoro timer app (no dock icon, `LSUIElement=true`). Built with SwiftUI + AppKit, deploys to macOS 13+.

### Scene tree (PomodoroTimerApp.swift)

- `MenuBarExtra(.window)` — the main UI, a popover from the menu bar icon. Contains `ContentView`.
- `Window("设置", id: "settings")` — opened via `openWindow(id:)` on macOS 13 fallback for the gear button.
- `Settings { ... }` — system preferences window, opened via `SettingsLink` (macOS 14+) or `Cmd+,`.

All three scenes share a single `@StateObject TimerManager` instance injected via `.environmentObject()`.

### Data flow

`TimerManager` is the single source of truth, inheriting `NSObject` (for `UNUserNotificationCenterDelegate` conformance) and conforming to `ObservableObject`. All `@Published` properties are observed by SwiftUI views.

- **Timer**: `Timer.scheduledTimer` fires `tick()` once per second, decrementing `timeRemaining`. On completion, `handleCompletion()` increments `sessionsCompleted`, sends a notification, plays `NSSound.beep()`, and calls `switchMode()` which flips focus/break and optionally auto-starts.
- **Persistence**: Durations, auto-start toggles, sound setting, and session count are stored in `UserDefaults`. Serialization is manual in each `update*()` method (no `@AppStorage`). Session count is date-keyed — resets to 0 if the saved date is not today.
- **Foreground notifications**: The `UNUserNotificationCenterDelegate` extension returns `[.banner, .sound]` in `willPresent`, so notifications fire even when the popover is open.

### Key design decisions

- `PomodoroMode.break_` is named with underscore because `break` is a Swift keyword.
- `DateFormatter` for `completionEstimate` is cached as `private let estimateFormatter` to avoid per-tick allocation.
- The gear button uses `SettingsLink` on macOS 14+ and `openWindow(id:)` as a fallback on macOS 13, because `NSApp.sendAction(Selector("showSettingsWindow:"))` does not work inside `MenuBarExtra` app environments.
- The app is ad-hoc signed (`codesign --sign -`) for local use only. For distribution, replace with a Developer ID certificate.
