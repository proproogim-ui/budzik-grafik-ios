import ActivityKit
import AlarmKit
import SwiftUI
import WidgetKit

/// Live Activity wymagana przez AlarmKit do pokazywania odliczania drzemki
/// na ekranie blokady i w Dynamic Island.
struct BudzikLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: AlarmAttributes<BudzikMetadata>.self) { context in
            lockScreenView(context: context)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "alarm.fill")
                        .foregroundStyle(context.attributes.tintColor)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    countdownText(state: context.state)
                        .monospacedDigit()
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.attributes.metadata?.label ?? "Budzik")
                        .font(.headline)
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(statusText(state: context.state))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } compactLeading: {
                Image(systemName: "alarm.fill")
                    .foregroundStyle(context.attributes.tintColor)
            } compactTrailing: {
                countdownText(state: context.state)
                    .frame(width: 48)
                    .monospacedDigit()
            } minimal: {
                Image(systemName: "alarm.fill")
                    .foregroundStyle(context.attributes.tintColor)
            }
            .keylineTint(context.attributes.tintColor)
        }
    }

    private func lockScreenView(
        context: ActivityViewContext<AlarmAttributes<BudzikMetadata>>
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "alarm.fill")
                .font(.title2)
                .foregroundStyle(context.attributes.tintColor)
            VStack(alignment: .leading, spacing: 2) {
                Text(context.attributes.metadata?.label ?? "Budzik")
                    .font(.headline)
                Text(statusText(state: context.state))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            countdownText(state: context.state)
                .font(.title3.bold())
                .monospacedDigit()
        }
        .padding()
    }

    @ViewBuilder
    private func countdownText(state: AlarmPresentationState) -> some View {
        switch state.mode {
        case .countdown(let info):
            Text(info.fireDate, style: .timer)
        case .paused(let info):
            let remaining = max(
                0, info.totalCountdownDuration - info.previouslyElapsedDuration
            )
            Text(Duration.seconds(remaining), format: .time(pattern: .minuteSecond))
        case .alert:
            Text("Dzwoni")
        @unknown default:
            Text("--:--")
        }
    }

    private func statusText(state: AlarmPresentationState) -> String {
        switch state.mode {
        case .countdown:
            return "Drzemka — budzik zadzwoni ponownie"
        case .paused:
            return "Drzemka wstrzymana"
        case .alert:
            return "Budzik dzwoni"
        @unknown default:
            return "Budzik"
        }
    }
}
