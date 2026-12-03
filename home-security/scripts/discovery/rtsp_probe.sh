#!/usr/bin/env bash
# Phase 1 — discover and test Lorex NVR RTSP URLs (main stream + substream per channel). READ-ONLY.
# Lorex sells two NVR families with different RTSP paths; this tries both and keeps whichever answers.
# Needs: ffprobe, and NVR_IP / NVR_USER / NVR_PASS / NVR_CHANNELS in .env
# Usage: bash scripts/discovery/rtsp_probe.sh
set -u
cd "$(dirname "$0")/../.."
[ -f .env ] && set -a && . ./.env && set +a
: "${NVR_IP:?}"; : "${NVR_USER:?}"; : "${NVR_PASS:?}"; : "${NVR_CHANNELS:?}"
command -v ffprobe >/dev/null || { echo "Install ffmpeg first (sudo apt install ffmpeg)"; exit 1; }

TS=$(date +%Y%m%d_%H%M%S)
OUT="discovery-output/rtsp_probe_$TS.csv"          # contains NO password
echo "channel,stream,path,codec,width,height,fps,status" > "$OUT"

# URL-encode the password (special characters break RTSP URLs)
PASS_ENC=$(python3 -c 'import sys,urllib.parse;print(urllib.parse.quote(sys.argv[1],safe=""))' "$NVR_PASS")
BASE="rtsp://${NVR_USER}:${PASS_ENC}@${NVR_IP}:554"

# Path templates: {N}=channel number, {NN}=zero-padded. main | sub
PATTERNS=(
  "dahua|/cam/realmonitor?channel={N}&subtype=0|/cam/realmonitor?channel={N}&subtype=1"   # most current Lorex NVRs (N/NR series)
  "lnr|/ch{NN}/0|/ch{NN}/1"                                                                # older Lorex LNR/LHV series
)

probe() {  # $1=path -> prints "codec,width,height,fps" or nothing
  ffprobe -v error -rtsp_transport tcp -timeout 8000000 -select_streams v:0 \
    -show_entries stream=codec_name,width,height,avg_frame_rate -of csv=p=0 "${BASE}$1" 2>/dev/null | head -n1
}

# 1) Figure out which family this NVR speaks, using channel 1
FAMILY=""
for row in "${PATTERNS[@]}"; do
  IFS='|' read -r name main sub <<<"$row"
  p=${main//\{N\}/1}; p=${p//\{NN\}/01}
  echo "Trying $name pattern on channel 1 ..."
  if [ -n "$(probe "$p")" ]; then FAMILY=$row; echo "  -> works"; break; fi
done
[ -z "$FAMILY" ] && { echo "No known pattern answered. Check NVR_IP/credentials, and that RTSP is enabled on the NVR (Settings > Network)."; exit 1; }
IFS='|' read -r name main sub <<<"$FAMILY"

# 2) Probe every channel, main + sub
for ((c=1; c<=NVR_CHANNELS; c++)); do
  nn=$(printf '%02d' "$c")
  for kind in main sub; do
    tpl=$([ $kind = main ] && echo "$main" || echo "$sub")
    p=${tpl//\{N\}/$c}; p=${p//\{NN\}/$nn}
    r=$(probe "$p")
    if [ -n "$r" ]; then
      IFS=, read -r codec w h fps <<<"$r"
      fps=$(python3 -c "f='$fps'.split('/');print(round(int(f[0])/int(f[1]),1) if len(f)==2 and int(f[1]) else f[0])")
      echo "$c,$kind,$p,$codec,$w,$h,$fps,OK" | tee -a "$OUT"
    else
      echo "$c,$kind,$p,,,,,FAIL" | tee -a "$OUT"
    fi
  done
done

echo
echo "Pattern: $name   Results: $OUT  (passwords are not written to the file)"
echo "Tip: Frigate detection works best on a substream of ~640x360 to 1280x720 at 5 fps."
