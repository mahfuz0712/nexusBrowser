#!/usr/bin/env bash
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="${NEXUS_WORK:-$HOME/nexus-work}"
OUT="$WORK/src/out/Nexus"
NV="$(tr -d '[:space:]' < "$REPO/NEXUS_VERSION")"
CV="$(tr -d '[:space:]' < "$REPO/CHROMIUM_VERSION")"
PKG="$WORK/pkg"
DIST="$REPO/dist"

rm -rf "$PKG" "$DIST"
mkdir -p "$PKG/opt/nexus" "$PKG/usr/bin" "$PKG/usr/share/applications" \
         "$PKG/usr/share/doc/nexus-browser" "$PKG/DEBIAN" "$DIST"

# --- browser files ---
cp "$OUT/chrome" "$PKG/opt/nexus/nexus"
strip --strip-unneeded "$PKG/opt/nexus/nexus" || true
cp "$OUT/chrome_sandbox" "$PKG/opt/nexus/chrome-sandbox"
cp "$OUT/chrome_crashpad_handler" "$PKG/opt/nexus/"
for pattern in '*.pak' '*.bin' '*.dat' '*.so' '*.so.*' 'vk_swiftshader_icd.json'; do
  for f in "$OUT"/$pattern; do
    [ -e "$f" ] && cp "$f" "$PKG/opt/nexus/"
  done
done
[ -d "$OUT/locales" ] && cp -r "$OUT/locales" "$PKG/opt/nexus/"

# --- Nexus new tab extension (version synced with NEXUS_VERSION) ---
mkdir -p "$PKG/opt/nexus/extensions"
cp -r "$REPO/nexus-core/extensions/newtab" "$PKG/opt/nexus/extensions/newtab"
sed -i "s/\"version\": *\"[^\"]*\"/\"version\": \"$NV\"/" \
  "$PKG/opt/nexus/extensions/newtab/manifest.json"

# --- launcher + desktop entry ---
install -m 0755 "$REPO/nexus-core/packaging/nexus-browser.sh" "$PKG/usr/bin/nexus-browser"
install -m 0644 "$REPO/nexus-core/packaging/nexus-browser.desktop" \
  "$PKG/usr/share/applications/nexus-browser.desktop"

# --- icons ---
for s in 16 24 32 48 64 128 256; do
  icon="$WORK/src/chrome/app/theme/chromium/linux/product_logo_${s}.png"
  if [ -f "$icon" ]; then
    mkdir -p "$PKG/usr/share/icons/hicolor/${s}x${s}/apps"
    cp "$icon" "$PKG/usr/share/icons/hicolor/${s}x${s}/apps/nexus-browser.png"
  fi
done

# --- licenses (Chromium BSD notice must stay) ---
cp "$WORK/src/LICENSE" "$PKG/usr/share/doc/nexus-browser/LICENSE.chromium"
cp "$REPO/README.md" "$PKG/usr/share/doc/nexus-browser/README.md"

# --- DEBIAN metadata ---
INSTALLED_KB="$(du -sk "$PKG" | cut -f1)"
cat > "$PKG/DEBIAN/control" <<EOF
Package: nexus-browser
Version: ${NV}
Section: web
Priority: optional
Architecture: amd64
Installed-Size: ${INSTALLED_KB}
Maintainer: Mohammad Mahfuz Rahman <mahfuz0712@users.noreply.github.com>
Homepage: https://github.com/mahfuz0712/nexus-browser
Depends: libasound2t64 | libasound2, libatk-bridge2.0-0, libatk1.0-0, libcups2, libdbus-1-3, libdrm2, libgbm1, libgtk-3-0, libnspr4, libnss3, libpango-1.0-0, libvulkan1, libx11-6, libxcomposite1, libxdamage1, libxext6, libxfixes3, libxkbcommon0, libxrandr2, fonts-liberation, xdg-utils
Description: Nexus - a Chromium based web browser
 Nexus is a Chromium based browser with a custom HUD style interface.
 Built on Chromium ${CV}. Not affiliated with or endorsed by Google.
EOF

cat > "$PKG/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
chown root:root /opt/nexus/chrome-sandbox
chmod 4755 /opt/nexus/chrome-sandbox
if command -v update-alternatives >/dev/null 2>&1; then
  update-alternatives --install /usr/bin/x-www-browser x-www-browser /usr/bin/nexus-browser 40 || true
  update-alternatives --install /usr/bin/gnome-www-browser gnome-www-browser /usr/bin/nexus-browser 40 || true
fi
command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database -q || true
command -v gtk-update-icon-cache >/dev/null 2>&1 && gtk-update-icon-cache -q /usr/share/icons/hicolor || true
exit 0
EOF

cat > "$PKG/DEBIAN/prerm" <<'EOF'
#!/bin/sh
set -e
if [ "$1" = "remove" ] && command -v update-alternatives >/dev/null 2>&1; then
  update-alternatives --remove x-www-browser /usr/bin/nexus-browser || true
  update-alternatives --remove gnome-www-browser /usr/bin/nexus-browser || true
fi
exit 0
EOF
chmod 0755 "$PKG/DEBIAN/postinst" "$PKG/DEBIAN/prerm"

dpkg-deb --root-owner-group -Zzstd -z6 --build "$PKG" "$DIST/nexus-browser_${NV}_amd64.deb"
echo "==> Created: $DIST/nexus-browser_${NV}_amd64.deb"
