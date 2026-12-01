#!/usr/bin/env bash
# Capture App Store screenshots for Priority Buddy.
#
# iPhone 6.9"  1320×2868   (Pro Max when one is free; otherwise a booted iPhone, scaled)
# iPad 13"     2064×2752   DEVICE_KIND=ipad
#
# Usage:
#   ./Scripts/capture-marketing-screenshots.sh
#   APPEARANCE=dark ./Scripts/capture-marketing-screenshots.sh
#   DEVICE_KIND=ipad ./Scripts/capture-marketing-screenshots.sh
#
# Output: marketing-screenshots/{iphone|ipad}/{light|dark}/portrait/*.png

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEVICE_KIND="${DEVICE_KIND:-iphone}"
APPEARANCE="${APPEARANCE:-light}"
SCHEME="PriorityBuddy"
PROJECT="$ROOT/PriorityBuddy.xcodeproj"
DERIVED_DATA="${DERIVED_DATA:-$ROOT/.derivedData/marketing-screenshots}"
OUT_DIR="$ROOT/marketing-screenshots/$DEVICE_KIND/$APPEARANCE/portrait"
SHOT_SRC="/tmp/pb-marketing"

if [[ "$DEVICE_KIND" == "ipad" ]]; then
  SIM_CANDIDATES=("iPad Pro 13-inch (M5)" "iPad Pro 13-inch (M4)")
  EXPECT_W="${EXPECT_W:-2064}"
  EXPECT_H="${EXPECT_H:-2752}"
  BOOTED_MATCH="iPad"
else
  SIM_CANDIDATES=("iPhone 18 Pro Max" "iPhone 17 Pro Max" "iPhone 16 Pro Max")
  EXPECT_W="${EXPECT_W:-1320}"
  EXPECT_H="${EXPECT_H:-2868}"
  BOOTED_MATCH="iPhone"
fi
SIM_NAME="${SIM_NAME:-}"
SIM_UDID="${SIM_UDID:-}"

echo "→ Project: $ROOT"
echo "→ Appearance: $APPEARANCE"
echo "→ Output: $OUT_DIR"

if [[ ! -d "$PROJECT" ]]; then
  (cd "$ROOT" && xcodegen generate)
fi

DEVICE_LIST="$(xcrun simctl list devices available)"

line_named() {
  awk -v name="$1" -v state="$2" 'index($0, name " (") && index($0, state) { print; exit }' <<<"$DEVICE_LIST"
}

udid_of() {
  sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/' <<<"$1"
}

if [[ -z "$SIM_UDID" ]]; then
  if [[ -n "$SIM_NAME" ]]; then
    SIM_LINE="$(line_named "$SIM_NAME" "Booted")"
    [[ -z "$SIM_LINE" ]] && SIM_LINE="$(line_named "$SIM_NAME" "(")"
  else
    SIM_LINE=""
    for candidate in "${SIM_CANDIDATES[@]}"; do
      SIM_LINE="$(line_named "$candidate" "Booted")"
      if [[ -n "$SIM_LINE" ]]; then
        SIM_NAME="$candidate"
        break
      fi
    done
    if [[ -z "$SIM_LINE" ]]; then
      SIM_LINE="$(awk -v kind="$BOOTED_MATCH" 'index($0, kind) && /Booted/ { print; exit }' <<<"$DEVICE_LIST")"
      SIM_NAME="$(sed -E 's/^[[:space:]]+//; s/ \([0-9A-F-]{36}\).*//' <<<"$SIM_LINE")"
    fi
    if [[ -z "$SIM_LINE" ]]; then
      for candidate in "${SIM_CANDIDATES[@]}"; do
        SIM_LINE="$(line_named "$candidate" "(")"
        if [[ -n "$SIM_LINE" ]]; then
          SIM_NAME="$candidate"
          break
        fi
      done
    fi
  fi
  if [[ -z "${SIM_LINE:-}" ]]; then
    echo "No matching simulator. Set SIM_UDID." >&2
    exit 1
  fi
  SIM_UDID="$(udid_of "$SIM_LINE")"
fi

echo "→ $SIM_NAME ($SIM_UDID)"
mkdir -p "$OUT_DIR" "$DERIVED_DATA"
rm -rf "$SHOT_SRC"

if ! grep -q "$SIM_UDID) (Booted)" <<<"$DEVICE_LIST"; then
  echo "→ Booting…"
  if ! python3 - "$SIM_UDID" <<'PY'
import subprocess, sys
try:
    subprocess.run(["xcrun", "simctl", "boot", sys.argv[1]], timeout=90, check=False)
except subprocess.TimeoutExpired:
    sys.exit(1)
PY
  then
    echo "Could not boot $SIM_UDID. Set SIM_UDID to a simulator that is already booted." >&2
    exit 1
  fi
  xcrun simctl bootstatus "$SIM_UDID" -b
fi

xcrun simctl ui "$SIM_UDID" appearance "$APPEARANCE" || true

echo "→ Building and capturing…"
xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Debug \
  -destination "platform=iOS Simulator,id=$SIM_UDID" \
  -derivedDataPath "$DERIVED_DATA" \
  -only-testing:PriorityBuddyUITests/PriorityBuddyUITests/testMarketingScreenshots \
  -parallel-testing-enabled NO \
  test > "$DERIVED_DATA/uitest.log"

fit_png() {
  local path="$1"
  local w h
  w="$(sips -g pixelWidth "$path" | awk '/pixelWidth/ {print $2}')"
  h="$(sips -g pixelHeight "$path" | awk '/pixelHeight/ {print $2}')"
  if [[ "$w" == "$EXPECT_W" && "$h" == "$EXPECT_H" ]]; then
    return
  fi
  echo "→ Scaling $(basename "$path") from ${w}×${h} to ${EXPECT_W}×${EXPECT_H}"
  if command -v magick >/dev/null 2>&1; then
    magick "$path" -alpha off -filter Lanczos -resize "${EXPECT_W}x${EXPECT_H}!" PNG24:"$path"
  else
    sips -z "$EXPECT_H" "$EXPECT_W" "$path" >/dev/null
    sips -s format jpeg "$path" --out "${path}.jpg" >/dev/null
    sips -s format png "${path}.jpg" --out "$path" >/dev/null
    rm -f "${path}.jpg"
  fi
  w="$(sips -g pixelWidth "$path" | awk '/pixelWidth/ {print $2}')"
  h="$(sips -g pixelHeight "$path" | awk '/pixelHeight/ {print $2}')"
  if [[ "$w" != "$EXPECT_W" || "$h" != "$EXPECT_H" ]]; then
    echo "$(basename "$path") is ${w}×${h}, expected ${EXPECT_W}×${EXPECT_H}." >&2
    exit 1
  fi
}

for name in 01-today 02-focus 03-category 04-progress; do
  src="$SHOT_SRC/${name}.png"
  if [[ ! -f "$src" ]]; then
    echo "Missing $src. See $DERIVED_DATA/uitest.log" >&2
    exit 1
  fi
  dest="$OUT_DIR/${DEVICE_KIND}-${name}.png"
  cp "$src" "$dest"
  fit_png "$dest"
done

echo "Done. ${EXPECT_W}×${EXPECT_H}:"
ls -1 "$OUT_DIR"/*.png
