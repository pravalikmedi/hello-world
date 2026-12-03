#!/usr/bin/env bash
# Phase 1 — find the NAS, NVR and cameras on the LAN. READ-ONLY ping/port scan of YOUR OWN subnet.
# Usage: bash scripts/discovery/network_scan.sh 192.168.1.0/24   (or set LAN_CIDR in .env)
set -u
cd "$(dirname "$0")/../.."
[ -f .env ] && set -a && . ./.env && set +a
CIDR="${1:-${LAN_CIDR:-}}"; : "${CIDR:?Pass the LAN range, e.g. 192.168.1.0/24}"
command -v nmap >/dev/null || { echo "Install nmap first (sudo apt install nmap)"; exit 1; }
OUT="discovery-output/network_scan_$(date +%Y%m%d_%H%M%S).txt"

{
echo "== Hosts with NAS/NVR/camera ports open on $CIDR =="
echo "  5000/5001 = Synology DSM   554 = RTSP (NVR/camera)   35000/9000 = Lorex client/media   80/443 = web UI"
sudo nmap -n -p 80,443,554,5000,5001,9000,35000 --open "$CIDR" | grep -E 'Nmap scan report|open|MAC Address'
echo
echo "== Vendor lookup (MAC OUI) — look for Synology, Lorex, Dahua, Hangzhou =="
sudo nmap -sn "$CIDR" | grep -E 'Nmap scan report|MAC Address' | paste - - 2>/dev/null \
  | grep -Ei 'synology|lorex|dahua|hangzhou|zhejiang|flir|simplisafe' || echo "(no vendor matches; check full output with: sudo nmap -sn $CIDR)"
} | tee "$OUT"
echo; echo "Saved to $OUT"
