#!/usr/bin/env bash
set -euo pipefail

DEV_REPO="${1:-/Users/goat/.hermes/profiles/builder/workspace/projects/flakeguard}"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
DEST_REPO="$(cd "$SCRIPT_DIR/.." && pwd)"

if [[ ! -d "$DEV_REPO" ]]; then
  echo "Missing dev repo: $DEV_REPO" >&2
  exit 1
fi

for required in LICENSE README.md action.yml dist/index.js dist/sourcemap-register.js dist/licenses.txt examples/cache-history.yml; do
  if [[ ! -e "$DEV_REPO/$required" ]]; then
    echo "Missing required source file: $DEV_REPO/$required" >&2
    exit 1
  fi
done

rm -rf "$DEST_REPO/dist" "$DEST_REPO/examples"
mkdir -p "$DEST_REPO/dist" "$DEST_REPO/examples"

cp "$DEV_REPO/LICENSE" "$DEST_REPO/LICENSE"
cp "$DEV_REPO/action.yml" "$DEST_REPO/action.yml"
python3 - "$DEST_REPO/action.yml" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
text = path.read_text()
text = text.replace("name: 'FlakeGuard'", "name: 'FlakeGuard JUnit Flake Detector'", 1)
path.write_text(text)
PY
cp "$DEV_REPO/dist/index.js" "$DEST_REPO/dist/index.js"
cp "$DEV_REPO/dist/sourcemap-register.js" "$DEST_REPO/dist/sourcemap-register.js"
cp "$DEV_REPO/dist/licenses.txt" "$DEST_REPO/dist/licenses.txt"
cp "$DEV_REPO/examples/cache-history.yml" "$DEST_REPO/examples/cache-history.yml"
python3 - "$DEST_REPO/examples/cache-history.yml" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
text = path.read_text()
text = text.replace("uses: goat-ai-claw/flakeguard@v1", "uses: goat-ai-claw/flakeguard-action@v1")
path.write_text(text)
PY

python3 - "$DEV_REPO/README.md" "$DEST_REPO/README.md" <<'PY'
from pathlib import Path
import sys

src_path = Path(sys.argv[1])
dest_path = Path(sys.argv[2])
text = src_path.read_text()

header = (
    "# FlakeGuard\n\n"
    "> This repository is the Marketplace/action-only distribution for FlakeGuard. "
    "Development, tests, and dogfooding live in the source repo: "
    "https://github.com/goat-ai-claw/flakeguard\n\n"
)
if text.startswith("# FlakeGuard\n\n"):
    text = text.replace("# FlakeGuard\n\n", header, 1)
else:
    raise SystemExit("Unexpected README header; update sync script")

text = text.replace("uses: goat-ai-claw/flakeguard@v1", "uses: goat-ai-claw/flakeguard-action@v1")
text = text.replace("For local development inside this repo, replace `goat-ai-claw/flakeguard@v1` with `./`.", "For local development and tests, use the source repo (`goat-ai-claw/flakeguard`) and replace `goat-ai-claw/flakeguard-action@v1` with `./` there.")
text = text.replace(
    "You can reproduce that exact suspect-flake summary locally with:\n\n```bash\nnpm install\nnpm run demo:cross-run\n```",
    "To reproduce that exact suspect-flake summary locally, run `npm install && npm run demo:cross-run` in the source repo: https://github.com/goat-ai-claw/flakeguard",
)
text = text.replace(
    "## Local demo\n\n```bash\nnpm install\nnpm run demo:cross-run\n```\n\nThat command rebuilds `dist/`, runs three synthetic workflow executions against the same history file, and writes a real suspect-flake summary under `demo-output/cross-run/`.",
    "## Local demo\n\nFor local demo and development commands, use the source repo: https://github.com/goat-ai-claw/flakeguard\n\nThat source repo includes the build tooling, tests, and `demo:cross-run` script used to generate the example output shown here.",
)

dest_path.write_text(text)
PY

for forbidden in \
  "$DEST_REPO/.github" \
  "$DEST_REPO/src" \
  "$DEST_REPO/tests" \
  "$DEST_REPO/package.json" \
  "$DEST_REPO/package-lock.json" \
  "$DEST_REPO/jest.config.js" \
  "$DEST_REPO/tsconfig.json" \
  "$DEST_REPO/node_modules" \
  "$DEST_REPO/demo-output"; do
  if [[ -e "$forbidden" ]]; then
    echo "Forbidden path present in action-only repo: $forbidden" >&2
    exit 1
  fi
done

echo "Synced Marketplace-safe FlakeGuard action-only repo scaffold to $DEST_REPO"
