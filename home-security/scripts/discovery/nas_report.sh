#!/usr/bin/env bash
# Phase 1 — Synology DS218+ report. READ-ONLY: lists, never changes containers, ports or shares.
# Run FROM THE AI PC; it SSHes into the NAS (enable SSH in DSM: Control Panel > Terminal & SNMP).
# You will be asked for your DSM password (for ssh and for sudo). Nothing is stored.
# Usage: bash scripts/discovery/nas_report.sh
set -u
cd "$(dirname "$0")/../.."
[ -f .env ] && set -a && . ./.env && set +a
: "${NAS_IP:?Set NAS_IP in .env}"; : "${NAS_SSH_USER:?Set NAS_SSH_USER in .env}"
OUT="discovery-output/nas_report_$(date +%Y%m%d_%H%M%S).txt"

ssh -t "${NAS_SSH_USER}@${NAS_IP}" 'bash -s' <<'REMOTE' | tee "$OUT"
sec() { printf '\n===== %s =====\n' "$1"; }
sec "DSM";       cat /etc.defaults/VERSION 2>/dev/null | grep -E 'productversion|buildnumber'
sec "CPU";       grep -m1 'model name' /proc/cpuinfo; nproc
sec "RAM";       free -m
sec "LOAD";      uptime
sec "VOLUMES";   df -h | grep -E 'volume|Filesystem'
sec "SHARES";    ls -1 /volume1 2>/dev/null | grep -v '^@'
sec "CONTAINERS (all, incl. stopped)"
sudo docker ps -a --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
sec "CONTAINER NETWORK MODES"
for c in $(sudo docker ps -aq); do sudo docker inspect -f '{{.Name}} {{.HostConfig.NetworkMode}} restart={{.HostConfig.RestartPolicy.Name}}' "$c"; done
sec "LISTENING TCP PORTS (host)"
sudo netstat -tlnp 2>/dev/null | awk 'NR>2{print $4, $7}' | sort -u
sec "PORTS WE PLAN TO USE — free?"
for p in 1883 8123 8883 9001; do
  if sudo netstat -tln 2>/dev/null | grep -q ":$p "; then echo "$p IN USE"; else echo "$p free"; fi
done
sec "NFS / SMB"
sudo cat /etc/exports 2>/dev/null || echo "no NFS exports"
REMOTE
echo; echo "Report saved to $OUT"
