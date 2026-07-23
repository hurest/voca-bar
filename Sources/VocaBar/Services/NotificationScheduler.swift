import Foundation
import UserNotifications

/// 설정된 간격으로 현재 단어를 macOS 알림으로 발송한다.
/// in-process 타이머 방식(v1) — 앱이 떠 있는 동안만 동작한다 (architecture.md 참고).
@MainActor
final class NotificationScheduler: ObservableObject {
    private var timer: Timer?
    private weak var rotation: RotationController?
    private let defaults = UserDefaults.standard

    func start(rotation: RotationController) {
        guard self.rotation == nil else { return }
        self.rotation = rotation
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        restartTimer()
    }

    func restartTimer() {
        timer?.invalidate()
        timer = nil
        guard defaults.object(forKey: SettingsKey.notificationsEnabled) as? Bool ?? true else { return }

        let stored = defaults.integer(forKey: SettingsKey.notificationMinutes)
        let minutes = stored > 0 ? stored : SettingsKey.defaultNotificationMinutes
        timer = Timer.scheduledTimer(withTimeInterval: TimeInterval(minutes * 60), repeats: true) { [weak self] _ in
            Task { @MainActor in self?.deliverCurrentWord() }
        }
    }

    private func deliverCurrentWord() {
        guard let word = rotation?.currentWord else { return }
        let content = UNMutableNotificationContent()
        content.title = word.term
        if let reading = word.reading, !reading.isEmpty {
            content.body = "\(reading) — \(word.meaning)"
        } else {
            content.body = word.meaning
        }
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}
