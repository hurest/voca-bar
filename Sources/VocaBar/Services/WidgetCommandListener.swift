import Foundation

/// 위젯이 쓰는 요청 파일(next-request.txt)을 감시하다가 새 요청이 오면 단어를 넘긴다.
/// 위젯 → 앱 방향 통신: 샌드박스 위젯과는 파일로만 대화한다 (architecture.md 참고).
@MainActor
final class WidgetCommandListener: ObservableObject {
    private var source: DispatchSourceFileSystemObject?
    private var lastRequest: String?

    func start(rotation: RotationController) {
        guard source == nil else { return }
        let directory = SharedStore.sharedDirectory
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        // 앱 시작 전에 남아 있던 요청은 무시한다
        lastRequest = SharedStore.readNextRequest()

        let fd = open(directory.path, O_EVTONLY)
        guard fd >= 0 else { return }
        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd, eventMask: .write, queue: .main)
        source.setEventHandler { [weak self, weak rotation] in
            guard let self, let rotation,
                  let request = SharedStore.readNextRequest(),
                  request != self.lastRequest else { return }
            self.lastRequest = request
            rotation.next()
        }
        source.setCancelHandler { close(fd) }
        source.resume()
        self.source = source
    }
}
