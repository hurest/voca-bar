# Data Format

관련: [product-spec.md](product-spec.md) · [architecture.md](architecture.md)

## 저장 위치

```
~/Library/Application Support/VocaBar/words/*.json
```

- 앱은 이 디렉토리의 모든 `.json` 파일을 읽어 단어장을 구성한다
- 파일이 여러 개면 모두 합친다 (파일 = 단어장 묶음 단위, 예: `jlpt-n3.json`, `business-ja.json`)
- 앱은 이 파일들을 **읽기만** 하고 수정하지 않는다
- 첫 실행 시 디렉토리가 비어 있으면 번들 샘플(`words-ja-sample.json`)을 복사한다

## 스키마

```json
{
  "language": "ja",
  "name": "JLPT N3 기초",
  "words": [
    {
      "term": "勉強",
      "reading": "べんきょう",
      "meaning": "공부",
      "example": "毎日日本語を勉強しています。"
    }
  ]
}
```

### 필드 정의

| 필드 | 타입 | 필수 | 설명 |
|---|---|---|---|
| `language` | string | ✔ | BCP-47 언어 코드 (`ja`, `en`, `zh` …). v1에서는 표시용 메타데이터 |
| `name` | string | — | 단어장 이름 (표시용) |
| `words` | array | ✔ | 단어 목록 |
| `words[].term` | string | ✔ | 메뉴바에 표시되는 표기 |
| `words[].reading` | string | — | 읽기 (일본어: 후리가나). 없으면 팝오버에서 생략 |
| `words[].meaning` | string | ✔ | 뜻 |
| `words[].example` | string | — | 예문 |

### 설계 원칙

- **언어 중립**: `term / reading / meaning / example` 구조는 어떤 언어에도 적용 가능하다. 일본어의 후리가나, 중국어의 병음 모두 `reading`에 들어간다
- **관대한 파싱**: 필수 필드가 빠진 단어는 건너뛰고, 파싱에 실패한 파일은 무시한다 (앱이 죽지 않는다)
- **하위 호환**: 필드 추가는 자유롭게 하되, 기존 필드의 의미 변경은 하지 않는다

## 향후 확장 (v2+)

- `tags`: 단어 필터링용
- `level`: JLPT 레벨 등 난이도
- SRS 도입 시 학습 이력은 단어 파일이 아닌 **별도 파일**에 저장한다 (단어 파일은 계속 읽기 전용)
