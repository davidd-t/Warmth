#!/bin/bash
# Builds Warmth, replaces /Applications/Warmth.app and starts it.
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/build.sh

# Quit a running copy (SIGTERM: it restores the screen on the way out) and wait.
if pgrep -x Warmth >/dev/null; then
  pkill -TERM -x Warmth || true
  for _ in $(seq 50); do pgrep -x Warmth >/dev/null || break; sleep 0.1; done
fi

rm -rf /Applications/Warmth.app
cp -R build/Warmth.app /Applications/Warmth.app
open /Applications/Warmth.app
echo "installed /Applications/Warmth.app"
