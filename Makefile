SHELL := /usr/bin/env bash

ARM64_BUILDER_IMAGE ?= redmarchy-arm64-builder:latest
DRY_RUN ?= 1
APPLY ?= 0
STRICT ?= 0
IMAGE ?=
CONFIRM_HASH ?=
TARGET_PARTITION ?=
TARGET_SLOT ?=
EXPECTED_EFFECTS ?=
ROLLBACK_DOC ?= docs/recovery-plan.md

.PHONY: help doctor env-build inventory fetch-sources kernel rootfs image validate boot-test collect-logs hardware-test rollback

help:
	@echo "redmarchy — Redmi Pad Pro Wi-Fi (dizi) Android + Omarchy Dual Boot"
	@echo ""
	@echo "Targets:"
	@echo "  make doctor         Check macOS host tools and ARM64 container/VM runtime"
	@echo "  make env-build      Build reproducible ARM64 Linux build container (env/Dockerfile.arm64)"
	@echo "  make inventory      Read-only ADB hardware/firmware inventory -> private/inventory/"
	@echo "  make fetch-sources  Preview/clone upstream reference repos into sources/ (DRY_RUN=1 default)"
	@echo "  make kernel         Build dizi Linux kernel (scaffolding; Milestone 2+)"
	@echo "  make rootfs         Build Omarchy/Arch ARM64 rootfs (scaffolding; Milestone 2+)"
	@echo "  make image          Assemble header v4 boot image (scaffolding; Milestone 2+)"
	@echo "  make validate       Run syntax, JSON policy, device-ctl self-test, and Git safety checks"
	@echo "  make boot-test      RAM-only fastboot boot test (DRY_RUN=1 default)"
	@echo "  make collect-logs   Collect read-only dmesg, logcat, and pstore logs -> logs/"
	@echo "  make hardware-test  Preview/run P0 hardware verification checklist"
	@echo "  make rollback       Display stock HyperOS recovery & rollback checklist (DRY_RUN=1)"
	@echo ""
	@echo "Safety defaults: DRY_RUN=$(DRY_RUN) APPLY=$(APPLY)"

doctor:
	@STRICT="$(STRICT)" ./scripts/doctor.sh

env-build:
	docker build --platform linux/arm64 -t "$(ARM64_BUILDER_IMAGE)" -f env/Dockerfile.arm64 .

inventory:
	@./scripts/device-ctl.sh inventory

fetch-sources:
	@DRY_RUN="$(DRY_RUN)" ./scripts/fetch-sources.sh

kernel:
	@./scripts/build-kernel.sh

rootfs:
	@./scripts/build-rootfs.sh

image:
	@./scripts/build-image.sh

validate:
	@./scripts/validate.sh

boot-test:
	@DRY_RUN="$(DRY_RUN)" APPLY="$(APPLY)" IMAGE="$(IMAGE)" CONFIRM_HASH="$(CONFIRM_HASH)" ./scripts/device-ctl.sh boot-test

collect-logs:
	@./scripts/device-ctl.sh collect-logs

hardware-test:
	@DRY_RUN="$(DRY_RUN)" ./scripts/hardware-test.sh

rollback:
	@DRY_RUN="$(DRY_RUN)" ROLLBACK_DOC="$(ROLLBACK_DOC)" ./scripts/device-ctl.sh rollback
