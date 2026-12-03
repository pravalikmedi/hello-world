# Phase 1: discovery and plan

Status: **scripts ready, discovery not yet run.** The scripts must run on the AI PC, which is on the same LAN as the NAS and NVR.

## 1. Discovery steps (run on the AI PC, in this folder)

| # | Step | Command | What it finds |
|---|------|---------|---------------|
| 0 | Create your secrets file | `cp .env.example .env`, then edit it | Fill in what you know. Leave unknown IPs blank. |
| 1 | PC hardware | Ubuntu: `bash scripts/discovery/pc_report.sh`<br>Windows: `powershell -ExecutionPolicy Bypass -File scripts\discovery\pc_report.ps1` | OS, CPU, RAM, GPU, VRAM, current VRAM users (LLMs), Docker, NVIDIA Container Toolkit, sleep settings |
| 2 | Find devices | `bash scripts/discovery/network_scan.sh 192.168.x.0/24` | NAS IP (port 5000), NVR IP (port 554 / Lorex vendor) |
| 3 | NAS inventory | `bash scripts/discovery/nas_report.sh` | DSM version, RAM, existing containers and ports, and whether 1883 and 8123 are free |
| 4 | Camera streams | `bash scripts/discovery/rtsp_probe.sh` | Working main and sub RTSP URLs for every channel, with codec, resolution and fps |

Every script is **read-only**. Output goes to `discovery-output/`, which git ignores. The RTSP results never contain the password.

## 2. Target architecture

```
                  Internet (primary ISP + T-Mobile LTE failover)
                        │  outbound only, no open ports
   ┌────────────────────┼───────────────────────────────────────────┐
   │ LAN                │                                           │
   │  SimpliSafe base ──┘ (cloud API)   Noonlight / Twilio / push   │
   │                                                                │
   │  Lorex NVR ──RTSP substreams──► AI PC: Frigate (GPU, <2 GB)    │
   │  (24/7 recording, unchanged)          │ MQTT     │ event clips │
   │                                       ▼          ▼  (NFS/SMB)  │
   │                       Synology DS218+: Mosquitto, Home Assistant │
   │                       (Alarmo, SimpliSafe, Frigate, Noonlight)  │
   └────────────────────────────────────────────────────────────────┘
```

Planned ports on the NAS: **1883** (MQTT, password required) and **8123** (HA). `nas_report.sh` checks both before anything is installed.

## 3. Findings so far (from research, before touching hardware)

1. **SimpliSafe Secret Alerts need a paid SimpliSafe plan.** Your spec uses Secret Alerts to speed up the 30-second polling. With no plan, that option is not available. Two choices:
   - (a) Rely on the integration's real-time websocket events (alarm triggered, entry delay, arm and disarm) plus 30-second sensor polling.
   - (b) Buy SimpliSafe's cheapest self-monitoring plan.

   I'll measure the real trigger latency in Phase 2 before you decide.
2. **The SimpliSafe integration on a free plan may not work.** HA's docs say the free plan works. Some users report entities only appearing on a paid plan. Phase 2 tests this first, because the whole alarm depends on it.
3. **DS218+ RAM.** It ships with 2 GB. HA (about 400–700 MB), Mosquitto (about 10 MB) and your existing containers may not fit. `nas_report.sh` shows free RAM. A RAM upgrade may be advisable.
4. **Frigate on NVIDIA.** The plan is the `stable-tensorrt` image with the ONNX detector and a small YOLO model. That should stay well under 2 GB of VRAM, and I'll measure it with `nvidia-smi` in Phase 3. If the PC runs Windows, Frigate runs through Docker Desktop with WSL2, and the PC needs a UPS plus auto-login so it recovers after a power cut.
5. **Twilio SMS to US numbers needs A2P 10DLC registration** (a one-time form and a small fee) before texts are delivered. Voice calls don't need it. Start that registration early because approval takes days.
6. **Noonlight.** Dispatch uses the HACS `noonlight` integration with a sandbox token from Noonlight's developer portal. Nothing points at production until you approve it in writing.
7. **Single points of failure.** If HA or the NAS is down, Noonlight dispatch can't happen. The SimpliSafe siren still sounds on its own. Recommendation: put the NAS, the router/modem and the LTE router on a UPS. Phase 6 tests this.

## 4. Open questions (asked one at a time)

1. Is the AI PC running Windows or Ubuntu? *(the pc_report script answers this)*
2. Tailscale or Nabu Casa for remote access?
3. Lorex NVR model and camera count *(can be read from the NVR sticker or its web UI)*
4. Router model, and which LTE dual-WAN device you plan to use
5. Family phone numbers and names for Twilio (go into `secrets.yaml` only)
6. Your Noonlight developer account / sandbox token status
7. Which cameras cover the "perimeter" (for zones in Phase 3)
