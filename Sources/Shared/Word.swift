import Foundation

struct Word: Codable, Equatable, Hashable {
    let term: String
    let reading: String?
    let meaning: String
    let example: String?
}

/// 단어장 파일 하나. 관대한 파싱: 깨진 단어 항목은 건너뛴다 (data-format.md 참고).
struct WordFile: Decodable {
    let language: String
    let name: String?
    let words: [Word]

    private enum CodingKeys: String, CodingKey { case language, name, words }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        language = try container.decode(String.self, forKey: .language)
        name = try container.decodeIfPresent(String.self, forKey: .name)

        var items = try container.nestedUnkeyedContainer(forKey: .words)
        var parsed: [Word] = []
        while !items.isAtEnd {
            if let word = try? items.decode(Word.self) {
                parsed.append(word)
            } else {
                _ = try? items.decode(SkippedEntry.self)
            }
        }
        words = parsed.filter { !$0.term.isEmpty && !$0.meaning.isEmpty }
    }
}

/// 어떤 JSON 값이든 소비만 하고 버리는 디코더 (컨테이너 인덱스 전진용)
private struct SkippedEntry: Decodable {
    init(from decoder: Decoder) throws {}
}
