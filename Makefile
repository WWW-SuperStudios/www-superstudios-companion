APP = .build/WWW SuperStudios Companion.app
CONTENTS = $(APP)/Contents
BIN = .build/release/SuperStudiosCompanion

.PHONY: app
app:
	swift build -c release
	mkdir -p "$(CONTENTS)/MacOS" "$(CONTENTS)/Resources"
	install -m 755 "$(BIN)" "$(CONTENTS)/MacOS/SuperStudiosCompanion"
	strip -S "$(CONTENTS)/MacOS/SuperStudiosCompanion"
	install -m 644 Bundle/Info.plist "$(CONTENTS)/Info.plist"
	install -m 644 LICENSE "$(CONTENTS)/Resources/LICENSE"
	Bundle/icon.sh "$(BIN)" "$(CONTENTS)/Resources/Companion.icns"
	codesign --force --sign - --options runtime --entitlements Bundle/Companion.entitlements "$(APP)"
	codesign --verify --strict --verbose=2 "$(APP)"
