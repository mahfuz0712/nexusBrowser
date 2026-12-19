#!/usr/bin/env bash
# One build stage: builds until done or until NINJA_MINUTES expire.
# Creates $WORK/BUILD_DONE when the build fully completes.
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="${NEXUS_WORK:-$HOME/nexus-work}"
MINUTES="${NINJA_MINUTES:-220}"
export PATH="$WORK/depot_tools:$PATH"
export DEPOT_TOOLS_UPDATE=0

rm -f "$WORK/BUILD_DONE" "$WORK/TIMED_OUT"
cd "$WORK/src"
mkdir -p out/Nexus

if ! cmp -s "$REPO/build/args.gn" out/Nexus/args.gn; then
  cp "$REPO/build/args.gn" out/Nexus/args.gn
fi
gn gen out/Nexus || exit 1

echo "==> Building for up to ${MINUTES} minutes"
setsid autoninja -C out/Nexus chrome chrome_sandbox chrome_crashpad_handler &
pid=$!

(
  sleep $((MINUTES * 60))
  touch "$WORK/TIMED_OUT"
  kill -INT -- "-$pid" 2>/dev/null
  sleep 300
  kill -KILL -- "-$pid" 2>/dev/null
) &
watchdog=$!

wait "$pid"
rc=$?
kill "$watchdog" 2>/dev/null || true

if [ "$rc" -eq 0 ]; then
  touch "$WORK/BUILD_DONE"
  echo "==> BUILD COMPLETE"
  exit 0
fi

if [ -f "$WORK/TIMED_OUT" ]; then
  echo "==> Time budget reached, build not finished (next stage will continue)"
  exit 0
fi

echo "==> Build FAILED with exit code $rc"
exit "$rc"
