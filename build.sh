#!/bin/bash
set -e

cd "$(dirname "$0")"
APP="PomodoroTimer"
BUNDLE="$APP.app"

echo "🏗️  Building..."
swift build -c release --product "$APP"

echo "📦 Creating $BUNDLE ..."
rm -rf "$BUNDLE"
mkdir -p "$BUNDLE/Contents/MacOS" "$BUNDLE/Contents/Resources"

cp ".build/release/$APP" "$BUNDLE/Contents/MacOS/$APP"
cp Info.plist "$BUNDLE/Contents/Info.plist"

# Ad-hoc sign so macOS lets it run
codesign --force --sign - "$BUNDLE"

echo ""
echo "✅ Done! App bundle: $(pwd)/$BUNDLE"
echo "   Drag it to Applications or run: open $BUNDLE"
