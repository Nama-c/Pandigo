#!/usr/bin/env bash
# APK « site » (D-68) : installable depuis un navigateur malgré Play Protect,
# sans la détection des paiements (aucun service d'écoute des notifications).
# Les deux options vont ensemble : le manifeste sans le service (Gradle) et
# l'application qui masque la détection (Dart).
set -euo pipefail
cd "$(dirname "$0")/.."
flutter build apk --release \
  --android-project-arg pandigoSite=true \
  --dart-define=PANDIGO_DETECTION=false
version=$(grep '^version:' pubspec.yaml | sed 's/version: *//; s/+.*//')
mkdir -p build/site
cp build/app/outputs/flutter-apk/app-release.apk "build/site/pandigo-$version.apk"
echo "build/site/pandigo-$version.apk"
