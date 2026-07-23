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
│   │   ├── NotificationScheduler.swift # 알림 권한 요청 + 주기 알림
│   │   └── WordPackImporter.swift    # 파일/URL 단어팩 가져오기 (검증 + 저장)
│   └── Views/
│       ├── WordPopoverView.swift # 팝오버: 단어 상세 + 컨트롤 (word/settings/importer 화면 전환)
│       ├── SettingsView.swift    # 설정 화면
│       └── ImportView.swift      # 단어팩 가져오기 화면
└── VocaBarWidget/            # 위젯 타겟
    └── VocaBarWidget.swift   # TimelineProvider + small/medium 뷰
Resources/*.json               # 번들 단어팩 (기초 샘플·숫자·날짜·시간, 앱 타겟)
Resources/AppIcon.icns         # 앱 아이콘 (Info.plist CFBundleIconFile)
Assets/app-icon-source.png     # 아이콘 원본 1024px (재생성용)
```

### 책임 분리

- **WordStore**: `~/Library/Application Support/VocaBar/words/` 의 `*.json` 을 읽어 단어 리스트를 만든다. 팩(=파일) 단위로 비활성/삭제를 지원한다 — 비활성 목록은 UserDefaults(`disabledPacks`), 삭제는 파일 제거. 최초 1회만 번들 팩을 시딩한다 (`didSeedBundledPacks` 플래그 — 삭제한 팩이 되살아나지 않도록 빈 폴더 기준이 아님). 파싱 실패한 파일은 건너뛴다.
- **RotationController**: 앱의 중심 상태. `currentWord`, `isPaused` 를 publish 하고 로테이션 타이머를 관리한다. 단어가 바뀔 때마다 `SharedStore`에 기록하고 `WidgetCenter.reloadAllTimelines()`를 호출한다.
- **NotificationScheduler**: 권한 요청 후, RotationController의 `onAutoAdvance` 콜백에 연동해 자동 교체 시 새 단어 알림을 발송한다 (별도 타이머 없음).
- **SharedStore**: `~/Library/Application Support/VocaBar/` 의 공유 파일들. `current-word.json`은 앱이 쓰고 위젯이 읽고, `next-request.txt`는 반대로 위젯(다음 단어 버튼)이 쓰고 앱이 읽는다. 샌드박스 안에서는 `NSHomeDirectory()`가 컨테이너 홈을 반환하므로 `getpwuid`로 실제 홈을 조회한다.
- **WidgetCommandListener**: 공유 디렉토리를 `DispatchSource`로 감시하다가 `next-request.txt`의 새 요청을 발견하면 `rotation.next()`를 호출한다. **주의**: 디렉토리 감시는 엔트리 변경(생성/rename)만 잡으므로 요청 파일은 반드시 atomic write(임시 파일 + rename)로 써야 한다 — in-place 수정은 이벤트가 발생하지 않는다.
- **WordPackImporter**: 파일 패널 또는 URL 다운로드로 받은 JSON을 `WordFile`로 검증한 뒤 데이터 디렉토리에 **새 파일로만** 저장한다 (이름 충돌 시 접미사). 기존 파일을 수정하지 않는 읽기 전용 원칙은 유지된다. 파일 패널이 뜨면 팝오버가 닫히므로 파일 가져오기 결과는 NSAlert로 알린다.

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
make dmg       # build/VocaBar-<버전>.dmg 생성 (앱 + Applications 링크, UDZO)
make clean
```

### 배포 (DMG)

`make dmg`는 개인 배포/백업용이다. **ad-hoc 서명이므로 다른 Mac에서 내려받으면
Gatekeeper가 실행을 막는다** — 받는 쪽에서 `xattr -d com.apple.quarantine /Applications/VocaBar.app`
또는 우클릭 → 열기로 우회해야 한다. 공개 배포하려면 Apple Developer ID 서명 + 공증(notarization)이
필요하다 (이때 App Group 복귀도 함께 — 아래 "서명" 참고).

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

### 앱 아이콘 재생성

원본(`Assets/app-icon-source.png`, 1024px)을 바꾸면: ① CoreGraphics 스크립트로 Apple 아이콘 그리드(1024 캔버스, 824px 둥근 사각형 r≈185, 투명 여백)로 정규화 → ② `sips`로 10개 사이즈 리사이즈 → ③ `iconutil -c icns`로 `Resources/AppIcon.icns` 생성. (일회성 작업이라 Makefile에는 없음 — [log.md](log.md) 2026-07-23 항목 참고)

## 주요 기술 결정과 이유

| 결정 | 이유 |
|---|---|
| SwiftUI `MenuBarExtra` (`.window` 스타일) | 팝오버형 메뉴바 UI를 선언적으로 구성 가능, macOS 13+ 표준 방식 |
| XcodeGen (SPM+Makefile에서 전환) | WidgetKit `.appex` 임베딩·엔타이틀먼트가 필요해짐. `.xcodeproj`를 커밋하지 않아 리포는 계속 가벼움 |
| 공유 파일 + 샌드박스 예외 (read-write) | 위젯은 샌드박스라 앱 파일을 직접 못 읽고, App Group은 ad-hoc 서명에서 동작하지 않음 (위 "서명" 참고). read-write인 이유는 위젯의 다음 단어 요청 파일 |
| 위젯 버튼은 요청 파일만 쓰고 교체는 앱이 수행 | 로테이션의 단일 소유자는 앱 — 위젯이 직접 바꾸면 인덱스/셔플 순서가 어긋남 |
| 위젯 타임라인 `.never` + 앱이 reload 트리거 | 로테이션의 단일 소유자는 앱(RotationController). 위젯이 따로 돌면 메뉴바와 어긋남 |
| 알림을 로테이션 이벤트에 연동 (별도 타이머 없음) | "새 단어로 바뀌었다"는 알림이 상기 목적에 가장 자연스럽고, 주기 설정이 하나로 줄어듦. 수동 next/prev는 알림 제외 |
| 데이터는 읽기 전용 (앱이 파일을 수정하지 않음) | 사용자가 단어 파일의 단일 소유자. 동기화/충돌 문제 없음 |
