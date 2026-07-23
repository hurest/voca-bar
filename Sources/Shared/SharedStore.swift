import Foundation

/// 앱 ↔ 위젯이 현재 단어를 공유하는 파일 저장소.
/// 앱(비샌드박스)이 `~/Library/Application Support/VocaBar/current-word.json`에 쓰고,
/// 위젯(샌드박스)은 read-only 경로 예외 엔타이틀먼트로 같은 파일을 읽는다.
/// App Group을 쓰지 않는 이유: ad-hoc 서명으로는 macOS가 그룹 컨테이너 접근을
/// 승인하지 않는다 (architecture.md 참고).
enum SharedStore {
    /// 샌드박스 안에서 NSHomeDirectory()는 컨테이너 홈을 반환하므로 실제 홈을 조회한다.
    private static var realHomeDirectory: URL {
        let home = getpwuid(getuid()).flatMap { String(validatingUTF8: $0.pointee.pw_dir) }
        return URL(fileURLWithPath: home ?? NSHomeDirectory())
    }

    static var sharedDirectory: URL {
        realHomeDirectory.appendingPathComponent("Library/Application Support/VocaBar")
    }

    static var currentWordURL: URL {
        sharedDirectory.appendingPathComponent("current-word.json")
    }

    /// 위젯 → 앱 방향의 "다음 단어" 요청 파일. 위젯이 새 UUID를 쓰면 앱이 감지해 처리한다.
    static var nextRequestURL: URL {
        sharedDirectory.appendingPathComponent("next-request.txt")
    }

    static func saveCurrentWord(_ word: Word?) {
        let url = currentWordURL
        guard let word else {
            try? FileManager.default.removeItem(at: url)
            return
        }
        try? FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(word) {
            try? data.write(to: url, options: .atomic)
        }
    }

    static func loadCurrentWord() -> Word? {
        guard let data = try? Data(contentsOf: currentWordURL) else { return nil }
        return try? JSONDecoder().decode(Word.self, from: data)
    }

    /// 위젯에서 호출: 앱에 다음 단어로 넘기라고 요청한다.
    static func requestNextWord() {
        try? UUID().uuidString.write(to: nextRequestURL, atomically: true, encoding: .utf8)
    }

    static func readNextRequest() -> String? {
        try? String(contentsOf: nextRequestURL, encoding: .utf8)
    }
}
