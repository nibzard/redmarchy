#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SOURCES_FILE="$ROOT_DIR/config/sources.json"
SOURCES_DIR="$ROOT_DIR/sources"
DRY_RUN="${DRY_RUN:-1}"

[ -f "$SOURCES_FILE" ] || { echo "ERROR: Missing $SOURCES_FILE" >&2; exit 1; }

if [ "$DRY_RUN" != "0" ]; then
  echo "[DRY-RUN] Planned upstream reference clones into $SOURCES_DIR:"
  python3 - "$SOURCES_FILE" <<'PY'
import json, sys
with open(sys.argv[1], "r", encoding="utf-8") as fh:
    data = json.load(fh)
for repo in data.get("repositories", []):
    print(f"  - {repo['name']} ({repo['role']}): {repo['url']}")
print("\nDocumentation references:")
for doc in data.get("documentation", []):
    print(f"  - {doc['name']}: {doc['url']}")
PY
  echo ""
  echo "Run 'DRY_RUN=0 make fetch-sources' to clone or update repositories."
  exit 0
fi

mkdir -p "$SOURCES_DIR"
python3 - "$SOURCES_FILE" "$SOURCES_DIR" <<'PY'
import json, os, subprocess, sys
sources_file, sources_dir = sys.argv[1], sys.argv[2]
with open(sources_file, "r", encoding="utf-8") as fh:
    data = json.load(fh)
for repo in data.get("repositories", []):
    dest = os.path.join(sources_dir, repo["name"])
    if os.path.isdir(os.path.join(dest, ".git")):
        print(f"Updating {repo['name']}...")
        subprocess.run(["git", "-C", dest, "fetch", "--all", "--prune"], check=True)
    else:
        print(f"Cloning {repo['name']} from {repo['url']}...")
        subprocess.run(["git", "clone", "--depth", "1", repo["url"], dest], check=True)
PY
