import AppKit
import Combine
import Foundation
import WidgetKit

enum SettingsKey {
    static let rotationMinutes = "rotationMinutes"
    static let notificationsEnabled = "notificationsEnabled"
    static let stackNotifications = "stackNotifications"
    static let showReadingInMenuBar = "showReadingInMenuBar"
    static let disabledPacks = "disabledPacks"
    static let didSeedBundledPacks = "didSeedBundledPacks"
    static let lastIndex = "lastIndex"

    static let defaultRotationMinutes = 10
}

/// 앱의 중심 상태. 현재 단어와 로테이션 타이머를 관리한다 (architecture.md 참고).
@MainActor
final class RotationController: ObservableObject {
    @Published private(set) var words: [Word] = []
    @Published private(set) var index: Int = 0
    @Published var isPaused = false {
        didSet { restartTimer() }
    }

    var currentWord: Word? {
        words.indices.contains(index) ? words[index] : nil
    }

    /// 타이머에 의한 자동 교체 직후 호출된다 (수동 next/prev는 제외 — 알림 연동용)
    var onAutoAdvance: ((Word) -> Void)?

    private var timer: Timer?
    private let defaults = UserDefaults.standard

    init() {
        reload()
        restartTimer()
    }

    /// 데이터 디렉토리에서 단어장을 다시 읽고, 마지막 위치를 복원한다.
    func reload() {
        words = WordStore.load()
        index = words.isEmpty ? 0 : min(defaults.integer(forKey: SettingsKey.lastIndex), words.count - 1)
        publishToWidget()
    }

    func next() { advance(by: 1) }
    func previous() { advance(by: -1) }

    private func advance(by delta: Int) {
        guard !words.isEmpty else { return }
        var newIndex = index + delta
        if newIndex >= words.count {
            // 한 바퀴 돌면 셔플 후 처음부터
            words.shuffle()
            newIndex = 0
        } else if newIndex < 0 {
            newIndex = words.count - 1
        }
        index = newIndex
        defaults.set(index, forKey: SettingsKey.lastIndex)
        publishToWidget()
    }

    /// App Group에 현재 단어를 기록하고 위젯 타임라인을 갱신한다.
    private func publishToWidget() {
        SharedStore.saveCurrentWord(currentWord)
        WidgetCenter.shared.reloadAllTimelines()
    }

    func restartTimer() {
        timer?.invalidate()
        timer = nil
        guard !isPaused else { return }

        let stored = defaults.integer(forKey: SettingsKey.rotationMinutes)
        let minutes = stored > 0 ? stored : SettingsKey.defaultRotationMinutes
        timer = Timer.scheduledTimer(withTimeInterval: TimeInterval(minutes * 60), repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.next()
                if let word = self.currentWord {
                    self.onAutoAdvance?(word)
                }
            }
        }
    }
}
