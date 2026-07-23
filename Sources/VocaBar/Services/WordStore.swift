import Foundation

/// `~/Library/Application Support/VocaBar/words/*.json` 을 읽어 단어장을 구성한다.
/// 파일은 읽기 전용으로 다루며, 파싱 실패한 파일은 건너뛴다.
enum WordStore {
    static var dataDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("VocaBar/words", isDirectory: true)
    }

    static func load() -> [Word] {
        seedSampleIfNeeded()
        var words: [Word] = []
        for url in jsonFiles() {
            guard let data = try? Data(contentsOf: url),
                  let file = try? JSONDecoder().decode(WordFile.self, from: data) else { continue }
            words.append(contentsOf: file.words)
        }
        return words
    }

    private static func jsonFiles() -> [URL] {
        let contents = (try? FileManager.default.contentsOfDirectory(
            at: dataDirectory, includingPropertiesForKeys: nil)) ?? []
        return contents
            .filter { $0.pathExtension.lowercased() == "json" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    /// 첫 실행 시 번들 샘플 단어장을 데이터 디렉토리에 복사한다.
    private static func seedSampleIfNeeded() {
        let fm = FileManager.default
        try? fm.createDirectory(at: dataDirectory, withIntermediateDirectories: true)
        guard jsonFiles().isEmpty,
              let sample = Bundle.main.url(forResource: "words-ja-sample", withExtension: "json")
        else { return }
        try? fm.copyItem(at: sample, to: dataDirectory.appendingPathComponent("words-ja-sample.json"))
    }
}
