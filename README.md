# voca-bar

macOS 메뉴바에 외국어 단어(현재: 일본어)를 표시하고, 주기적인 알림으로 상기시켜주는 앱.

메뉴바에는 단어만 보이고, 클릭하면 읽기·뜻·예문이 팝오버로 나타난다 (active recall).
데스크톱 위젯(small/medium)으로도 현재 단어를 볼 수 있다.

## 실행

```bash
make install   # 빌드 후 /Applications에 설치·실행 (위젯 포함)
make run       # 로컬 빌드 실행 (위젯 갤러리 등록은 안 됨)
```

요구사항: macOS 14+, Xcode, XcodeGen(`brew install xcodegen`)

## 단어장

`~/Library/Application Support/VocaBar/words/*.json` 의 JSON 파일을 모두 읽는다.
첫 실행 시 샘플 단어장이 자동으로 복사된다. 포맷은 [docs/wiki/data-format.md](docs/wiki/data-format.md) 참고.

## 문서

스펙·설계·로드맵은 [docs/wiki](docs/wiki/index.md)에서 관리한다 (에이전트가 유지보수하는 위키 — 규칙은 [CLAUDE.md](CLAUDE.md) 참고).
