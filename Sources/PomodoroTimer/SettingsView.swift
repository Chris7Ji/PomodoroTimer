import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var tm: TimerManager

    var body: some View {
        TabView {
            timingsTab
                .tabItem { Label("时间", systemImage: "clock") }

            behaviorTab
                .tabItem { Label("行为", systemImage: "gearshape") }
        }
        .frame(width: 400, height: 280)
    }

    // MARK: - Timings

    private var timingsTab: some View {
        Form {
            Section {
                durationStepper(
                    label: "专注时长",
                    value: Binding(
                        get: { tm.focusDuration / 60 },
                        set: { tm.updateFocusDuration($0 * 60) }
                    ),
                    range: 1...120,
                    suffix: "分钟"
                )

                durationStepper(
                    label: "休息时长",
                    value: Binding(
                        get: { tm.breakDuration / 60 },
                        set: { tm.updateBreakDuration($0 * 60) }
                    ),
                    range: 1...30,
                    suffix: "分钟"
                )
            }

            Divider()

            Section {
                HStack {
                    Text("今日完成")
                    Spacer()
                    Text("\(tm.sessionsCompleted)")
                        .foregroundColor(.secondary)
                }

                Button("重置计数") {
                    tm.resetSessions()
                }
                .buttonStyle(.plain)
                .foregroundColor(.red)
            }
        }
        .padding()
    }

    // MARK: - Behavior

    private var behaviorTab: some View {
        Form {
            Toggle("自动开始休息", isOn: Binding(
                get: { tm.autoStartBreaks },
                set: { tm.updateAutoStartBreaks($0) }
            ))
            .toggleStyle(.switch)

            Toggle("自动开始专注", isOn: Binding(
                get: { tm.autoStartFocus },
                set: { tm.updateAutoStartFocus($0) }
            ))
            .toggleStyle(.switch)

            Toggle("完成时播放提示音", isOn: Binding(
                get: { tm.soundEnabled },
                set: { tm.updateSoundEnabled($0) }
            ))
            .toggleStyle(.switch)
        }
        .padding()
    }

    // MARK: - Helper

    private func durationStepper(
        label: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        suffix: String
    ) -> some View {
        HStack {
            Text(label)
            Spacer()
            HStack(spacing: 8) {
                Button(action: { value.wrappedValue = max(range.lowerBound, value.wrappedValue - 1) }) {
                    Image(systemName: "minus.circle")
                }
                .buttonStyle(.plain)
                .disabled(value.wrappedValue <= range.lowerBound)

                Text("\(Int(value.wrappedValue)) \(suffix)")
                    .font(.system(.body, design: .monospaced))
                    .frame(width: 60, alignment: .trailing)

                Button(action: { value.wrappedValue = min(range.upperBound, value.wrappedValue + 1) }) {
                    Image(systemName: "plus.circle")
                }
                .buttonStyle(.plain)
                .disabled(value.wrappedValue >= range.upperBound)
            }
        }
    }
}
