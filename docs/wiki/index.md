# VocaBar Wiki Index

macOS 메뉴바에 외국어 단어(v1: 일본어)를 표시하고, 주기적 알림으로 상기시켜주는 앱.
이 위키는 에이전트가 유지보수하는 살아있는 지식 베이스다. 운영 규칙은 [CLAUDE.md](../../CLAUDE.md)의 "Wiki 운영 규칙" 참고.

## 페이지 목록

### Spec
- [product-spec.md](product-spec.md) — 제품 목표, 기능 요구사항(F1–F8: 메뉴바·팝오버·로테이션·알림·설정·데이터·위젯·가져오기), UX 원칙, 비범위
- [data-format.md](data-format.md) — 단어 JSON 파일 스키마, 저장 위치, 번들 팩 작성 규칙(예문은 가나만), 언어 확장 원칙

### Engineering
- [architecture.md](architecture.md) — 기술 스택(SwiftUI MenuBarExtra + WidgetKit), 타겟/모듈 구조, XcodeGen 빌드·ad-hoc 서명·DMG 배포, 앱↔위젯 통신, 주요 기술 결정

### Planning
- [roadmap.md](roadmap.md) — 완료된 v1.x 범위와 v2(SRS 등) 계획

## 운영 파일
- [log.md](log.md) — 위키/프로젝트 변경의 append-only 기록
