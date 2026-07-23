import SwiftUI

struct SettingsView: View {
    let onBack: () -> Void

    @EnvironmentObject private var rotation: RotationController
    @EnvironmentObject private var notifications: NotificationScheduler

    @AppStorage(SettingsKey.rotationMinutes) private var rotationMinutes = SettingsKey.defaultRotationMinutes
    @AppStorage(SettingsKey.notificationsEnabled) private var notificationsEnabled = true
    @AppStorage(SettingsKey.notificationMinutes) private var notificationMinutes = SettingsKey.defaultNotificationMinutes

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                }
                .buttonStyle(.borderless)
                Text("설정")
                    .font(.headline)
            }

            Divider()

            Stepper(value: $rotationMinutes, in: 1...120, step: 1) {
                Text("단어 전환: \(rotationMinutes)분마다")
            }
            .onChange(of: rotationMinutes) { rotation.restartTimer() }

            Toggle("알림 사용", isOn: $notificationsEnabled)
                .onChange(of: notificationsEnabled) { notifications.restartTimer() }

            Stepper(value: $notificationMinutes, in: 15...240, step: 15) {
                Text("알림: \(notificationMinutes)분마다")
            }
            .disabled(!notificationsEnabled)
            .onChange(of: notificationMinutes) { notifications.restartTimer() }
        }
    }
}
