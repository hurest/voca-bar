# Log

append-only. 최신 항목이 아래에 온다. 형식: `## [YYYY-MM-DD] <동작> | <제목>`

## [2026-07-23] create | 위키 초기 구성
- 기술 스택(Swift+SwiftUI), 데이터(로컬 JSON), 표시 방식(단어만+클릭 시 뜻), 학습 방식(단순 로테이션) 결정 — 사용자 확정
- [product-spec.md](product-spec.md), [architecture.md](architecture.md), [data-format.md](data-format.md), [roadmap.md](roadmap.md) 작성
- karpathy의 LLM-maintained wiki 패턴 채택: index.md + log.md + 상호 링크, 운영 규칙은 CLAUDE.md에 정의

## [2026-07-23] decide | 위젯은 v1.1로
- 사용자가 데스크톱 위젯을 희망. WidgetKit 확장은 .appex 번들/서명이 필요해 SPM+Makefile 빌드로는 부담 → v1은 현 구조 유지, v1.1에서 XcodeGen 기반 Xcode 프로젝트로 전환하며 위젯 추가. [roadmap.md](roadmap.md) 참고

## [2026-07-23] create | v1 구현 완료
- [architecture.md](architecture.md)의 모듈 구조대로 구현: `Sources/VocaBar/` (Models/Services/Views), SPM + Makefile 빌드, `Support/Info.plist` (LSUIElement)
- F1–F6 전부 구현. `make build` 성공, 앱 실행 및 샘플 단어장 시딩(`~/Library/Application Support/VocaBar/words/`) 확인
- 세부 구현 결정: 메뉴바 표시는 최대 12자로 자름(F1), 알림 권한 요청은 첫 알림 스케줄러 시작 시점(F4), 설정 변경 시 타이머 즉시 재시작(F5)

## [2026-07-23] update | 위젯 v1 편입 + XcodeGen 전환
- 사용자 요청으로 위젯을 v1.1에서 v1로 이동. [product-spec.md](product-spec.md)에 F7 추가, [roadmap.md](roadmap.md) 갱신
- 빌드 체계를 SPM+Makefile → XcodeGen(`project.yml`)+xcodebuild로 전환 (`Package.swift` 삭제). 이유·서명 우회·/Applications 제약은 [architecture.md](architecture.md) 참고
- 소스 재배치: 공용 코드는 `Sources/Shared/`(Word, SharedStore), 위젯은 `Sources/VocaBarWidget/`
- 검증: `make install` 후 `pluginkit -m`에서 `dev.mark.vocabar.widget(0.2.0)` 등록 확인, App Group의 `current-word.json` 기록 확인

## [2026-07-23] update | App Group → 공유 파일 + 샌드박스 읽기 예외
- 증상: 위젯이 갤러리에 등록되고 추가는 되지만 "앱을 실행해주세요"만 표시 (현재 단어를 못 읽음)
- 원인: App Group은 프로비저닝 프로파일로 소유권을 검증하는데 ad-hoc 서명이라 샌드박스 위젯의 그룹 컨테이너 접근이 거부됨
- 해결: 앱이 `~/Library/Application Support/VocaBar/current-word.json`에 쓰고, 위젯은 `temporary-exception.files.home-relative-path.read-only` 엔타이틀먼트로 읽음. 정식 서명 도입 시 App Group으로 복귀 예정. [architecture.md](architecture.md) 갱신

## [2026-07-23] create | F8 단어팩 가져오기 (v0.3.0)
- 사용자 요청: 외부 단어팩을 JSON import 또는 URL 다운로드로 주입
- `WordPackImporter`(검증+저장) + `ImportView`(팝오버 화면) 추가, 팝오버는 word/settings/importer 화면 전환 구조로 변경
- 원칙 유지: 기존 파일은 덮어쓰지 않음(이름 충돌 시 접미사), 검증 실패 시 거부. [product-spec.md](product-spec.md) F8, [data-format.md](data-format.md) 갱신

## [2026-07-23] create | 번들 단어팩 추가 (숫자·날짜·시간) + 예문 가나 규칙
- `Resources/`에 숫자(25)·날짜(27)·시간(20) 단어팩 추가, 시딩이 번들 팩 전체를 복사하도록 확장 (`seedBundledPacksIfNeeded`)
- **사용자 결정**: 예문은 히라가나·가타카나로만 작성 (한자 금지, 띄어쓰기 사용). 기존 샘플 팩 예문도 가나로 전환. [data-format.md](data-format.md)에 규칙 기록
- 주의: 시딩은 빈 폴더일 때만 동작하므로, 기존 사용자에게 새 번들 팩이 자동 배포되지는 않음 (이번엔 수동 복사)

## [2026-07-23] update | 메뉴바 읽기 표시 + 단어팩 관리 (노출 토글·삭제)
- F1 변경(사용자 결정): 메뉴바에 `단어 (읽기)` 형식으로 읽기 병기, 설정 토글로 on/off (기본 켬)
- F5 확장: 설정에 단어팩 목록 추가 — 체크박스로 팩별 로테이션 포함 제어(UserDefaults `disabledPacks`), 삭제 버튼(확인 알림 후 파일 제거)
- 시딩을 빈 폴더 기준 → `didSeedBundledPacks` 1회성 플래그로 변경: 팩 전부 삭제 시 되살아나는 부작용 방지. 부수 효과로 기존 사용자도 플래그 미설정 상태면 새 번들 팩을 1회 받는다
- "읽기 전용" 원칙 완화: 내용 수정은 여전히 없음, 삭제만 명시적 요청으로 허용. [data-format.md](data-format.md) 갱신

## [2026-07-23] update | NSAlert가 팝오버 뒤에 깔리는 버그 수정
- 메뉴바 팝오버는 window level이 높아 기본 NSAlert(삭제 확인·가져오기 결과)가 뒤에 표시됨
- `NSAlert.runModalInFront()` 헬퍼 추가 (`window.level = .screenSaver`) — 팝오버 안에서 알림창을 띄울 때는 항상 이걸 쓸 것
- **정정**: 레벨 선설정은 효과 없음 — `runModal()`이 시작되며 창 레벨을 재설정한다. 시트로 교체 시도
- **최종 정정**: 시트도 실패 — 시트를 클릭하면 팝오버가 포커스를 잃고 닫히면서 시트까지 사라짐. **결론: 팝오버가 열려 있는 동안에는 창 기반 모달(NSAlert·시트)을 쓰지 말 것.** 삭제 확인은 팝오버 안 인라인 UI(행 아래 삭제/취소 버튼)로 구현. 가져오기 결과 알림은 파일 패널이 팝오버를 이미 닫은 뒤라 일반 앱 모달로 유지

## [2026-07-23] update | 알림을 로테이션 이벤트에 연동 (F4 변경)
- 사용자 결정: 별도 알림 타이머 대신 **단어가 자동 교체될 때** 알림 발송. 로테이션 간격(최소 1분)이 곧 알림 간격
- `RotationController.onAutoAdvance` 콜백 추가, NotificationScheduler는 타이머 제거하고 콜백에 연동. 수동 next/prev는 알림 제외
- 설정에서 알림 간격 항목 제거 ("단어 교체 시 알림" 토글만 유지). `notificationMinutes` 키는 더 이상 사용 안 함

## [2026-07-23] update | 알림 누적 설정 추가
- "알림 센터에 누적" 토글(기본 켬): 끄면 이전 알림을 지우고 고정 identifier로 교체 → 최신 단어 하나만 유지
- 배너 자동 사라짐 vs 계속 표시는 앱이 제어 불가(macOS 알림 스타일) → 설정에 시스템 설정 딥링크 버튼 추가 (`x-apple.systempreferences:com.apple.preference.notifications?id=dev.mark.vocabar`)
- 추가: 설정 화면이 `getNotificationSettings().alertStyle`을 읽어 현재 스타일(배너/지속)을 표시, 배너면 주황색 안내. 사용자가 시스템 설정에서 '지속'으로 변경해 해결 확인

## [2026-07-23] create | 위젯(medium) 다음 단어 버튼
- App Intents 버튼(`NextWordIntent`) → `next-request.txt` atomic write → 앱의 `WidgetCommandListener`(DispatchSource 디렉토리 감시)가 감지해 `rotation.next()` 실행
- 위젯 엔타이틀먼트를 read-only → read-write로 확대 (요청 파일 쓰기 때문)
- 교훈: 디렉토리 감시는 엔트리 변경만 잡음 — in-place 파일 수정은 이벤트가 안 남. 요청 파일은 반드시 atomic write로 쓸 것 (시뮬레이션 시 `echo >`로는 재현 안 됨)
- 검증: atomic write 시뮬레이션으로 즉시 단어 전환 확인

## [2026-07-23] create | 앱 아이콘 적용
- 사용자 제공 1024px 이미지를 `Assets/app-icon-source.png`로 보관, Apple 아이콘 그리드(824px 본체 + 투명 여백)로 정규화 후 `Resources/AppIcon.icns` 생성
- Info.plist `CFBundleIconFile: AppIcon` (project.yml), lsregister로 재등록

## [2026-07-23] create | make dmg 패키징
- `hdiutil`로 앱 + Applications 심볼릭 링크가 든 UDZO DMG 생성 (`build/VocaBar-<버전>.dmg`, 버전은 project.yml에서 파싱)
- ad-hoc 서명 한계(다른 Mac에서 quarantine 우회 필요)와 공개 배포 요건(Developer ID + 공증)을 [architecture.md](architecture.md)에 기록

## [2026-07-23] lint | 위키 정합성 점검
- 사용자 요청으로 전체 점검. 낡은 서술 수정: [index.md](index.md)의 페이지 요약(F1–F6, SPM 빌드, v1.1 위젯 → 현행화), [roadmap.md](roadmap.md) v1 목록(단어만 표시·주기 알림 → 읽기 병기·교체 시 알림으로 갱신), v1.3(아이콘·DMG) 추가
- product-spec / architecture / data-format / CLAUDE.md는 변경 시점마다 갱신되어 현행과 일치함을 확인
