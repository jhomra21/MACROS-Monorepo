PROJECT := cal-macro-tracker.xcodeproj
SCHEME := cal-macro-tracker
DESTINATION := generic/platform=iOS Simulator
QUALITY_DIR := tools/quality
OXLINT := tools/oxlint/node_modules/oxlint/bin/oxlint

.PHONY: quality quality-build quality-format-check format quality-dead quality-dup quality-debt quality-deps quality-n1 quality-secrets quality-storekit quality-purchases lint-js

quality: quality-build quality-format-check quality-dead quality-dup quality-debt quality-deps quality-n1 quality-secrets quality-storekit

quality-purchases:
	sh "$(QUALITY_DIR)/storekit_product_loading.sh" "cal-macro-tracker"

quality-build: quality-purchases
	xcodebuild -project "$(PROJECT)" -scheme "$(SCHEME)" -configuration Debug -destination '$(DESTINATION)' build

quality-format-check:
	sh "$(QUALITY_DIR)/run_swift_format.sh" --config ".swift-format" --mode lint --target "cal-macro-tracker"

format:
	sh "$(QUALITY_DIR)/run_swift_format.sh" --config ".swift-format" --mode format --target "cal-macro-tracker"

quality-dead:
	sh "$(QUALITY_DIR)/run_periphery.sh" --config ".periphery.yml" --destination "$(DESTINATION)"

quality-dup:
	sh "$(QUALITY_DIR)/duplicate_blocks.sh" --root "cal-macro-tracker" --min-lines 12

quality-debt:
	sh "$(QUALITY_DIR)/tech_debt.sh" --root "cal-macro-tracker" --max-lines 300 --max-function-lines 80

quality-deps:
	sh "$(QUALITY_DIR)/dependency_inventory.sh" --project "$(PROJECT)/project.pbxproj"

quality-n1:
	sh "$(QUALITY_DIR)/nplusone_smoke.sh" --root "cal-macro-tracker"

quality-secrets:
	sh "$(QUALITY_DIR)/test_validate_example_env_secrets.sh"
	sh "$(QUALITY_DIR)/validate_example_env_secrets.sh" --root "."

quality-storekit: config/apple/MACROSPro.storekit
	python3 "$(QUALITY_DIR)/validate_storekit_config.py"

lint-js:
	bun "$(OXLINT)" --config .oxlintrc.json

.PHONY: release-check
# Run before every "release: prepare" commit: the marketing version needs a What's New card or a silent mark.
release-check:
	cd tools/release && python3 -m unittest test_whats_new_check test_submission_check
	python3 tools/release/whats_new_check.py

.PHONY: submission-check
# Required before any App Review submission; see docs/plans/active/testflight-release-tracker.md.
submission-check: release-check
	python3 tools/release/submission_check.py --build "$(BUILD)" --commit "$(COMMIT)" $(if $(SCREENSHOT),--screenshot "$(SCREENSHOT)") $(if $(PRICES_UNCHANGED),--prices-unchanged)

.PHONY: qa-network
qa-network:
	cd tools/runtime-qa && bun run check && bun run test
	cd convex-backend && bun run test:integration
