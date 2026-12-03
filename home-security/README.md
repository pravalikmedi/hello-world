# Home security: Home Assistant + Frigate + SimpliSafe + Lorex + Noonlight

Self-hosted monitoring, built in phases. Each phase stops for approval.

| Phase | Scope | Status |
|-------|-------|--------|
| 1 | Discovery: hardware, RTSP, NAS inventory, plan | Scripts ready; waiting to run on the AI PC |
| 2 | Mosquitto + Home Assistant on the NAS, SimpliSafe | — |
| 3 | Frigate on the AI PC (GPU), NAS clip share, zones | — |
| 4 | MQTT link, Alarmo, notifications, Twilio | — |
| 5 | Noonlight (**sandbox only**), end-to-end alarm tests | — |
| 6 | Failure tests: LTE, Frigate down, reboot, power cut | — |
| 7 | `RUNBOOK.md` | — |

Start here: [docs/PHASE1_PLAN.md](docs/PHASE1_PLAN.md)

## Rules baked into this repo
- The system never dials 911. Emergency dispatch goes only through Noonlight, and only in sandbox mode until it's explicitly approved.
- Secrets live in `.env` / `secrets.yaml`, and git ignores both.
- No ports are opened on the router. Remote access is Tailscale or Nabu Casa.
- Discovery scripts are read-only. Nothing on the NAS or PC is deleted or overwritten without asking.
