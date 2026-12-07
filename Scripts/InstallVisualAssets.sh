#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ASSETS="$ROOT/Folio/Assets.xcassets"

mkdir -p "$ASSETS/LibraryRoom.imageset" "$ASSETS/FolioEmblem.imageset" "$ASSETS/AppIcon.appiconset"

cp "$ROOT/Scripts/Assets/LibraryRoom.jpg" "$ASSETS/LibraryRoom.imageset/LibraryRoom.jpg"
cp "$ROOT/Scripts/Assets/AppIcon.jpg" "$ASSETS/FolioEmblem.imageset/FolioEmblem.jpg"

# App Store / iOS universal app icons must be an opaque 1024px PNG.
sips -s format png -z 1024 1024 "$ROOT/Scripts/Assets/AppIcon.jpg" --out "$ASSETS/AppIcon.appiconset/AppIcon.png" >/dev/null

echo "Installed Folio's original library artwork and app icon."
