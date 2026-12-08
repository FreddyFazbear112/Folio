#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ASSETS="$ROOT/Folio/Assets.xcassets"

mkdir -p "$ASSETS/LibraryRoom.imageset" "$ASSETS/FolioEmblem.imageset" "$ASSETS/AppIcon.appiconset"

cp "$ROOT/Scripts/Assets/LibraryRoom.jpg" "$ASSETS/LibraryRoom.imageset/LibraryRoom.jpg"
cp "$ROOT/Scripts/Assets/AppIcon.jpg" "$ASSETS/FolioEmblem.imageset/FolioEmblem.jpg"

# Rasterize the authored Folio emblem at the exact 1024px iOS app-icon size.
swift - "$ROOT/Scripts/Assets/FolioAppIcon.svg" "$ASSETS/AppIcon.appiconset/AppIcon.png" <<'SWIFT'
import AppKit
import Foundation

let input = URL(fileURLWithPath: CommandLine.arguments[1])
let output = URL(fileURLWithPath: CommandLine.arguments[2])
guard let image = NSImage(contentsOf: input),
      let tiff = image.tiffRepresentation,
      let bitmap = NSBitmapImageRep(data: tiff),
      let png = bitmap.representation(using: .png, properties: [:]) else {
    fatalError("Could not rasterize FolioAppIcon.svg")
}
try png.write(to: output)
SWIFT

echo "Installed Folio's library artwork and generated 1024px app icon."
