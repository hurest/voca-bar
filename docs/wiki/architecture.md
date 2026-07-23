# Architecture

관련: [product-spec.md](product-spec.md) · [data-format.md](data-format.md) · [roadmap.md](roadmap.md)

## 기술 스택

- **언어/UI**: Swift 5.9+, SwiftUI `MenuBarExtra` (macOS 14+)
- **위젯**: WidgetKit 확장 (`.appex`, systemSmall/systemMedium)
- **알림**: UserNotifications (`UNUserNotificationCenter`)
- **빌드**: XcodeGen(`project.yml`) → `.xcodeproj` 생성 → `xcodebuild` + Makefile
  - `.xcodeproj`는 생성물이므로 커밋하지 않는다 (`project.yml`이 진실의 원천)
  - `UNUserNotificationCenter`는 번들 컨텍스트가 필요하므로 항상 `.app` 번들로 실행한다
- **설정 저장**: UserDefaults (`@AppStorage`)

## 타겟 & 모듈 구조

```
Sources/
├── Shared/                   # 앱·위젯 공용 (양쪽 타겟에 포함)
│   ├── Word.swift            # Word, WordFile 모델 (관대한 파싱)
│   └── SharedStore.swift     # 공유 파일로 현재 단어 전달 (앱→위젯)
├── VocaBar/                  # 앱 타겟
│   ├── VocaBarApp.swift      # @main, MenuBarExtra 정의
│   ├── Services/
│   │   ├── WordStore.swift   # 데이터 디렉토리에서 JSON 로드, 샘플 시딩
│   │   ├── RotationController.swift  # 현재 단어 상태 + 로테이션 타이머
│   │   └── NotificationScheduler.swift # 알림 권한 요청 + 주기 알림
│   └── Views/
│       ├── WordPopoverView.swift # 팝오버: 단어 상세 + 컨트롤
│       └── SettingsView.swift    # 설정 화면
└── VocaBarWidget/            # 위젯 타겟
    └── VocaBarWidget.swift   # TimelineProvider + small/medium 뷰
Resources/words-ja-sample.json # 번들 샘플 단어장 (앱 타겟)
```

### 책임 분리

- **WordStore**: `~/Library/Application Support/VocaBar/words/` 의 `*.json` 을 모두 읽어 하나의 단어 리스트로 합친다. 비어 있으면 번들 샘플을 복사한다. 파싱 실패한 파일은 건너뛴다.
- **RotationController**: 앱의 중심 상태. `currentWord`, `isPaused` 를 publish 하고 로테이션 타이머를 관리한다. 단어가 바뀔 때마다 `SharedStore`에 기록하고 `WidgetCenter.reloadAllTimelines()`를 호출한다.
- **NotificationScheduler**: 권한 요청 후, 설정 간격의 in-process 타이머로 현재 단어 알림을 발송한다.
- **SharedStore**: `~/Library/Application Support/VocaBar/current-word.json`. 앱이 쓰고 위젯이 읽는다. 샌드박스 안에서는 `NSHomeDirectory()`가 컨테이너 홈을 반환하므로 `getpwuid`로 실제 홈을 조회한다.

### 상태 흐름

```
WordStore.load() ──▶ RotationController(words)
                          │ currentWord (@Published)
                          ├──▶ MenuBarExtra label (메뉴바 텍스트)
                          ├──▶ WordPopoverView (상세)
                          ├──▶ NotificationScheduler (알림 내용)
                          └──▶ SharedStore ──▶ VocaBarWidget (공유 파일)
```

위젯 타임라인은 `.never` 정책 — 자체 갱신하지 않고 앱이 단어를 바꿀 때 reload를 트리거한다.

## 빌드 & 실행

```bash
make build     # xcodegen generate + xcodebuild + ad-hoc 서명
make run       # build 후 로컬 build/VocaBar.app 실행 (위젯 등록 안 됨)
make install   # /Applications에 설치 후 실행 — 위젯 갤러리에 노출됨
make clean
```

### 서명 (개발자 계정 없이)

1. `xcodebuild ... CODE_SIGNING_ALLOWED=NO` 로 서명 없이 빌드
2. Makefile에서 `codesign --sign -` (ad-hoc)로 **안쪽 appex부터** 엔타이틀먼트를 포함해 직접 서명

**App Group을 쓰지 않는 이유**: 처음에는 App Group으로 앱↔위젯을 연결했지만, App Group은
프로비저닝 프로파일로 소유권을 검증하므로 ad-hoc 서명에서는 샌드박스 위젯이 그룹 컨테이너를
읽지 못했다 (위젯이 빈 상태로 렌더링). 대신 위젯 엔타이틀먼트에
`temporary-exception.files.home-relative-path.read-only`로 공유 파일 경로만 열었다 —
이 방식은 프로비저닝이 필요 없다. Apple Developer 계정으로 정식 서명하게 되면 App Group으로 되돌리는 게 맞다.

### 위젯 등록 제약

macOS는 **/Applications 안에 있는 앱**의 WidgetKit 확장만 위젯 갤러리에 등록한다.
위젯까지 확인하려면 `make run`이 아니라 `make install`을 사용해야 한다. 등록 확인:

```bash
pluginkit -m | grep vocabar   # dev.mark.vocabar.widget(…) 이 보여야 함
```

## 주요 기술 결정과 이유

| 결정 | 이유 |
|---|---|
| SwiftUI `MenuBarExtra` (`.window` 스타일) | 팝오버형 메뉴바 UI를 선언적으로 구성 가능, macOS 13+ 표준 방식 |
| XcodeGen (SPM+Makefile에서 전환) | WidgetKit `.appex` 임베딩·엔타이틀먼트가 필요해짐. `.xcodeproj`를 커밋하지 않아 리포는 계속 가벼움 |
| 공유 파일 + 샌드박스 읽기 예외 (`current-word.json`) | 위젯은 샌드박스라 앱 파일을 직접 못 읽고, App Group은 ad-hoc 서명에서 동작하지 않음 (위 "서명" 참고) |
| 위젯 타임라인 `.never` + 앱이 reload 트리거 | 로테이션의 단일 소유자는 앱(RotationController). 위젯이 따로 돌면 메뉴바와 어긋남 |
| in-process 알림 타이머 | v1 단순화. 앱이 항상 떠 있는 메뉴바 앱이므로 충분. 절전 복귀 시 오차는 허용 |
| 데이터는 읽기 전용 (앱이 파일을 수정하지 않음) | 사용자가 단어 파일의 단일 소유자. 동기화/충돌 문제 없음 |
