#!/bin/sh
# Nexus launcher
APP_DIR="/opt/nexus"

# Stops Chromium's "Google API keys are missing" warning bar
export GOOGLE_API_KEY="no"
export GOOGLE_DEFAULT_CLIENT_ID="no"
export GOOGLE_DEFAULT_CLIENT_SECRET="no"

exec "$APP_DIR/nexus" \
  --user-data-dir="${XDG_CONFIG_HOME:-$HOME/.config}/nexus-browser" \
  --load-extension="$APP_DIR/extensions/newtab" \
  --no-default-browser-check \
  "$@"
