#!/bin/bash
# Capturile App Store: 4 ecrane × 7 limbi pe iPhone 6.9" → fastlane/screenshots/<limbă>/NN_wall.png
# SPECS și SHOTS pot restrânge limbile și ecranele (vezi workflow-ul).
# 1 ecranul principal · 2 meci în desfășurare · 3 lista de meciuri · 4 final de meci cu marcatori
set -e
OUT_DIR="${OUT_DIR:-$PWD/ci-out}"; BUNDLE_ID="${BUNDLE_ID:-ro.draghicioiu.wallbreaker}"
SHOTS="${SHOTS:-2 1 4 3}"
bash scripts/ci/simulator.sh
UDID=$(cat "$OUT_DIR/udid")
xcrun simctl ui "$UDID" appearance dark
xcrun simctl status_bar "$UDID" override --time "9:41" --dataNetwork wifi --wifiMode active --wifiBars 3 \
  --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100
# Notificările de sistem de după prima pornire trec înainte de capturi.
xcrun simctl launch "$UDID" "$BUNDLE_ID" -shot 1 >/dev/null; sleep 45; xcrun simctl terminate "$UDID" "$BUNDLE_ID" || true

OUT="$PWD/fastlane/screenshots"; rm -rf "$OUT"; mkdir -p "$OUT_DIR/screenshots"
SPECS="${SPECS:-ro:ro:ro_RO en-US:en:en_US de-DE:de:de_DE fr-FR:fr:fr_FR it:it:it_IT es-ES:es:es_ES hu:hu:hu_HU}"
for SPEC in $SPECS; do
  IFS=: read -r DIR LANG REGION <<< "$SPEC"
  mkdir -p "$OUT/$DIR"
  I=0
  for N in $SHOTS; do
    I=$((I+1))
    xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true
    xcrun simctl launch "$UDID" "$BUNDLE_ID" -shot "$N" -AppleLanguages "($LANG)" -AppleLocale "$REGION" >/dev/null
    sleep 8
    FILE="$OUT/$DIR/$(printf %02d $I)_wall.png"
    xcrun simctl io "$UDID" screenshot "$FILE" >/dev/null 2>&1
    # O captură aproape goală (ecran negru: aplicația încă pornea) e mult mai mică; mai așteaptă și reia.
    for TRY in 1 2 3; do
      [ "$(stat -f%z "$FILE")" -gt 300000 ] && break
      echo "Captura $N ($DIR) pare goală, reiau (încercarea $TRY)"
      sleep 6
      xcrun simctl io "$UDID" screenshot "$FILE" >/dev/null 2>&1
    done
    [ "$(stat -f%z "$FILE")" -gt 300000 ] || { echo "::error::Captura $N ($DIR) a rămas goală"; exit 1; }
    # Dacă aplicația nu mai rulează la momentul capturii, a căzut: oprește tot, cu motivul.
    if ! xcrun simctl spawn "$UDID" launchctl list | grep -q "$BUNDLE_ID"; then
      echo "::error::Aplicația nu rula la captura $N ($DIR)"
      for r in ~/Library/Logs/DiagnosticReports/WallBreaker*.ips; do
        [ -f "$r" ] && { echo "--- $r"; grep -m1 -A25 '"exception"' "$r" | cut -c1-300; grep -m1 -B2 -A30 '"faultingThread"' "$r" | grep -o '"symbol":"[^"]*"' | head -25; }
      done
      exit 1
    fi
  done
  for f in "$OUT/$DIR/"*.png; do cp "$f" "$OUT_DIR/screenshots/${DIR}_$(basename "$f")"; done
  echo "Capturi $DIR: $(ls "$OUT/$DIR" | wc -l)"
done
xcrun simctl terminate "$UDID" "$BUNDLE_ID" 2>/dev/null || true
sips -g pixelWidth -g pixelHeight "$(ls "$OUT"/*/01_wall.png | head -1)" | tail -2
