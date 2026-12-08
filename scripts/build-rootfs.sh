#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

echo "=== Rootfs Build Scaffolding (Omarchy / Arch Linux ARM64) ==="
echo "Workspace: $ROOT_DIR"
echo "Prerequisites before rootfs construction:"
echo "  1. Verify ARM64 Linux build container via 'make env-build'."
echo "  2. Complete Milestone 1.8 external microSD/USB rootfs initramfs design."
echo "  3. Configure Arch Linux ARM / Omarchy package manifest for AArch64."
echo "ERROR: Rootfs build pipeline is not configured yet (Milestone 1)." >&2
exit 1
