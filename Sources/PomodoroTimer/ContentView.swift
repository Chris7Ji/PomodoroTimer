import SwiftUI
import AppKit

struct ContentView: View {
    @EnvironmentObject var tm: TimerManager
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(spacing: 0) {
            header

            Spacer(minLength: 12)

            timerSection

            Spacer(minLength: 12)

            controlButtons

            modePicker

            Divider().padding(.horizontal, 12)

            footer
        }
        .frame(width: 260)
        .fixedSize()
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Text("🍅 番茄钟")
                .font(.system(.headline, design: .rounded))
            Spacer()
            Text(tm.mode.rawValue.uppercased())
                .font(.caption.weight(.semibold))
                .foregroundStyle(modeColor)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(modeColor.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 4))
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
    }

    // MARK: - Timer

    private var timerSection: some View {
        ZStack {
            Circle()
                .stroke(modeColor.opacity(0.12), lineWidth: 5)
                .frame(width: 148, height: 148)

            Circle()
                .trim(from: 0, to: tm.progress)
                .stroke(modeColor, style: SwiftUI.StrokeStyle(lineWidth: 5, lineCap: .round))
                .frame(width: 148, height: 148)
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.2), value: tm.progress)

            VStack(spacing: 2) {
                Text(tm.formattedTime)
                    .font(.system(size: 40, weight: .bold, design: .monospaced))
                    .foregroundColor(.primary)
                    .contentTransition(.numericText())
                    .animation(.linear(duration: 0.2), value: tm.formattedTime)

                Text(subtitle)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private var subtitle: String {
        switch tm.state {
        case .running:  return "结束于 \(tm.completionEstimate)"
        case .paused:   return "已暂停"
        case .idle:     return "准备就绪"
        }
    }

    // MARK: - Controls

    private var controlButtons: some View {
        HStack(spacing: 24) {
            Button(action: { tm.toggle() }) {
                Image(systemName: tm.state == .running
                    ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(modeColor)
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.space, modifiers: [])

            Button(action: { tm.reset() }) {
                Image(systemName: "stop.circle")
                    .font(.system(size: 32))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .disabled(tm.state == .idle)
            .opacity(tm.state == .idle ? 0.3 : 1)

            Button(action: { tm.skip() }) {
                Image(systemName: "forward.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .disabled(tm.state == .idle)
            .opacity(tm.state == .idle ? 0.3 : 1)
            .help("跳到下一阶段")
        }
        .padding(.vertical, 6)
    }

    // MARK: - Mode Picker

    private var modePicker: some View {
        HStack(spacing: 0) {
            ForEach(PomodoroMode.allCases, id: \.self) { m in
                Button {
                    guard tm.mode != m else { return }
                    tm.reset()
                    tm.mode = m
                    tm.timeRemaining = m == .focus ? tm.focusDuration : tm.breakDuration
                } label: {
                    Text("\(m.emoji) \(m.rawValue)")
                        .font(.subheadline)
                        .fontWeight(tm.mode == m ? .semibold : .regular)
                        .foregroundStyle(tm.mode == m ? .primary : .secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(tm.mode == m
                                    ? Color(nsColor: .controlBackgroundColor)
                                    : .clear)
                                .padding(2)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .background(Color(nsColor: .separatorColor).opacity(0.15))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    // MARK: - Footer

    private var footer: some View {
        HStack {
            Image(systemName: "checkmark.circle")
                .font(.caption)
            Text("今日 \(tm.sessionsCompleted) 个")
                .font(.caption)
            Spacer()
            if #available(macOS 14, *) {
                SettingsLink {
                    Image(systemName: "gearshape")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("设置")
            } else {
                Button(action: {
                    openWindow(id: "settings")
                }) {
                    Image(systemName: "gearshape")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("设置")
            }

            Button(action: { NSApplication.shared.terminate(nil) }) {
                Image(systemName: "power")
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("退出")
        }
        .foregroundColor(.secondary)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    // MARK: - Helpers

    private var modeColor: Color {
        tm.mode == .focus ? .orange : .green
    }
}
