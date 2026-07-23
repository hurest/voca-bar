APP_NAME    := VocaBar
DERIVED     := .build/xcode
APP_BUNDLE  := build/$(APP_NAME).app

.PHONY: build run install clean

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

clean:
	rm -rf build $(DERIVED) $(APP_NAME).xcodeproj Generated
