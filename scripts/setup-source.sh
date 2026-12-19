#!/usr/bin/env bash
# Chromium source fetch (shallow) + build dependencies. Linux only.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="${NEXUS_WORK:-$HOME/nexus-work}"
VER="$(tr -d '[:space:]' < "$REPO/CHROMIUM_VERSION")"

mkdir -p "$WORK"
cd "$WORK"

if [ ! -d depot_tools ]; then
  git clone --depth 1 https://chromium.googlesource.com/chromium/tools/depot_tools.git
fi
export PATH="$WORK/depot_tools:$PATH"
export DEPOT_TOOLS_UPDATE=0

cat > .gclient <<EOF
solutions = [
  {
    "name": "src",
    "url": "https://chromium.googlesource.com/chromium/src.git@refs/tags/${VER}",
    "managed": False,
    "custom_deps": {},
    "custom_vars": {
      "checkout_pgo_profiles": False,
    },
  },
]
target_os = ["linux"]
EOF

echo "==> Syncing Chromium ${VER} (no history)"
gclient sync --nohooks --no-history -j 8 -D --force --reset

echo "==> Installing build dependencies"
sudo apt-get update -y
sudo apt-get install -y zstd dpkg-dev
sudo ./src/build/install-build-deps.sh --no-prompt --no-arm --no-chromeos-fonts

echo "==> Running hooks"
gclient runhooks

echo "==> Source ready: $WORK/src"
