# ==== CONFIGURATION ====

# Версия Flutter — единственный источник .fvmrc
FLUTTER_VERSION := $(shell sed -n 's/.*"flutter": *"\([^"]*\)".*/\1/p' .fvmrc)

# Настройки для генерации Keystore
KEY_STORE_PASS ?= _
KEY_ALIAS_PASS ?= _
KEY_ALIAS ?= upload
KEYSTORE_PATH ?= keystore.jks
KEY_PROPERTIES_PATH ?= android/key.properties

# ==== НОВЫЙ ПРОЕКТ ИЗ ШАБЛОНА ====

# Пример:
#   make rename NAME=my_app BUNDLE_ID=com.company.myapp APP_NAME="My App" DOMAIN=myapp.com
.PHONY: rename
rename:
	@if [ -z "$(NAME)" ] || [ -z "$(BUNDLE_ID)" ] || [ -z "$(APP_NAME)" ]; then \
		echo "Использование: make rename NAME=my_app BUNDLE_ID=com.company.myapp APP_NAME=\"My App\" [DOMAIN=myapp.com]"; \
		exit 1; \
	fi
	dart run tool/rename.dart --name $(NAME) --bundle-id $(BUNDLE_ID) --app-name "$(APP_NAME)" $(if $(DOMAIN),--domain $(DOMAIN))
	flutter pub get
	cd packages/client_api && dart pub get
	flutter gen-l10n
	$(MAKE) runner
	# Импорты отсортированы под старое имя пакета: package:<новое>/ встаёт в алфавите на другое место
	dart fix --apply --code=directives_ordering .
	$(MAKE) format

# ==== DEVELOPMENT ====

.PHONY: run
run:
	flutter run --flavor development --dart-define-from-file=config/development.json

# ==== CHECKS ====
# `make check` — то, что должно быть зелёным перед коммитом (и что гоняет CI).

# Все Dart-файлы под git, включая новые неотслеживаемые; сгенерированные исключены .gitignore.
# Удалённые, но ещё не закоммиченные файлы git продолжает перечислять — их отсеиваем.
DART_FILES = git ls-files --cached --others --exclude-standard -- '*.dart' | \
	while IFS= read -r f; do [ -f "$$f" ] && printf '%s\n' "$$f"; done

.PHONY: format
format:
	$(DART_FILES) | xargs dart format

.PHONY: format-check
format-check:
	$(DART_FILES) | xargs dart format --output=none --set-exit-if-changed

.PHONY: analyze
analyze:
	dart run tool/analyze.dart

# CLI из bloc_tools ставится глобально: dart pub global activate bloc_tools
.PHONY: bloc-lint
bloc-lint:
	@command -v bloc >/dev/null 2>&1 || { \
		echo "Не найден bloc CLI: dart pub global activate bloc_tools и добавить ~/.pub-cache/bin в PATH"; \
		exit 1; \
	}
	bloc lint .

.PHONY: lint
lint: format-check analyze bloc-lint

# Случайный порядок ловит тесты, зависящие друг от друга; seed печатается в выводе,
# повторить порядок: flutter test --test-randomize-ordering-seed <seed>.
# Доп. флаги: make test TEST_ARGS=--coverage
TEST_ARGS ?=

.PHONY: test
test:
	flutter test --test-randomize-ordering-seed random $(TEST_ARGS)

.PHONY: check
check: lint test

# ==== PRODUCTION ====

.PHONY: run-release
run-release:
	flutter run --flavor production --dart-define-from-file=config/production.json --release

.PHONY: build-apk
build-apk:
	flutter build apk --flavor production --dart-define-from-file=config/production.json --release

.PHONY: build-android
build-android:
	flutter build appbundle --target-platform android-arm,android-arm64,android-x64 --flavor production --dart-define-from-file=config/production.json

.PHONY: build-ios
build-ios:
	flutter build ipa --flavor production --dart-define-from-file=config/production.json

# ==== SHOREBIRD RELEASE ====

.PHONY: shorebird-ios
shorebird-ios:
	shorebird release ios --flutter-version $(FLUTTER_VERSION) --flavor production -- --dart-define-from-file=config/production.json

.PHONY: shorebird-android
shorebird-android:
	shorebird release android --flutter-version $(FLUTTER_VERSION) --flavor production -- --dart-define-from-file=config/production.json

# ==== ANDROID SETUP ====

.PHONY: generate-keystore
generate-keystore:
	@echo "Generating keystore at $(KEYSTORE_PATH)..."
	@if [ -f $(KEYSTORE_PATH) ]; then \
		echo "⚠️  Keystore already exists! Skipping generation to prevent overwrite."; \
	else \
		keytool -genkey -v -keystore android/app/$(KEYSTORE_PATH) \
		-keyalg RSA -keysize 2048 -validity 10000 \
		-alias $(KEY_ALIAS) -storepass $(KEY_STORE_PASS) -keypass $(KEY_ALIAS_PASS) \
		-dname "CN=Android Release,O=Example,C=RU"; \
		echo "✅ Keystore created."; \
	fi

.PHONY: generate-key-properties
generate-key-properties:
	@echo "Generating $(KEY_PROPERTIES_PATH)..."
	@echo "storePassword=$(KEY_STORE_PASS)" > $(KEY_PROPERTIES_PATH)
	@echo "keyPassword=$(KEY_ALIAS_PASS)" >> $(KEY_PROPERTIES_PATH)
	@echo "keyAlias=$(KEY_ALIAS)" >> $(KEY_PROPERTIES_PATH)
	@echo "storeFile=$(KEYSTORE_PATH)" >> $(KEY_PROPERTIES_PATH)
	@echo "✅ key.properties created."

.PHONY: setup-android
setup-android: generate-keystore generate-key-properties

# ==== COMMON UTILS ====

.PHONY: clean
clean:
	flutter clean
	rm -rf ios/Pods ios/Podfile.lock pubspec.lock
	flutter pub get
	cd ios && pod install --repo-update && cd ..

# Сначала client_api: его DTO не хранятся в git, а приложение от них зависит (как в CI)
.PHONY: runner
runner:
	cd packages/client_api && dart run build_runner build -d
	dart run build_runner build -d

.PHONY: watch-runner
watch-runner:
	dart run build_runner watch -d

.PHONY: splash
splash:
	dart run flutter_native_splash:create

.PHONY: splash-remove
splash-remove:
	dart run flutter_native_splash:remove

.PHONY: fix
fix:
	dart fix --apply

