#!/usr/bin/env bash
# Phase 1 — install the small tools the discovery scripts need (Ubuntu). Installs only; removes nothing.
set -eu
sudo apt-get update
sudo apt-get install -y ffmpeg nmap git pciutils openssh-client python3
echo "Done. Next: bash scripts/discovery/pc_report.sh"
