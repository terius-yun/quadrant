#!/bin/bash
# Builds build/Quadrant.dmg: the app and a shortcut to Applications.
set -euo pipefail
cd "$(dirname "$0")/.."

scripts/build-app.sh

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
cp -R build/Quadrant.app "$STAGE/"
ln -s /Applications "$STAGE/Applications"

rm -f build/Quadrant.dmg
hdiutil create -volname Quadrant -srcfolder "$STAGE" -ov -format UDZO build/Quadrant.dmg > /dev/null
hdiutil verify build/Quadrant.dmg > /dev/null 2>&1
echo "Built build/Quadrant.dmg"
