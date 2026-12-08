#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

echo "=== Validating repository configuration and safety guardrails ==="

# 1. Shell syntax check
for script in "$ROOT_DIR"/scripts/*.sh; do
  bash -n "$script"
done
echo "  [OK] Shell syntax check passed (scripts/*.sh)"

# 2. JSON policy validation
python3 - "$ROOT_DIR/config/partitions.json" "$ROOT_DIR/config/sources.json" <<'PY'
import json, sys

with open(sys.argv[1], "r", encoding="utf-8") as fh:
    p = json.load(fh)
for key in ("device", "boot_image_header_version", "has_init_boot", "virtual_ab", "denied_partitions", "persistent_write_allowed_partitions", "required_approval_fields"):
    assert key in p, f"partitions.json missing key: {key}"
assert p["device"] == "dizi", "partitions.json device must be dizi"
assert p["has_init_boot"] is False, "dizi has no separate init_boot partition"
assert "super" in p["denied_partitions"] and "userdata" in p["denied_partitions"]

with open(sys.argv[2], "r", encoding="utf-8") as fh:
    s = json.load(fh)
assert isinstance(s.get("repositories"), list) and len(s["repositories"]) > 0, "sources.json repositories empty"
PY
echo "  [OK] JSON policy & sources validation passed"

# 3. Hardware controller self-test
"$ROOT_DIR/scripts/device-ctl.sh" --self-test

# 4. Ensure no private/build artifacts are tracked or staged in Git
if git -C "$ROOT_DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  forbidden="$(git -C "$ROOT_DIR" ls-files | grep -E '^(private|backups|firmware|blobs|credentials|logs|\.locks|build|sources)/|\.(img|key|pem)$|^\.env' || true)"
  if [ -n "$forbidden" ]; then
    echo "ERROR: Forbidden private/build files tracked in Git:" >&2
    echo "$forbidden" >&2
    exit 1
  fi
  echo "  [OK] Git tracked-file safety check passed"
else
  echo "  [INFO] Git repository not initialized yet; skipped tracked-file check"
fi

# 5. If built boot images exist, require SHA-256 manifest
if [ -d "$ROOT_DIR/build" ]; then
  if find "$ROOT_DIR/build" -maxdepth 2 -name '*.img' | grep -q .; then
    [ -f "$ROOT_DIR/build/SHA256SUMS" ] || {
      echo "ERROR: Built .img found in build/ without build/SHA256SUMS" >&2
      exit 1
    }
    echo "  [OK] build/SHA256SUMS present"
  fi
fi

echo "Validation PASSED."
