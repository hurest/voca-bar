# Roadmap

관련: [product-spec.md](product-spec.md) · [architecture.md](architecture.md)

## v1 — 메뉴바 + 알림 + 위젯 (완료)

[product-spec.md](product-spec.md)의 F1–F7 전체:

- 메뉴바 단어 표시: `단어 (읽기)`, 읽기 표시는 설정 토글
- 클릭 시 팝오버 (읽기·뜻·예문, next/prev, 일시정지, 설정, 종료)
- 단순 로테이션 (기본 10분, 1–120분, 셔플 순환, 위치 복원)
- 알림: 단어 자동 교체 시 발송 (on/off, 알림 센터 누적 설정)
- 로컬 JSON 단어장 로드 + 번들 팩 시딩 + Reload
- 설정 (UserDefaults)
- WidgetKit 위젯 (small: 단어+읽기, medium: +뜻·예문·다음 버튼), 공유 파일로 앱과 동기화

빌드: XcodeGen + xcodebuild + ad-hoc 서명 ([architecture.md](architecture.md) 참고)

## v1.2 — 단어팩 가져오기·관리 (완료)

- F8: 파일 선택 또는 URL 다운로드로 외부 단어팩(JSON) 추가, 검증 후 데이터 폴더에 저장
- 설정에서 팩별 노출 체크박스·삭제, 번들 팩 3종(숫자·날짜·시간) 추가

## v1.3 — 폴리싱 (완료, v0.3.1)

- 앱 아이콘, `make dmg` 패키징

## v2 — 학습 심화

- SRS(간격 반복): 알아요/몰라요 피드백, 학습 이력은 단어 파일과 분리 저장 ([data-format.md](data-format.md)의 읽기 전용 원칙 유지)
- 로그인 시 자동 시작
- 단어 태그/레벨 필터
- 다른 언어 번들 단어장 (영어 등)
- TTS 발음 재생

## 미결정 (Open Questions)

- 알림 클릭 시 동작 (팝오버 열기? 무시?)
- 절전/화면잠금 중 로테이션 타이머 처리 정책 (v1은 단순 Timer, 오차 허용)
