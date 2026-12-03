#!/usr/bin/env bash
# Phase 1 — AI PC hardware report (Ubuntu/Linux). READ-ONLY: changes nothing.
# Usage: bash scripts/discovery/pc_report.sh
set -u
cd "$(dirname "$0")/../.."
OUT="discovery-output/pc_report_$(date +%Y%m%d_%H%M%S).txt"
exec > >(tee "$OUT") 2>&1

sec() { printf '\n===== %s =====\n' "$1"; }
have() { command -v "$1" >/dev/null 2>&1; }

sec "OS";        cat /etc/os-release 2>/dev/null | grep -E '^(PRETTY_NAME|VERSION_ID)='; uname -r
sec "CPU";       lscpu | grep -E 'Model name|^CPU\(s\)|Thread|Core|Socket'
sec "RAM";       free -h
sec "DISK";      df -h -x tmpfs -x devtmpfs -x squashfs
sec "GPU (PCI)"; lspci 2>/dev/null | grep -Ei 'vga|3d|display' || echo "lspci not available"

sec "NVIDIA"
if have nvidia-smi; then
  nvidia-smi --query-gpu=name,driver_version,memory.total,memory.used,compute_cap --format=csv
  echo; echo "Processes currently using VRAM (e.g. local LLMs):"
  nvidia-smi --query-compute-apps=pid,process_name,used_memory --format=csv
else
  echo "nvidia-smi NOT found (no NVIDIA driver, or non-NVIDIA GPU)"
fi

sec "DOCKER"
if have docker; then
  docker --version; docker compose version 2>/dev/null || echo "docker compose plugin NOT found"
  echo "Runtimes: $(docker info --format '{{json .Runtimes}}' 2>/dev/null)"
  echo "Running containers:"; docker ps --format 'table {{.Names}}\t{{.Image}}\t{{.Ports}}\t{{.Status}}'
else
  echo "Docker NOT installed"
fi

sec "NVIDIA CONTAINER TOOLKIT"
if have nvidia-ctk; then nvidia-ctk --version
  if have docker; then
    echo "GPU-in-container test:"
    docker run --rm --gpus all ubuntu:22.04 nvidia-smi -L 2>&1 | tail -n 3
  fi
else echo "nvidia-ctk NOT found (NVIDIA Container Toolkit not installed)"; fi

sec "TOOLS";   for t in ffprobe ffmpeg nmap git tailscale; do printf '%-10s %s\n' "$t" "$(command -v $t || echo MISSING)"; done
sec "NETWORK"; ip -4 -br addr | grep -v '^lo'; echo "Default gateway: $(ip route | awk '/default/{print $3; exit}')"
sec "POWER / SLEEP"
systemctl is-enabled sleep.target suspend.target hibernate.target hybrid-sleep.target 2>&1
echo "(\"masked\" = sleep is disabled, which is what we want)"

echo; echo "Report saved to $OUT"
