#!/usr/bin/env bash
# Upload marketing-screenshots to the Priority Buddy 1.0 listing.
# iPhone uses APP_IPHONE_67 (6.7"). iPad: DEVICE_KIND=ipad DISPLAY_TYPE=APP_IPAD_PRO_3GEN_129
#
# Does not submit for review.

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ENV_FILE="${APP_STORE_CONNECT_ENV:-$HOME/.config/personal/app-store-connect.env}"
DEVICE_KIND="${DEVICE_KIND:-iphone}"
APPEARANCE="${APPEARANCE:-light}"
LOCALIZATION_ID="${LOCALIZATION_ID:-d7c531eb-420d-423c-bd03-35bdfded0545}"
SHOT_DIR="$ROOT/marketing-screenshots/$DEVICE_KIND/$APPEARANCE/portrait"

if [[ "$DEVICE_KIND" == "ipad" ]]; then
  DISPLAY_TYPE="${DISPLAY_TYPE:-APP_IPAD_PRO_3GEN_129}"
else
  DISPLAY_TYPE="${DISPLAY_TYPE:-APP_IPHONE_67}"
fi

set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a

KEY_FILE="${APP_STORE_CONNECT_KEY_PATH:-}"
if [[ ! -f "$KEY_FILE" ]]; then
  KEY_FILE="$HOME/.config/personal/AuthKey_${APP_STORE_CONNECT_KEY_ID}.p8"
fi
if [[ ! -f "$KEY_FILE" ]]; then
  echo "App Store Connect API key not found." >&2
  exit 1
fi

der_signature_to_raw() {
  python3 -c '
import sys
sig = sys.stdin.buffer.read()
if not sig or sig[0] != 0x30:
    raise SystemExit("openssl signature was not DER")
i = 2
if sig[1] & 0x80:
    i = 2 + (sig[1] & 0x7F)
def read_int(buf, i):
    if buf[i] != 0x02:
        raise SystemExit("bad DER integer")
    ln = buf[i + 1]
    i += 2
    val = buf[i:i + ln].lstrip(b"\x00") or b"\x00"
    if len(val) > 32:
        raise SystemExit("DER integer longer than 32 bytes")
    return i + ln, val.rjust(32, b"\x00")
i, r = read_int(sig, i)
i, s = read_int(sig, i)
sys.stdout.buffer.write(r + s)
'
}

generate_jwt() {
  local iat exp header payload header_b64 payload_b64 signing_input signature
  iat="$(date +%s)"
  exp=$((iat + 1200))
  header="$(jq -nc --arg kid "$APP_STORE_CONNECT_KEY_ID" '{alg:"ES256",kid:$kid,typ:"JWT"}')"
  payload="$(jq -nc --arg iss "$APP_STORE_CONNECT_ISSUER_ID" \
    --argjson iat "$iat" --argjson exp "$exp" \
    '{iss:$iss,iat:$iat,exp:$exp,aud:"appstoreconnect-v1"}')"
  header_b64="$(printf '%s' "$header" | openssl base64 -e -A | tr '+/' '-_' | tr -d '=')"
  payload_b64="$(printf '%s' "$payload" | openssl base64 -e -A | tr '+/' '-_' | tr -d '=')"
  signing_input="${header_b64}.${payload_b64}"
  signature="$(printf '%s' "$signing_input" | openssl dgst -sha256 -sign "$KEY_FILE" | der_signature_to_raw \
    | openssl base64 -e -A | tr '+/' '-_' | tr -d '=')"
  printf '%s.%s' "$signing_input" "$signature"
}

JWT="$(generate_jwt)"

asc() {
  local method="$1" path="$2" body="${3:-}" tmp code
  tmp="$(mktemp)"
  if [[ -n "$body" ]]; then
    code="$(curl -g -sS -o "$tmp" -w '%{http_code}' -X "$method" \
      -H "Authorization: Bearer $JWT" \
      -H "Accept: application/json" \
      -H "Content-Type: application/json" \
      -d "$body" \
      "https://api.appstoreconnect.apple.com${path}")"
  else
    code="$(curl -g -sS -o "$tmp" -w '%{http_code}' -X "$method" \
      -H "Authorization: Bearer $JWT" \
      -H "Accept: application/json" \
      "https://api.appstoreconnect.apple.com${path}")"
  fi
  if [[ "$code" -lt 200 || "$code" -ge 300 ]]; then
    echo "App Store Connect $method $path returned HTTP $code" >&2
    jq . "$tmp" >&2 2>/dev/null || cat "$tmp" >&2
    rm -f "$tmp"
    exit 1
  fi
  cat "$tmp"
  rm -f "$tmp"
}

shopt -s nullglob
files=("$SHOT_DIR"/*.png)
if [[ ${#files[@]} -eq 0 ]]; then
  echo "No screenshots in $SHOT_DIR" >&2
  exit 1
fi

case "$DISPLAY_TYPE" in
  APP_IPHONE_67) SLOT_W=1290; SLOT_H=2796 ;;
  APP_IPHONE_65) SLOT_W=1284; SLOT_H=2778 ;;
  APP_IPAD_PRO_3GEN_129) SLOT_W=2064; SLOT_H=2752 ;;
  *) SLOT_W=""; SLOT_H="" ;;
esac

if [[ -n "$SLOT_W" ]]; then
  scaled="$(mktemp -d)"
  trap 'rm -rf "$scaled"' EXIT
  fitted=()
  for path in "${files[@]}"; do
    dest="$scaled/$(basename "$path")"
    w="$(sips -g pixelWidth "$path" | awk '/pixelWidth/ {print $2}')"
    h="$(sips -g pixelHeight "$path" | awk '/pixelHeight/ {print $2}')"
    if [[ "$w" == "$SLOT_W" && "$h" == "$SLOT_H" ]]; then
      cp "$path" "$dest"
    else
      echo "→ Scaling $(basename "$path") from ${w}×${h} to ${SLOT_W}×${SLOT_H}"
      magick "$path" -alpha off -filter Lanczos -resize "${SLOT_W}x${SLOT_H}!" PNG24:"$dest"
    fi
    fitted+=("$dest")
  done
  files=("${fitted[@]}")
fi

echo "→ $DISPLAY_TYPE from $SHOT_DIR (${#files[@]} files)"

existing="$(asc GET "/v1/appStoreVersionLocalizations/${LOCALIZATION_ID}/appScreenshotSets?limit=20")"
set_id="$(printf '%s' "$existing" | jq -r --arg t "$DISPLAY_TYPE" '.data[] | select(.attributes.screenshotDisplayType==$t) | .id' | head -1)"

if [[ -z "$set_id" ]]; then
  created="$(asc POST /v1/appScreenshotSets "$(jq -nc --arg t "$DISPLAY_TYPE" --arg loc "$LOCALIZATION_ID" '{
    data: {
      type: "appScreenshotSets",
      attributes: {screenshotDisplayType: $t},
      relationships: {appStoreVersionLocalization: {data: {type: "appStoreVersionLocalizations", id: $loc}}}
    }
  }')")"
  set_id="$(printf '%s' "$created" | jq -r '.data.id')"
  echo "→ Created screenshot set $set_id"
else
  echo "→ Using screenshot set $set_id"
fi

upload_one() {
  local path="$1" name size checksum reserve shot_id
  name="$(basename "$path")"
  size="$(stat -f%z "$path")"
  checksum="$(md5 -q "$path")"
  echo "→ $name ($size bytes)"
  reserve="$(asc POST /v1/appScreenshots "$(jq -nc --arg name "$name" --argjson size "$size" --arg set "$set_id" '{
    data: {
      type: "appScreenshots",
      attributes: {fileName: $name, fileSize: $size},
      relationships: {appScreenshotSet: {data: {type: "appScreenshotSets", id: $set}}}
    }
  }')")"
  shot_id="$(printf '%s' "$reserve" | jq -r '.data.id')"
  python3 - "$path" "$reserve" <<'PY'
import json, subprocess, sys
path, raw = sys.argv[1], sys.argv[2]
ops = json.loads(raw)["data"]["attributes"]["uploadOperations"]
with open(path, "rb") as handle:
    for op in ops:
        handle.seek(op["offset"])
        chunk = handle.read(op["length"])
        cmd = ["curl", "-g", "-sS", "-o", "/dev/null", "-w", "%{http_code}", "-X", op["method"], "--data-binary", "@-"]
        for header in op.get("requestHeaders") or []:
            cmd.extend(["-H", f"{header['name']}: {header['value']}"])
        cmd.append(op["url"])
        result = subprocess.run(cmd, input=chunk, capture_output=True)
        code = result.stdout.decode().strip()
        if not code.startswith("2"):
            sys.stderr.write(result.stderr.decode())
            raise SystemExit(f"upload {op['url']} returned HTTP {code}")
PY
  asc PATCH "/v1/appScreenshots/${shot_id}" "$(jq -nc --arg id "$shot_id" --arg sum "$checksum" '{
    data: {type: "appScreenshots", id: $id, attributes: {uploaded: true, sourceFileChecksum: $sum}}
  }')" >/dev/null
}

for path in "${files[@]}"; do
  upload_one "$path"
done

echo "Uploaded ${#files[@]} screenshots to $DISPLAY_TYPE."
