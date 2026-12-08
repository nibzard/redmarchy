#!/usr/bin/env bash
set -euo pipefail

STRICT="${STRICT:-0}"
MISSING_BREW=""

check_cmd() {
  local name="$1"
  local brew_pkg="${2:-}"
  local path
  if path="$(command -v "$name" 2>/dev/null)"; then
    printf "  [OK]      %-12s %s\n" "$name" "$path"
    return 0
  else
    printf "  [MISSING] %-12s%s\n" "$name" "${brew_pkg:+ (brew: $brew_pkg)}"
    if [ -n "$brew_pkg" ]; then
      case " $MISSING_BREW " in
        *" $brew_pkg "*) ;;
        *) MISSING_BREW="${MISSING_BREW:+$MISSING_BREW }$brew_pkg" ;;
      esac
    fi
    return 1
  fi
}

echo "=== Host Architecture ==="
printf "  OS/Arch: %s / %s\n" "$(uname -s)" "$(uname -m)"

echo ""
echo "=== Required / Recommended Host Tools ==="
missing_required=0
check_cmd git "" || missing_required=$((missing_required + 1))
check_cmd make "" || missing_required=$((missing_required + 1))
check_cmd python3 "" || missing_required=$((missing_required + 1))
check_cmd adb "android-platform-tools" || missing_required=$((missing_required + 1))
check_cmd fastboot "android-platform-tools" || missing_required=$((missing_required + 1))
check_cmd dtc "dtc" || missing_required=$((missing_required + 1))
check_cmd jq "jq" || true
check_cmd zstd "zstd" || true
check_cmd lz4 "lz4" || true
check_cmd cmake "cmake" || true
check_cmd ninja "ninja" || true
check_cmd clang "" || true
check_cmd gsed "gnu-sed" || true
check_cmd ggrep "grep" || true
check_cmd gh "gh" || true

echo ""
echo "=== ARM64 Linux Build Runtime (Container / VM) ==="
check_cmd orb "" || true
check_cmd docker "" || true
check_cmd limactl "lima" || true
check_cmd utmctl "" || true

if [ -n "$MISSING_BREW" ]; then
  echo ""
  echo "Install missing Homebrew packages:"
  echo "  brew install $MISSING_BREW"
fi

if [ "$STRICT" = "1" ] && [ "$missing_required" -gt 0 ]; then
  echo "ERROR: $missing_required required tool(s) missing in STRICT=1 mode." >&2
  exit 1
fi
