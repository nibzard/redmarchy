#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DOCKERFILE="$ROOT_DIR/env/Dockerfile.arm64"
IMAGE_TAG="${ARM64_BUILDER_IMAGE:-redmarchy-arm64-builder:latest}"

[ -f "$DOCKERFILE" ] || { echo "ERROR: Missing $DOCKERFILE" >&2; exit 1; }
command -v docker >/dev/null 2>&1 || {
  echo "ERROR: 'docker' not found. Start OrbStack/Docker or use an ARM64 Linux VM." >&2
  exit 1
}

echo "=== Kernel Build Scaffolding (dizi / SM7435) ==="
echo "Builder image: $IMAGE_TAG ($DOCKERFILE)"
echo "Prerequisites before kernel compilation:"
echo "  1. Complete 'make inventory' to confirm stock Linux 5.10 GKI version & config."
echo "  2. Inspect stock boot.img and vendor_boot.img (Milestone 1.5-1.6)."
echo "  3. Clone reference kernel/bringup sources with 'DRY_RUN=0 make fetch-sources'."
echo "ERROR: Kernel source tree and defconfig are not configured yet (Milestone 1)." >&2
exit 1
