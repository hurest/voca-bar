APP_NAME    := VocaBar
DERIVED     := .build/xcode
APP_BUNDLE  := build/$(APP_NAME).app
VERSION     := $(shell awk '/CFBundleShortVersionString/{gsub(/"/,"",$$2); print $$2; exit}' project.yml)
DMG         := build/$(APP_NAME)-$(VERSION).dmg

.PHONY: build run install dmg clean

# 개발자 계정 없이 로컬 실행: 빌드는 서명 없이(CODE_SIGNING_ALLOWED=NO) 하고,
# App Group 엔타이틀먼트를 포함해 ad-hoc 서명을 직접 한다 (안쪽 appex부터).
build:
	xcodegen generate
	xcodebuild -project $(APP_NAME).xcodeproj -scheme $(APP_NAME) \
		-configuration Release -derivedDataPath $(DERIVED) \
		CODE_SIGNING_ALLOWED=NO build
	rm -rf $(APP_BUNDLE)
	mkdir -p build
	cp -R $(DERIVED)/Build/Products/Release/$(APP_NAME).app $(APP_BUNDLE)
	codesign --force --sign - \
		--entitlements Generated/$(APP_NAME)Widget.entitlements \
		$(APP_BUNDLE)/Contents/PlugIns/$(APP_NAME)Widget.appex
	codesign --force --sign - $(APP_BUNDLE)

# 빠른 실행 (단, 위젯은 /Applications 밖에서는 시스템에 등록되지 않음)
run: build
	open $(APP_BUNDLE)

# 위젯 갤러리 노출까지 필요하면 install 사용
install: build
	-pkill -f /Applications/$(APP_NAME).app
	rm -rf /Applications/$(APP_NAME).app
	cp -R $(APP_BUNDLE) /Applications/$(APP_NAME).app
	open /Applications/$(APP_NAME).app

# 배포용 DMG (앱 + Applications 바로가기).
# 주의: ad-hoc 서명이라 다른 Mac에서는 quarantine 해제 필요 (architecture.md 참고)
dmg: build
	rm -rf build/dmg-staging $(DMG)
	mkdir -p build/dmg-staging
	cp -R $(APP_BUNDLE) build/dmg-staging/$(APP_NAME).app
	ln -s /Applications build/dmg-staging/Applications
	hdiutil create -volname $(APP_NAME) -srcfolder build/dmg-staging \
		-ov -format UDZO $(DMG)
	rm -rf build/dmg-staging
	@echo "created: $(DMG)"

clean:
	rm -rf build $(DERIVED) $(APP_NAME).xcodeproj Generated
