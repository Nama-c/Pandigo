#!/usr/bin/env bash
# Génère les images iOS de l'icône de l'application et de l'écran de lancement
# depuis design/assets/brand/pandigo_mark.svg (nécessite rsvg-convert : brew install librsvg).
#
# Android n'a pas besoin d'images : l'icône adaptative et l'écran de lancement
# utilisent des vector drawables (android/app/src/main/res/drawable/ic_launcher_*.xml,
# splash_logo.xml), transcrits du même SVG.
#
# Usage, depuis la racine du dépôt : tool/generate_app_icons.sh
set -euo pipefail
cd "$(dirname "$0")/.."

command -v rsvg-convert >/dev/null || { echo "rsvg-convert introuvable (brew install librsvg)"; exit 1; }

MARK=design/assets/brand/pandigo_mark.svg
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# SVG sans métadonnées C2PA ; variante carrée (sans coins arrondis) pour iOS,
# qui applique lui-même son masque.
perl -0pe 's#<metadata>.*?</metadata>##s' "$MARK" > "$TMP/mark.svg"
perl -0pe 's/ rx="24"//' "$TMP/mark.svg" > "$TMP/square.svg"

# Icône iOS : une seule image 1024 opaque (Xcode dérive les autres tailles).
ICON_DIR=ios/Runner/Assets.xcassets/AppIcon.appiconset
rm -f "$ICON_DIR"/*.png
rsvg-convert -w 1024 -h 1024 "$TMP/square.svg" -o "$ICON_DIR/AppIcon-1024.png"
if [ "$(sips -g hasAlpha "$ICON_DIR/AppIcon-1024.png" | awk '/hasAlpha/ {print $2}')" != "no" ]; then
  echo "L'icône iOS ne doit pas avoir de canal alpha"; exit 1
fi
cat > "$ICON_DIR/Contents.json" <<'JSON'
{
  "images" : [
    {
      "filename" : "AppIcon-1024.png",
      "idiom" : "universal",
      "platform" : "ios",
      "size" : "1024x1024"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
JSON

# Logo de l'écran de lancement iOS : 112 pt, la taille du logo du splash E01.
LAUNCH_DIR=ios/Runner/Assets.xcassets/LaunchImage.imageset
rsvg-convert -w 112 -h 112 "$TMP/mark.svg" -o "$LAUNCH_DIR/LaunchImage.png"
rsvg-convert -w 224 -h 224 "$TMP/mark.svg" -o "$LAUNCH_DIR/LaunchImage@2x.png"
rsvg-convert -w 336 -h 336 "$TMP/mark.svg" -o "$LAUNCH_DIR/LaunchImage@3x.png"

echo "✓ Icône et écran de lancement iOS régénérés depuis $MARK"
