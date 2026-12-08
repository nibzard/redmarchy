#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PARTITIONS_FILE="${PARTITIONS_FILE:-$ROOT_DIR/config/partitions.json}"
LOCK_DIR="$ROOT_DIR/.locks/device.lock"
LOCK_ACQUIRED=0

DRY_RUN="${DRY_RUN:-1}"
APPLY="${APPLY:-0}"
IMAGE="${IMAGE:-}"
CONFIRM_HASH="${CONFIRM_HASH:-}"
TARGET_PARTITION="${TARGET_PARTITION:-}"
TARGET_SLOT="${TARGET_SLOT:-}"
EXPECTED_EFFECTS="${EXPECTED_EFFECTS:-}"
ROLLBACK_DOC="${ROLLBACK_DOC:-$ROOT_DIR/docs/recovery-plan.md}"

usage() {
  cat <<'EOF'
Usage: scripts/device-ctl.sh <command> [options]

Single hardware controller for Redmi Pad Pro (dizi) ADB/Fastboot access.
Acquires .locks/device.lock to prevent concurrent access across agents.

Commands:
  inventory      Read-only ADB hardware & firmware inventory -> private/inventory/<ts>/
  boot-test      RAM-only fastboot boot (DRY_RUN=1 by default; requires IMAGE & CONFIRM_HASH)
  flash          Guarded persistent write (blocked in Milestone 1; enforces config/partitions.json)
  collect-logs   Read-only dmesg, logcat, and pstore capture -> logs/<ts>/
  rollback       Display recovery checklist & dry-run slot/stock recovery steps
  --self-test    Run non-destructive controller self-tests without a tablet connected
EOF
}

die() {
  echo "ERROR: $*" >&2
  exit 1
}

release_lock() {
  if [ "$LOCK_ACQUIRED" -eq 1 ] && [ -d "$LOCK_DIR" ]; then
    rm -rf "$LOCK_DIR"
    LOCK_ACQUIRED=0
  fi
}

trap release_lock EXIT INT TERM

acquire_lock() {
  local owner="${DEVICE_CTL_OWNER:-${USER:-agent}}"
  local now
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  mkdir -p "$(dirname "$LOCK_DIR")"

  if mkdir "$LOCK_DIR" 2>/dev/null; then
    printf "pid=%s\nowner=%s\ntime=%s\n" "$$" "$owner" "$now" > "$LOCK_DIR/meta"
    LOCK_ACQUIRED=1
    return 0
  fi

  if [ -f "$LOCK_DIR/meta" ]; then
    local existing_pid
    existing_pid="$(awk -F= '/^pid=/{print $2}' "$LOCK_DIR/meta" 2>/dev/null || true)"
    if [ -n "$existing_pid" ] && ! kill -0 "$existing_pid" 2>/dev/null; then
      echo "WARN: Removing stale hardware lock from dead PID $existing_pid" >&2
      rm -rf "$LOCK_DIR"
      if mkdir "$LOCK_DIR" 2>/dev/null; then
        printf "pid=%s\nowner=%s\ntime=%s\n" "$$" "$owner" "$now" > "$LOCK_DIR/meta"
        LOCK_ACQUIRED=1
        return 0
      fi
    fi
    die "Hardware controller busy ($LOCK_DIR held by: $(tr '\n' ' ' < "$LOCK_DIR/meta"))"
  fi

  die "Hardware controller busy ($LOCK_DIR already exists)"
}

compute_sha256() {
  local file="$1"
  if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$file" | awk '{print $1}'
  elif command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$file" | awk '{print $1}'
  else
    python3 -c 'import hashlib,sys; h=hashlib.sha256(); f=open(sys.argv[1],"rb"); [h.update(c) for c in iter(lambda:f.read(65536),b"")]; print(h.hexdigest())' "$file"
  fi
}

json_contains_partition() {
  local field="$1"
  local target="$2"
  python3 - "$PARTITIONS_FILE" "$field" "$target" <<'PY'
import json, sys
path, field, target = sys.argv[1], sys.argv[2], sys.argv[3]
with open(path, "r", encoding="utf-8") as fh:
    data = json.load(fh)
items = data.get(field, [])
sys.exit(0 if target in items else 1)
PY
}

require_cmd() {
  local cmd="$1"
  command -v "$cmd" >/dev/null 2>&1 || die "'$cmd' not found in PATH. Run 'make doctor' for install instructions."
}

require_single_adb_device() {
  require_cmd adb
  local count
  count="$(adb devices | awk 'NR>1 && $2=="device" {c++} END {print c+0}')"
  if [ "$count" -eq 0 ]; then
    die "No authorized ADB device detected. Enable USB debugging and connect the tablet."
  elif [ "$count" -gt 1 ]; then
    die "Multiple ADB devices detected ($count). Connect only the target tablet."
  fi
}

require_single_fastboot_device() {
  require_cmd fastboot
  local count
  count="$(fastboot devices | awk 'NF>=2 {c++} END {print c+0}')"
  if [ "$count" -eq 0 ]; then
    die "No Fastboot device detected. Boot the tablet into fastboot mode first."
  elif [ "$count" -gt 1 ]; then
    die "Multiple Fastboot devices detected ($count). Connect only the target tablet."
  fi
}

verify_image_and_hash() {
  [ -n "$IMAGE" ] || die "IMAGE=<path> is required."
  [ -f "$IMAGE" ] || die "Image file not found: $IMAGE"
  [ -n "$CONFIRM_HASH" ] || die "CONFIRM_HASH=<sha256> is required."

  local actual_hash
  actual_hash="$(compute_sha256 "$IMAGE")"
  if [ "$actual_hash" != "$CONFIRM_HASH" ]; then
    die "SHA-256 mismatch for $IMAGE: expected $CONFIRM_HASH, got $actual_hash"
  fi
}

cmd_inventory() {
  acquire_lock
  require_single_adb_device

  local ts out_dir
  ts="$(date -u +%Y%m%dT%H%M%SZ)"
  out_dir="$ROOT_DIR/private/inventory/$ts"
  mkdir -p "$out_dir"

  echo "Collecting read-only device inventory into $out_dir ..."
  {
    echo "# Inventory timestamp (UTC): $ts"
    echo "ro.product.device=$(adb shell getprop ro.product.device | tr -d '\r')"
    echo "ro.product.model=$(adb shell getprop ro.product.model | tr -d '\r')"
    echo "ro.build.fingerprint=$(adb shell getprop ro.build.fingerprint | tr -d '\r')"
    echo "ro.build.version.release=$(adb shell getprop ro.build.version.release | tr -d '\r')"
    echo "ro.build.version.incremental=$(adb shell getprop ro.build.version.incremental | tr -d '\r')"
    echo "ro.miui.ui.version.name=$(adb shell getprop ro.miui.ui.version.name | tr -d '\r')"
    echo "ro.virtual_ab.enabled=$(adb shell getprop ro.virtual_ab.enabled | tr -d '\r')"
    echo "ro.boot.slot_suffix=$(adb shell getprop ro.boot.slot_suffix | tr -d '\r')"
    echo "ro.boot.vbmeta.device_state=$(adb shell getprop ro.boot.vbmeta.device_state | tr -d '\r')"
    echo "ro.boot.flash.locked=$(adb shell getprop ro.boot.flash.locked | tr -d '\r')"
  } > "$out_dir/summary.txt"

  adb shell uname -a > "$out_dir/uname.txt"
  adb shell cat /proc/cmdline > "$out_dir/cmdline.txt"
  adb shell cat /proc/partitions > "$out_dir/partitions.txt"
  adb shell "ls -la /dev/block/by-name 2>/dev/null || ls -la /dev/block/bootdevice/by-name 2>/dev/null || true" > "$out_dir/by-name.txt"
  adb shell "cat /proc/bus/input/devices 2>/dev/null || true" > "$out_dir/input-devices.txt"
  adb shell "lsmod 2>/dev/null || true" > "$out_dir/lsmod.txt"
  adb shell "ls -la /sys/class/drm /sys/fs/pstore 2>/dev/null || true" > "$out_dir/drm-pstore.txt"

  cat "$out_dir/summary.txt"
  echo "Inventory saved to $out_dir (gitignored)."
}

cmd_boot_test() {
  verify_image_and_hash

  if [ "$DRY_RUN" != "0" ] || [ "$APPLY" != "1" ]; then
    cat <<EOF
[DRY-RUN] boot-test (non-persistent RAM boot only)
  IMAGE:        $IMAGE
  SHA-256:      $CONFIRM_HASH (verified)
  Command:      fastboot boot "$IMAGE"
  Persistent:   NO (zero flash writes)

To execute on a connected unlocked tablet in fastboot mode:
  DRY_RUN=0 APPLY=1 IMAGE="$IMAGE" CONFIRM_HASH="$CONFIRM_HASH" $0 boot-test
EOF
    return 0
  fi

  acquire_lock
  require_single_fastboot_device
  echo "Executing RAM-only boot test: fastboot boot $IMAGE"
  fastboot boot "$IMAGE"
}

cmd_flash() {
  [ -n "$TARGET_PARTITION" ] || die "TARGET_PARTITION=<name> is required."
  [ -f "$PARTITIONS_FILE" ] || die "Partition policy file missing: $PARTITIONS_FILE"

  if json_contains_partition "denied_partitions" "$TARGET_PARTITION"; then
    die "POLICY BLOCK: Partition '$TARGET_PARTITION' is permanently denied in $PARTITIONS_FILE."
  fi

  if ! json_contains_partition "persistent_write_allowed_partitions" "$TARGET_PARTITION"; then
    die "POLICY BLOCK: Partition '$TARGET_PARTITION' is not in persistent_write_allowed_partitions ($PARTITIONS_FILE). Persistent flashing is disabled during Milestone 1."
  fi

  verify_image_and_hash
  [ -n "$TARGET_SLOT" ] || die "TARGET_SLOT=<_a|_b|none> is required for persistent writes."
  [ -n "$EXPECTED_EFFECTS" ] || die "EXPECTED_EFFECTS=<description> is required for persistent writes."
  [ -f "$ROLLBACK_DOC" ] || die "ROLLBACK_DOC not found: $ROLLBACK_DOC"

  if [ "$DRY_RUN" != "0" ] || [ "$APPLY" != "1" ]; then
    cat <<EOF
[DRY-RUN] flash
  IMAGE:            $IMAGE
  SHA-256:          $CONFIRM_HASH (verified)
  TARGET_PARTITION: $TARGET_PARTITION
  TARGET_SLOT:      $TARGET_SLOT
  EXPECTED_EFFECTS: $EXPECTED_EFFECTS
  ROLLBACK_DOC:     $ROLLBACK_DOC

To apply after explicit owner approval:
  DRY_RUN=0 APPLY=1 IMAGE="$IMAGE" CONFIRM_HASH="$CONFIRM_HASH" \\
  TARGET_PARTITION="$TARGET_PARTITION" TARGET_SLOT="$TARGET_SLOT" \\
  EXPECTED_EFFECTS="$EXPECTED_EFFECTS" ROLLBACK_DOC="$ROLLBACK_DOC" $0 flash
EOF
    return 0
  fi

  acquire_lock
  require_single_fastboot_device
  echo "Flashing $TARGET_PARTITION with verified image $IMAGE ..."
  fastboot flash "$TARGET_PARTITION" "$IMAGE"
}

cmd_collect_logs() {
  acquire_lock
  require_single_adb_device

  local ts out_dir
  ts="$(date -u +%Y%m%dT%H%M%SZ)"
  out_dir="$ROOT_DIR/logs/$ts"
  mkdir -p "$out_dir"

  echo "Collecting read-only device logs into $out_dir ..."
  adb shell "dmesg 2>/dev/null || true" > "$out_dir/dmesg.txt"
  adb logcat -d > "$out_dir/logcat.txt" || true
  adb shell "ls -la /sys/fs/pstore 2>/dev/null || true" > "$out_dir/pstore-list.txt"
  adb shell "head -n 200 /sys/fs/pstore/* 2>/dev/null || true" > "$out_dir/pstore-head.txt"
  echo "Logs saved to $out_dir (gitignored)."
}

cmd_rollback() {
  cat <<EOF
[DRY-RUN] Rollback checklist (no destructive actions executed)
Recovery plan: $ROLLBACK_DOC

1. If stuck after a RAM-only 'fastboot boot':
   - Hold Power for 10-15 seconds; stock HyperOS boots untouched.
2. If in Fastboot after a later slot/partition change:
   - Verify active slot: fastboot getvar current-slot
   - Restore HyperOS slot / verified stock boot & vendor_boot per docs/recovery-plan.md.
EOF
}

cmd_self_test() {
  [ -f "$PARTITIONS_FILE" ] || die "Missing $PARTITIONS_FILE"
  echo "Running device-ctl.sh self-test..."

  # 1. Lock acquire & conflict check
  acquire_lock
  if mkdir "$LOCK_DIR" 2>/dev/null; then
    die "Self-test failed: lock did not block concurrent mkdir"
  fi
  release_lock
  [ ! -d "$LOCK_DIR" ] || die "Self-test failed: lock not released"

  # 2. Denied partition block
  if TARGET_PARTITION="abl_a" "$0" flash >/dev/null 2>&1; then
    die "Self-test failed: denied partition 'abl_a' was not rejected"
  fi

  # 3. Milestone 1 allowlist block for boot_a
  if TARGET_PARTITION="boot_a" "$0" flash >/dev/null 2>&1; then
    die "Self-test failed: non-allowlisted partition 'boot_a' was not rejected"
  fi

  # 4. Dry-run boot-test with temporary file
  local tmp_img tmp_hash
  tmp_img="$(mktemp)"
  printf "dizi-self-test" > "$tmp_img"
  tmp_hash="$(compute_sha256 "$tmp_img")"
  IMAGE="$tmp_img" CONFIRM_HASH="$tmp_hash" "$0" boot-test >/dev/null
  rm -f "$tmp_img"

  echo "device-ctl.sh self-test PASSED."
}

main() {
  local cmd="${1:-}"
  case "$cmd" in
    inventory)    cmd_inventory ;;
    boot-test)    cmd_boot_test ;;
    flash)        cmd_flash ;;
    collect-logs) cmd_collect_logs ;;
    rollback)     cmd_rollback ;;
    --self-test)  cmd_self_test ;;
    -h|--help|"") usage; [ -n "$cmd" ] || exit 1 ;;
    *)            usage; die "Unknown command: $cmd" ;;
  esac
}

main "$@"
