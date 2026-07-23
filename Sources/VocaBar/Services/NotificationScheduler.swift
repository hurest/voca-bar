import Foundation
import UserNotifications

/// 단어가 자동 교체될 때 새 단어를 macOS 알림으로 발송한다.
/// 별도 타이머 없이 RotationController의 onAutoAdvance에 연동된다 (product-spec F4).
@MainActor
final class NotificationScheduler: ObservableObject {
    private let defaults = UserDefaults.standard
    private var started = false

    func start(rotation: RotationController) {
        guard !started else { return }
        started = true
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        rotation.onAutoAdvance = { [weak self] word in
            self?.deliver(word)
        }
    }

    private func deliver(_ word: Word) {
        guard defaults.object(forKey: SettingsKey.notificationsEnabled) as? Bool ?? true else { return }
        let content = UNMutableNotificationContent()
        content.title = word.term
        if let reading = word.reading, !reading.isEmpty {
            content.body = "\(reading) — \(word.meaning)"
        } else {
            content.body = word.meaning
        }

        // 누적: 매번 새 identifier → 알림 센터에 쌓임
        // 최신만: 이전 알림을 지우고 고정 identifier로 교체
        let center = UNUserNotificationCenter.current()
        let stack = defaults.object(forKey: SettingsKey.stackNotifications) as? Bool ?? true
        let identifier: String
        if stack {
            identifier = UUID().uuidString
        } else {
            center.removeAllDeliveredNotifications()
            identifier = "current-word"
        }
        center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: nil))
    }
}
