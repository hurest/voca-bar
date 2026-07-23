import AppKit
import SwiftUI

struct WordPopoverView: View {
    private enum Screen {
        case word, settings, importer
    }

    @EnvironmentObject private var rotation: RotationController
    @State private var screen: Screen = .word

    var body: some View {
        Group {
            switch screen {
            case .settings:
                SettingsView(onBack: { screen = .word })
            case .importer:
                ImportView(onBack: { screen = .word })
            case .word:
                if let word = rotation.currentWord {
                    wordDetail(word)
                } else {
                    emptyState
                }
            }
        }
        .padding(16)
        .frame(width: 300)
    }

    private func wordDetail(_ word: Word) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                if let reading = word.reading, !reading.isEmpty {
                    Text(reading)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Text(word.term)
                    .font(.system(size: 30, weight: .bold))
                Text(word.meaning)
                    .font(.title3)
            }

            if let example = word.example, !example.isEmpty {
                Text(example)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider()

            HStack {
                Button(action: rotation.previous) {
                    Image(systemName: "chevron.left")
                }
                .help("이전 단어")

                Button(action: { rotation.isPaused.toggle() }) {
                    Image(systemName: rotation.isPaused ? "play.fill" : "pause.fill")
                }
                .help(rotation.isPaused ? "로테이션 재개" : "로테이션 일시정지")

                Button(action: rotation.next) {
                    Image(systemName: "chevron.right")
                }
                .help("다음 단어")

                Spacer()

                Text("\(rotation.index + 1) / \(rotation.words.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            bottomBar
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Text("단어장이 비어 있어요")
                .font(.headline)
            Text("데이터 폴더에 단어 JSON 파일을 넣고\n다시 읽기를 눌러주세요.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("데이터 폴더 열기", action: openDataFolder)

            Divider()

            bottomBar
        }
    }

    private var bottomBar: some View {
        HStack {
            Button("다시 읽기", action: rotation.reload)
                .help("단어 파일을 다시 읽습니다")
            Button("폴더", action: openDataFolder)
                .help("단어 데이터 폴더를 엽니다")
            Button("가져오기") { screen = .importer }
                .help("JSON 파일이나 URL로 단어팩을 추가합니다")
            Spacer()
            Button("설정") { screen = .settings }
            Button("종료") { NSApplication.shared.terminate(nil) }
        }
        .buttonStyle(.borderless)
        .font(.callout)
    }

    private func openDataFolder() {
        NSWorkspace.shared.open(WordStore.dataDirectory)
    }
}
