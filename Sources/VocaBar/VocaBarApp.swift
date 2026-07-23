import SwiftUI

@main
struct VocaBarApp: App {
    @StateObject private var rotation = RotationController()
    @StateObject private var notifications = NotificationScheduler()

    var body: some Scene {
        MenuBarExtra {
            WordPopoverView()
                .environmentObject(rotation)
                .environmentObject(notifications)
        } label: {
            menuBarLabel
                .task { notifications.start(rotation: rotation) }
        }
        .menuBarExtraStyle(.window)
    }

    @ViewBuilder
    private var menuBarLabel: some View {
        if let word = rotation.currentWord {
            // 메뉴바 공간을 고려해 최대 12자까지만 표시 (product-spec F1)
            Text(String(word.term.prefix(12)))
        } else {
            Image(systemName: "book.closed")
        }
    }
}
