#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DRY_RUN="${DRY_RUN:-1}"

cat <<EOF
=== P0 Hardware Verification Checklist (dizi) ===
  1. Display & DRM pipeline (device-specific DRM modules)
  2. Touchscreen (Novatek NT36532)
  3. USB-C HID (keyboard & mouse)
  4. Wi-Fi (Qualcomm WCN6750) & SSH reachability
  5. Adreno 710 GPU acceleration & Hyprland session
  6. Battery charging limits & thermal sensors
  7. External storage I/O & clean shutdown/reboot
EOF

if [ "$DRY_RUN" != "0" ]; then
  echo ""
  echo "[DRY-RUN] Preview only. Run 'DRY_RUN=0 make hardware-test' once Stage 1 Linux + SSH/ADB is running."
  exit 0
fi

ts="$(date -u +%Y%m%dT%H%M%SZ)"
mkdir -p "$ROOT_DIR/logs"
log_file="$ROOT_DIR/logs/hardware-test-$ts.txt"
{
  echo "# hardware-test $ts"
  echo "Status: Stage 1 Linux target not yet connected/configured."
} > "$log_file"
echo "Wrote $log_file"
