import Foundation
import AppKit
import UserNotifications

enum PomodoroMode: String, CaseIterable {
    case focus = "专注"
    case break_ = "休息"

    var emoji: String {
        switch self {
        case .focus: return "🎯"
        case .break_: return "☕️"
        }
    }

}

enum TimerState: Equatable {
    case idle
    case running
    case paused
}

class TimerManager: NSObject, ObservableObject {
    @Published var mode: PomodoroMode = .focus
    @Published var state: TimerState = .idle
    @Published var timeRemaining: TimeInterval
    @Published var sessionsCompleted: Int = 0

    @Published var focusDuration: TimeInterval
    @Published var breakDuration: TimeInterval
    @Published var autoStartBreaks: Bool = false
    @Published var autoStartFocus: Bool = false
    @Published var soundEnabled: Bool = true

    private var timer: Timer?
    private let estimateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    var progress: Double {
        let total = mode == .focus ? focusDuration : breakDuration
        guard total > 0 else { return 0 }
        return min(max(1.0 - (timeRemaining / total), 0), 1)
    }

    var formattedTime: String {
        let totalSeconds = Int(max(timeRemaining, 0))
        return String(format: "%02d:%02d", totalSeconds / 60, totalSeconds % 60)
    }

    var completionEstimate: String {
        guard state == .running else { return "--:--" }
        return estimateFormatter.string(from: Date().addingTimeInterval(timeRemaining))
    }

    override init() {
        let ud = UserDefaults.standard
        let fd = ud.object(forKey: "focusDuration") != nil
            ? ud.double(forKey: "focusDuration") : 25 * 60
        let bd = ud.object(forKey: "breakDuration") != nil
            ? ud.double(forKey: "breakDuration") : 5 * 60
        focusDuration = fd
        breakDuration = bd
        autoStartBreaks = ud.bool(forKey: "autoStartBreaks")
        autoStartFocus = ud.bool(forKey: "autoStartFocus")
        soundEnabled = ud.object(forKey: "soundEnabled") != nil
            ? ud.bool(forKey: "soundEnabled") : true
        timeRemaining = fd

        // Load persisted session count, reset if not today
        if let savedDate = ud.object(forKey: "sessionsDate") as? Date,
           Calendar.current.isDateInToday(savedDate) {
            sessionsCompleted = ud.integer(forKey: "sessionsCompleted")
        } else {
            sessionsCompleted = 0
            ud.set(0, forKey: "sessionsCompleted")
            ud.set(Date(), forKey: "sessionsDate")
        }

        super.init()
        UNUserNotificationCenter.current().delegate = self
        requestNotificationPermission()
    }

    func toggle() {
        switch state {
        case .idle, .paused: start()
        case .running: pause()
        }
    }

    func start() {
        state = .running
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    func pause() {
        state = .paused
        timer?.invalidate()
        timer = nil
    }

    func reset() {
        state = .idle
        timer?.invalidate()
        timer = nil
        timeRemaining = mode == .focus ? focusDuration : breakDuration
    }

    func skip() {
        timer?.invalidate()
        timer = nil
        if mode == .focus { sessionsCompleted += 1 }
        switchMode()
    }

    func updateFocusDuration(_ d: TimeInterval) {
        focusDuration = max(60, d)
        UserDefaults.standard.set(focusDuration, forKey: "focusDuration")
        if state == .idle && mode == .focus { timeRemaining = focusDuration }
    }

    func updateBreakDuration(_ d: TimeInterval) {
        breakDuration = max(60, d)
        UserDefaults.standard.set(breakDuration, forKey: "breakDuration")
        if state == .idle && mode == .break_ { timeRemaining = breakDuration }
    }

    func updateAutoStartBreaks(_ v: Bool) {
        autoStartBreaks = v
        UserDefaults.standard.set(v, forKey: "autoStartBreaks")
    }

    func updateAutoStartFocus(_ v: Bool) {
        autoStartFocus = v
        UserDefaults.standard.set(v, forKey: "autoStartFocus")
    }

    func updateSoundEnabled(_ v: Bool) {
        soundEnabled = v
        UserDefaults.standard.set(v, forKey: "soundEnabled")
    }

    // MARK: - Private

    private func tick() {
        if timeRemaining > 0 {
            timeRemaining -= 1
        }
        if timeRemaining <= 0 {
            timer?.invalidate()
            timer = nil
            handleCompletion()
        }
    }

    private func handleCompletion() {
        if mode == .focus {
            sessionsCompleted += 1
            persistSessions()
        }
        sendNotification()
        playSound()
        switchMode()
    }

    private func persistSessions() {
        let ud = UserDefaults.standard
        ud.set(sessionsCompleted, forKey: "sessionsCompleted")
        ud.set(Date(), forKey: "sessionsDate")
    }

    private func switchMode() {
        if mode == .focus {
            mode = .break_
            timeRemaining = breakDuration
            if autoStartBreaks { start() } else { state = .idle }
        } else {
            mode = .focus
            timeRemaining = focusDuration
            if autoStartFocus { start() } else { state = .idle }
        }
    }

    private func sendNotification() {
        let c = UNMutableNotificationContent()
        if mode == .focus {
            c.title = "专注完成！🎉"
            c.body = "做得很好！该休息一下了。"
        } else {
            c.title = "休息结束！⏰"
            c.body = "准备好再次专注了吗？"
        }
        c.sound = .default
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: UUID().uuidString, content: c, trigger: nil)
        )
    }

    private func playSound() {
        guard soundEnabled else { return }
        NSSound.beep()
    }

    func resetSessions() {
        sessionsCompleted = 0
        let ud = UserDefaults.standard
        ud.set(0, forKey: "sessionsCompleted")
        ud.set(Date(), forKey: "sessionsDate")
    }

    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }
}

extension TimerManager: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}
