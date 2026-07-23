import Foundation

/// 등록된 단어팩 하나 (파일 = 팩)
struct WordPack {
    let fileName: String
    let name: String?
    let wordCount: Int
}

/// `~/Library/Application Support/VocaBar/words/*.json` 을 읽어 단어장을 구성한다.
/// 파일 내용은 수정하지 않는다. 팩 삭제는 사용자의 명시적 요청(설정 화면)으로만 한다.
enum WordStore {
    static var dataDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("VocaBar/words", isDirectory: true)
    }

    /// 비활성화되지 않은 팩들의 단어를 모두 합쳐 반환한다.
    static func load() -> [Word] {
        seedBundledPacksIfNeeded()
        let disabled = disabledPackFileNames()
        var words: [Word] = []
        for url in jsonFiles() where !disabled.contains(url.lastPathComponent) {
            guard let data = try? Data(contentsOf: url),
                  let file = try? JSONDecoder().decode(WordFile.self, from: data) else { continue }
            words.append(contentsOf: file.words)
        }
        return words
    }

    /// 등록된 팩 목록 (설정 화면용). 비활성 팩도 포함한다.
    static func loadPacks() -> [WordPack] {
        seedBundledPacksIfNeeded()
        return jsonFiles().compactMap { url in
            guard let data = try? Data(contentsOf: url),
                  let file = try? JSONDecoder().decode(WordFile.self, from: data) else { return nil }
            return WordPack(fileName: url.lastPathComponent, name: file.name, wordCount: file.words.count)
        }
    }

    static func disabledPackFileNames() -> Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: SettingsKey.disabledPacks) ?? [])
    }

    static func setPack(fileName: String, enabled: Bool) {
        var disabled = disabledPackFileNames()
        if enabled {
            disabled.remove(fileName)
        } else {
            disabled.insert(fileName)
        }
        UserDefaults.standard.set(disabled.sorted(), forKey: SettingsKey.disabledPacks)
    }

    /// 팩 파일을 삭제한다 (사용자의 명시적 요청 시에만 호출).
    static func deletePack(fileName: String) throws {
        try FileManager.default.removeItem(at: dataDirectory.appendingPathComponent(fileName))
        setPack(fileName: fileName, enabled: true)
    }

    private static func jsonFiles() -> [URL] {
        let contents = (try? FileManager.default.contentsOfDirectory(
            at: dataDirectory, includingPropertiesForKeys: nil)) ?? []
        return contents
            .filter { $0.pathExtension.lowercased() == "json" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    /// 최초 1회, 번들 단어팩 전체를 데이터 디렉토리에 복사한다.
    /// 빈 폴더 기준이 아니라 1회성 플래그 기준 — 사용자가 팩을 전부 삭제해도 되살리지 않는다.
    private static func seedBundledPacksIfNeeded() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: SettingsKey.didSeedBundledPacks) else { return }
        let fm = FileManager.default
        try? fm.createDirectory(at: dataDirectory, withIntermediateDirectories: true)
        let bundled = Bundle.main.urls(forResourcesWithExtension: "json", subdirectory: nil) ?? []
        for url in bundled {
            let destination = dataDirectory.appendingPathComponent(url.lastPathComponent)
            if !fm.fileExists(atPath: destination.path) {
                try? fm.copyItem(at: url, to: destination)
            }
        }
        defaults.set(true, forKey: SettingsKey.didSeedBundledPacks)
    }
}
