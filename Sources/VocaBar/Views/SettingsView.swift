import AppKit
import SwiftUI
import UserNotifications

struct SettingsView: View {
    let onBack: () -> Void

    @EnvironmentObject private var rotation: RotationController
    @EnvironmentObject private var notifications: NotificationScheduler

    @AppStorage(SettingsKey.rotationMinutes) private var rotationMinutes = SettingsKey.defaultRotationMinutes
    @AppStorage(SettingsKey.notificationsEnabled) private var notificationsEnabled = true
    @AppStorage(SettingsKey.stackNotifications) private var stackNotifications = true
    @AppStorage(SettingsKey.showReadingInMenuBar) private var showReadingInMenuBar = true

    @State private var packs: [WordPack] = []
    @State private var disabledPacks: Set<String> = []
    @State private var pendingDeletion: String?
    @State private var deleteError: String?
    @State private var systemAlertStyle: UNAlertStyle?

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

            Toggle("메뉴바에 읽기 표시", isOn: $showReadingInMenuBar)

            Toggle("단어 교체 시 알림", isOn: $notificationsEnabled)

            Toggle("알림 센터에 누적", isOn: $stackNotifications)
                .disabled(!notificationsEnabled)
                .help("끄면 항상 최신 단어 알림 하나만 남습니다")

            // 배너(자동 사라짐) vs 알림(계속 표시)은 macOS 정책상 앱이 바꿀 수 없다.
            // 현재 상태를 읽어서 보여주고 시스템 설정으로 안내만 한다.
            VStack(alignment: .leading, spacing: 2) {
                if systemAlertStyle == .banner {
                    Text("현재 macOS 스타일: 배너 (자동으로 사라짐)")
                        .font(.caption)
                        .foregroundStyle(.orange)
                    Text("계속 표시하려면 시스템 설정에서 '지속'으로 바꿔주세요.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                } else if systemAlertStyle == .alert {
                    Text("현재 macOS 스타일: 지속 (직접 닫을 때까지 표시)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Button("알림 스타일 시스템 설정 열기…") {
                    let url = URL(string: "x-apple.systempreferences:com.apple.preference.notifications?id=dev.mark.vocabar")!
                    NSWorkspace.shared.open(url)
                }
                .buttonStyle(.link)
                .font(.caption)
            }

            Divider()

            Text("단어팩")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            ForEach(packs, id: \.fileName) { pack in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Toggle(isOn: enabledBinding(for: pack)) {
                            Text("\(pack.name ?? pack.fileName) — \(pack.wordCount)개")
                                .lineLimit(1)
                        }
                        .toggleStyle(.checkbox)
                        Spacer()
                        Button {
                            pendingDeletion = pack.fileName
                            deleteError = nil
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.borderless)
                        .help("단어팩 파일을 삭제합니다")
                    }

                    // 창 기반 모달(NSAlert/시트)은 팝오버와 충돌하므로 인라인으로 확인한다
                    if pendingDeletion == pack.fileName {
                        HStack {
                            Text("파일을 삭제할까요? 되돌릴 수 없어요.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button("삭제", role: .destructive) { performDelete(pack) }
                            Button("취소") { pendingDeletion = nil }
                        }
                        .controlSize(.small)
                    }
                }
            }

            if let deleteError {
                Text(deleteError)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
        .onAppear {
            refreshPacks()
            refreshSystemAlertStyle()
        }
    }

    private func refreshPacks() {
        packs = WordStore.loadPacks()
        disabledPacks = WordStore.disabledPackFileNames()
    }

    private func refreshSystemAlertStyle() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                systemAlertStyle = settings.alertStyle
            }
        }
    }

    private func enabledBinding(for pack: WordPack) -> Binding<Bool> {
        Binding(
            get: { !disabledPacks.contains(pack.fileName) },
            set: { enabled in
                WordStore.setPack(fileName: pack.fileName, enabled: enabled)
                disabledPacks = WordStore.disabledPackFileNames()
                rotation.reload()
            }
        )
    }

    private func performDelete(_ pack: WordPack) {
        pendingDeletion = nil
        do {
            try WordStore.deletePack(fileName: pack.fileName)
        } catch {
            deleteError = "삭제 실패: \(error.localizedDescription)"
        }
        refreshPacks()
        rotation.reload()
    }
}
