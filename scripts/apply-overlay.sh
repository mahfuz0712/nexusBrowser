#!/usr/bin/env bash
# Applies Nexus branding on top of the fresh Chromium tree, then sets all
# source mtimes to an old date so a restored out/ directory is considered
# up to date by the build tool (needed for multi-stage CI builds).
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="${NEXUS_WORK:-$HOME/nexus-work}"
SRC="$WORK/src"

BRANDING="$SRC/chrome/app/theme/chromium/BRANDING"
[ -f "$BRANDING" ] || { echo "BRANDING file not found: $BRANDING"; exit 1; }

echo "==> Applying Nexus branding"
sed -i \
  -e 's/^COMPANY_FULLNAME=.*/COMPANY_FULLNAME=Mohammad Mahfuz Rahman/' \
  -e 's/^COMPANY_SHORTNAME=.*/COMPANY_SHORTNAME=Mahfuz/' \
  -e 's/^PRODUCT_FULLNAME=.*/PRODUCT_FULLNAME=Nexus/' \
  -e 's/^PRODUCT_SHORTNAME=.*/PRODUCT_SHORTNAME=Nexus/' \
  -e 's/^PRODUCT_INSTALLER_FULLNAME=.*/PRODUCT_INSTALLER_FULLNAME=Nexus Installer/' \
  -e 's/^PRODUCT_INSTALLER_SHORTNAME=.*/PRODUCT_INSTALLER_SHORTNAME=Nexus Installer/' \
  -e 's/^COPYRIGHT=.*/COPYRIGHT=Copyright @LASTCHANGE_YEAR@ Mohammad Mahfuz Rahman and The Chromium Authors. All rights reserved./' \
  "$BRANDING"

# Optional icons: any PNG in nexus-core/branding/linux whose name already
# exists in Chromium's linux theme folder replaces it (e.g. product_logo_48.png).
ICON_DST="$SRC/chrome/app/theme/chromium/linux"
if [ -d "$REPO/nexus-core/branding/linux" ]; then
  for f in "$REPO"/nexus-core/branding/linux/*.png; do
    [ -e "$f" ] || continue
    name="$(basename "$f")"
    if [ -f "$ICON_DST/$name" ]; then
      cp "$f" "$ICON_DST/$name"
      echo "   icon replaced: $name"
    fi
  done
fi

echo "==> Normalising source mtimes (this takes a minute)"
find "$SRC" -path "$SRC/out" -prune -o -path '*/.git' -prune -o -type f -print0 \
  | xargs -0 -P 8 -n 2000 touch -d '2001-01-01 00:00:00'

echo "==> Overlay applied"
