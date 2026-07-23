import AppKit
import SwiftUI

struct ImportView: View {
    let onBack: () -> Void

    @EnvironmentObject private var rotation: RotationController
    @State private var urlString = ""
    @State private var isDownloading = false
    @State private var message: String?
    @State private var succeeded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                }
                .buttonStyle(.borderless)
                Text("단어팩 가져오기")
                    .font(.headline)
            }

            Divider()

            Button("JSON 파일 선택…", action: importFiles)

            HStack {
                TextField("https://example.com/words.json", text: $urlString)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(downloadFromURL)
                Button("받기", action: downloadFromURL)
                    .disabled(isDownloading || urlString.isEmpty)
            }

            if isDownloading {
                ProgressView()
                    .controlSize(.small)
            }

            if let message {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(succeeded ? Color.green : Color.red)
            }

            Text("검증을 통과한 파일만 데이터 폴더에 추가되고,\n기존 단어팩은 그대로 유지됩니다.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private func importFiles() {
        do {
            // 파일 패널이 뜨면 팝오버가 닫히므로 결과는 알림창으로 보여준다
            guard let count = try WordPackImporter.importFromFiles() else { return }
            rotation.reload()
            showResultAlert("단어 \(count)개를 추가했어요", isError: false)
        } catch {
            showResultAlert(error.localizedDescription, isError: true)
        }
    }

    private func downloadFromURL() {
        guard !urlString.isEmpty, !isDownloading else { return }
        isDownloading = true
        message = nil
        Task {
            do {
                let count = try await WordPackImporter.importFromURL(urlString)
                rotation.reload()
                succeeded = true
                message = "단어 \(count)개를 추가했어요"
                urlString = ""
            } catch {
                succeeded = false
                message = error.localizedDescription
            }
            isDownloading = false
        }
    }

    private func showResultAlert(_ text: String, isError: Bool) {
        // 파일 패널이 뜨는 시점에 팝오버는 이미 닫혀 있으므로 일반 앱 모달로 충분하다
        let alert = NSAlert()
        alert.messageText = isError ? "가져오기 실패" : "가져오기 완료"
        alert.informativeText = text
        alert.alertStyle = isError ? .warning : .informational
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }
}
