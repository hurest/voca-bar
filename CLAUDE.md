# VocaBar

macOS 메뉴바에 외국어 단어(v1: 일본어)를 표시하고 주기적 알림으로 상기시켜주는 네이티브 앱.
스펙과 설계는 코드가 아니라 **위키가 진실의 원천**이다: [docs/wiki/index.md](docs/wiki/index.md)

## 빌드 & 실행

```bash
make build     # xcodegen generate + xcodebuild + ad-hoc 서명
make run       # build 후 로컬 build/VocaBar.app 실행 (위젯 등록 안 됨)
make install   # /Applications에 설치 후 실행 — 위젯 확인은 이걸로
make dmg       # 배포용 DMG 생성 (build/VocaBar-<버전>.dmg)
make clean
```

- Swift 5.9+ / SwiftUI `MenuBarExtra` + WidgetKit, macOS 14+
- `.xcodeproj`는 XcodeGen 생성물이라 커밋하지 않는다 — 타겟/설정 변경은 `project.yml`에서
- 서명 없이 빌드 후 Makefile에서 ad-hoc 서명한다. 앱↔위젯 공유는 App Group이 아니라 공유 파일 + 샌드박스 읽기 예외를 쓴다 — ad-hoc 서명에서는 App Group이 동작하지 않기 때문 (자세한 이유는 architecture.md)
- 위젯은 앱이 /Applications에 있어야 위젯 갤러리에 등록된다 → `make install`

## 코드 구조

`Sources/` 아래 VocaBar(앱) / VocaBarWidget(위젯) / Shared(공용) 타겟으로 구분. 상세는 [docs/wiki/architecture.md](docs/wiki/architecture.md).

## Wiki 운영 규칙 (schema)

`docs/wiki/`는 에이전트가 유지보수하는 살아있는 지식 베이스다 (LLM-maintained wiki 패턴). 사람은 방향을 정하고, 에이전트가 문서화·상호 링크·정리를 전담한다.

### 구조

- `index.md` — 전 페이지 카탈로그. 페이지당 한 줄 요약, 카테고리(Spec / Engineering / Planning)로 분류
- `log.md` — append-only 변경 기록. 형식: `## [YYYY-MM-DD] <동작> | <제목>`, 동작은 `create` / `update` / `decide` / `lint` 중 하나
- 페이지 파일명은 kebab-case (`product-spec.md`), 각 페이지 상단에 `관련:` 링크 줄을 둔다

### 운영 (ingest / query / lint)

1. **ingest** — 기능 추가, 설계 변경, 사용자와의 새 결정이 있을 때마다:
   - 관련 위키 페이지를 갱신한다 (스펙 변경 → product-spec.md, 기술 결정 → architecture.md, …)
   - 새 주제면 페이지를 만들고 index.md에 등록한다
   - log.md에 한 항목을 append 한다 (무엇을, 왜)
2. **query** — 작업 시작 전 index.md에서 관련 페이지를 찾아 읽는다. 코드와 위키가 다르면 위키를 코드에 맞추지 말고 **어느 쪽이 맞는지 확인 후 둘 다 정합하게** 만든다
3. **lint** — 주기적으로(또는 요청 시): 모순된 서술, 코드와 어긋난 스펙, 깨진 링크, index.md 누락 페이지를 찾아 고치고 log.md에 `lint` 항목을 남긴다

### 원칙

- 구현이 스펙과 달라지는 변경을 했다면, 같은 커밋/작업 안에서 위키도 갱신한다
- 결정(왜 이렇게 했는지)은 코드 주석이 아니라 위키에 남긴다
- log.md는 절대 수정하지 않는다 — 추가만 한다
