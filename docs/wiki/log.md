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
