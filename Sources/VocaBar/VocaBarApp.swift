import SwiftUI

@main
struct VocaBarApp: App {
    @StateObject private var rotation = RotationController()
    @StateObject private var notifications = NotificationScheduler()
    @StateObject private var widgetCommands = WidgetCommandListener()
    @AppStorage(SettingsKey.showReadingInMenuBar) private var showReadingInMenuBar = true

    var body: some Scene {
        MenuBarExtra {
            WordPopoverView()
                .environmentObject(rotation)
                .environmentObject(notifications)
        } label: {
            menuBarLabel
                .task {
                    notifications.start(rotation: rotation)
                    widgetCommands.start(rotation: rotation)
                }
        }
        .menuBarExtraStyle(.window)
    }

    @ViewBuilder
    private var menuBarLabel: some View {
        if let word = rotation.currentWord {
            // 메뉴바 공간을 고려해 최대 24자까지만 표시 (product-spec F1)
            Text(String(menuBarTitle(for: word).prefix(24)))
        } else {
            Image(systemName: "book.closed")
        }
    }

    private func menuBarTitle(for word: Word) -> String {
        guard showReadingInMenuBar, let reading = word.reading, !reading.isEmpty else { return word.term }
        return "\(word.term) (\(reading))"
    }
}
