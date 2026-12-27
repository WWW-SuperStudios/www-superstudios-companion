APP = .build/Interfusion Companion.app
CONTENTS = $(APP)/Contents
BIN = .build/release/InterfusionCompanion

.PHONY: app
app:
	swift build -c release
	mkdir -p "$(CONTENTS)/MacOS" "$(CONTENTS)/Resources"
	install -m 755 "$(BIN)" "$(CONTENTS)/MacOS/InterfusionCompanion"
	strip -S "$(CONTENTS)/MacOS/InterfusionCompanion"
	install -m 644 Bundle/Info.plist "$(CONTENTS)/Info.plist"
	install -m 644 LICENSE "$(CONTENTS)/Resources/LICENSE"
	Bundle/icon.sh "$(BIN)" "$(CONTENTS)/Resources/Companion.icns"
	codesign --force --sign - --options runtime --entitlements Bundle/Companion.entitlements "$(APP)"
	codesign --verify --strict --verbose=2 "$(APP)"
