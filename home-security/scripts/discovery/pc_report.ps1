# Phase 1 — AI PC hardware report (Windows). READ-ONLY: changes nothing.
# Usage (PowerShell): powershell -ExecutionPolicy Bypass -File scripts\discovery\pc_report.ps1
$root = Resolve-Path "$PSScriptRoot\..\.."
$out  = Join-Path $root ("discovery-output\pc_report_{0}.txt" -f (Get-Date -Format yyyyMMdd_HHmmss))
Start-Transcript -Path $out | Out-Null
function Sec($t) { Write-Output "`n===== $t =====" }
function Have($c) { [bool](Get-Command $c -ErrorAction SilentlyContinue) }

Sec "OS";   Get-CimInstance Win32_OperatingSystem | Select-Object Caption, Version, BuildNumber | Format-List
Sec "CPU";  Get-CimInstance Win32_Processor | Select-Object Name, NumberOfCores, NumberOfLogicalProcessors | Format-List
Sec "RAM";  "{0:N1} GB" -f ((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
Sec "DISK"; Get-Volume | Where-Object DriveLetter | Select-Object DriveLetter, FileSystem, @{n='SizeGB';e={[int]($_.Size/1GB)}}, @{n='FreeGB';e={[int]($_.SizeRemaining/1GB)}} | Format-Table
Sec "GPU";  Get-CimInstance Win32_VideoController | Select-Object Name, DriverVersion | Format-List

Sec "NVIDIA"
if (Have nvidia-smi) {
  nvidia-smi --query-gpu=name,driver_version,memory.total,memory.used,compute_cap --format=csv
  "Processes using VRAM:"; nvidia-smi --query-compute-apps=pid,process_name,used_memory --format=csv
} else { "nvidia-smi NOT found" }

Sec "WSL2"; wsl --status 2>&1; wsl -l -v 2>&1

Sec "DOCKER"
if (Have docker) {
  docker --version; docker compose version
  "GPU-in-container test:"; docker run --rm --gpus all ubuntu:22.04 nvidia-smi -L 2>&1 | Select-Object -Last 3
  docker ps --format "table {{.Names}}`t{{.Image}}`t{{.Ports}}`t{{.Status}}"
} else { "Docker NOT installed" }

Sec "TOOLS"; foreach ($t in 'ffprobe','ffmpeg','nmap','git','tailscale') { "{0,-10} {1}" -f $t, $(if (Have $t) {'ok'} else {'MISSING'}) }
Sec "NETWORK"; Get-NetIPConfiguration | Where-Object IPv4DefaultGateway | Select-Object InterfaceAlias, @{n='IP';e={$_.IPv4Address.IPAddress}}, @{n='Gateway';e={$_.IPv4DefaultGateway.NextHop}} | Format-List
Sec "POWER / SLEEP"; powercfg /query SCHEME_CURRENT SUB_SLEEP STANDBYIDLE | Select-String 'Current AC'
"(0x00000000 = never sleep on AC, which is what we want)"

Stop-Transcript | Out-Null
"Report saved to $out"
