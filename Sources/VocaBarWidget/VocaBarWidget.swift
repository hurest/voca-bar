import AppIntents
import SwiftUI
import WidgetKit

/// 위젯의 "다음 단어" 버튼. 요청 파일만 쓰고, 실제 교체는 앱(WidgetCommandListener)이 한다.
struct NextWordIntent: AppIntent {
    static let title: LocalizedStringResource = "다음 단어"
    static let description = IntentDescription("다음 단어로 넘깁니다. VocaBar 앱이 실행 중일 때 동작합니다.")

    func perform() async throws -> some IntentResult {
        SharedStore.requestNextWord()
        return .result()
    }
}

@main
struct VocaBarWidgetBundle: WidgetBundle {
    var body: some Widget {
        CurrentWordWidget()
    }
}

struct CurrentWordEntry: TimelineEntry {
    let date: Date
    let word: Word?
}

struct CurrentWordProvider: TimelineProvider {
    private static let placeholderWord = Word(
        term: "勉強", reading: "べんきょう", meaning: "공부",
        example: "毎日日本語を勉強しています。"
    )

    func placeholder(in context: Context) -> CurrentWordEntry {
        CurrentWordEntry(date: .now, word: Self.placeholderWord)
    }

    func getSnapshot(in context: Context, completion: @escaping (CurrentWordEntry) -> Void) {
        completion(CurrentWordEntry(date: .now, word: SharedStore.loadCurrentWord() ?? Self.placeholderWord))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CurrentWordEntry>) -> Void) {
        // 단어 전환은 앱이 WidgetCenter.reloadAllTimelines()로 알려주므로 자체 갱신은 하지 않는다
        let entry = CurrentWordEntry(date: .now, word: SharedStore.loadCurrentWord())
        completion(Timeline(entries: [entry], policy: .never))
    }
}

struct CurrentWordWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "CurrentWordWidget", provider: CurrentWordProvider()) { entry in
            CurrentWordView(entry: entry)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("현재 단어")
        .description("메뉴바에 표시 중인 단어를 보여줍니다.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct CurrentWordView: View {
    @Environment(\.widgetFamily) private var family
    let entry: CurrentWordEntry

    var body: some View {
        if let word = entry.word {
            switch family {
            case .systemMedium:
                mediumView(word)
            default:
                smallView(word)
            }
        } else {
            Text("VocaBar 앱을\n실행해주세요")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    /// small: 단어 + 읽기만 (active recall — 뜻은 보여주지 않는다)
    private func smallView(_ word: Word) -> some View {
        VStack(spacing: 4) {
            if let reading = word.reading, !reading.isEmpty {
                Text(reading)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text(word.term)
                .font(.system(size: 28, weight: .bold))
                .minimumScaleFactor(0.5)
                .lineLimit(1)
        }
    }

    /// medium: 뜻과 예문까지 표시 + 다음 단어 버튼
    private func mediumView(_ word: Word) -> some View {
        HStack(spacing: 12) {
            VStack(spacing: 4) {
                if let reading = word.reading, !reading.isEmpty {
                    Text(reading)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text(word.term)
                    .font(.system(size: 28, weight: .bold))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: 6) {
                Text(word.meaning)
                    .font(.headline)
                if let example = word.example, !example.isEmpty {
                    Text(example)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button(intent: NextWordIntent()) {
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
            }
            .buttonStyle(.bordered)
            .clipShape(Circle())
        }
    }
}
