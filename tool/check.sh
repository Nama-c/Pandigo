#!/usr/bin/env bash
# Vérification locale de Pandigo : à lancer avant chaque commit et avant toute fusion.
# Usage : tool/check.sh
set -euo pipefail
cd "$(dirname "$0")/.."

echo "▸ Dépendances et localisation"
flutter pub get
flutter gen-l10n

echo "▸ Format"
dart format --output=none --set-exit-if-changed lib test

echo "▸ Analyse statique"
flutter analyze

echo "▸ Tests"
flutter test

echo "✓ Vérification réussie"
