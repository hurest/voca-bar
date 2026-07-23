import AppKit
import Foundation
import UniformTypeIdentifiers

enum WordPackImportError: LocalizedError {
    case invalidJSON
    case noValidWords
    case invalidURL
    case downloadFailed

    var errorDescription: String? {
        switch self {
        case .invalidJSON: "JSON 형식이 올바르지 않아요"
        case .noValidWords: "유효한 단어가 없어요 (term/meaning 필수)"
        case .invalidURL: "URL이 올바르지 않아요 (https://…)"
        case .downloadFailed: "다운로드에 실패했어요"
        }
    }
}

/// 외부 단어팩(JSON)을 검증해 데이터 디렉토리에 추가한다.
/// 기존 파일은 절대 수정/덮어쓰기하지 않는다 — 이름이 겹치면 `-2`, `-3` 접미사를 붙인다.
@MainActor
enum WordPackImporter {
    /// 파일 선택 대화상자로 단어팩을 추가한다. 취소하면 nil, 성공하면 추가된 단어 수.
    static func importFromFiles() throws -> Int? {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = true
        panel.message = "추가할 단어팩 JSON 파일을 선택하세요"
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, !panel.urls.isEmpty else { return nil }

        var total = 0
        for url in panel.urls {
            guard let data = try? Data(contentsOf: url) else { throw WordPackImportError.invalidJSON }
            total += try install(data: data, suggestedName: url.lastPathComponent)
        }
        return total
    }

    /// URL에서 단어팩을 내려받아 추가한다. 성공하면 추가된 단어 수.
    static func importFromURL(_ urlString: String) async throws -> Int {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(), scheme == "https" || scheme == "http"
        else { throw WordPackImportError.invalidURL }

        guard let (data, response) = try? await URLSession.shared.data(from: url),
              (response as? HTTPURLResponse).map({ (200..<300).contains($0.statusCode) }) ?? true
        else { throw WordPackImportError.downloadFailed }

        let name = url.lastPathComponent.lowercased().hasSuffix(".json")
            ? url.lastPathComponent : "downloaded.json"
        return try install(data: data, suggestedName: name)
    }

    private static func install(data: Data, suggestedName: String) throws -> Int {
        guard let file = try? JSONDecoder().decode(WordFile.self, from: data) else {
            throw WordPackImportError.invalidJSON
        }
        guard !file.words.isEmpty else { throw WordPackImportError.noValidWords }

        let dir = WordStore.dataDirectory
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let base = suggestedName.replacingOccurrences(of: "/", with: "-")
        let stem = base.lowercased().hasSuffix(".json") ? String(base.dropLast(5)) : base
        var destination = dir.appendingPathComponent("\(stem).json")
        var counter = 2
        while FileManager.default.fileExists(atPath: destination.path) {
            destination = dir.appendingPathComponent("\(stem)-\(counter).json")
            counter += 1
        }
        try data.write(to: destination)
        return file.words.count
    }
}
