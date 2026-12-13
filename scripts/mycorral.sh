#!/usr/bin/env bash
# Builds MyCorral: this fork's own app, beside any Corral. Own name, bundle id and state folder
# (Application Support/MyCorral), no updater. Installs to ~/Applications/MyCorral.app.
#   scripts/mycorral.sh            build and install
#   scripts/mycorral.sh --no-install
set -euo pipefail
cd "$(dirname "$0")/.."
CORRAL_APP_NAME=MyCorral CORRAL_BUNDLE_ID=io.github.joaoreberti.mycorral \
    CORRAL_SERVER_ID=io.github.joaoreberti.mycorral.server CORRAL_FEED_URL= scripts/bundle.sh
[[ ${1:-} == --no-install ]] && exit 0
mkdir -p "$HOME/Applications"
rm -rf "$HOME/Applications/.MyCorral.app.new"
cp -R dist/MyCorral.app "$HOME/Applications/.MyCorral.app.new"
rm -rf "$HOME/Applications/MyCorral.app"
mv "$HOME/Applications/.MyCorral.app.new" "$HOME/Applications/MyCorral.app"
echo "Installed ~/Applications/MyCorral.app"
