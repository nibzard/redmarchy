#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PARTITIONS_FILE="$ROOT_DIR/config/partitions.json"

echo "=== Boot Image Packaging Scaffolding (Header v4, No init_boot) ==="
echo "Policy file: $PARTITIONS_FILE"
echo "Prerequisites before boot image assembly:"
echo "  1. Complete stock boot.img & vendor_boot.img inspection (header v4, cmdline, DTB)."
echo "  2. Build kernel Image + modules ('make kernel') and initramfs/rootfs ('make rootfs')."
echo "  3. Emit build/boot-dizi-test.img + SHA-256 manifest for 'make validate'."
echo "ERROR: Boot image builder is not configured yet (Milestone 1)." >&2
exit 1
