#Requires -Version 5.1
#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Sets up Jellyfin on a Windows PC so two Roku TVs can play the same video together.
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\setup.ps1
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\setup.ps1 -MediaPath D:\Videos -KeepAwake
#>
[CmdletBinding()]
param(
    [ValidateNotNullOrEmpty()][string]$MediaPath = 'C:\JellyfinMedia',  # where the videos go
    [switch]$SkipTailscale,   # do not install Tailscale (no remote management)
    [switch]$KeepAwake        # stop the PC sleeping while it is plugged in
)

$ErrorActionPreference = 'Stop'
$port = 8096
$ruleName = 'TwoTV-Jellyfin-8096'

function Test-JellyfinPort {
    $client = New-Object System.Net.Sockets.TcpClient
    try { $client.Connect('127.0.0.1', $port); return $true }
    catch { return $false }
    finally { $client.Dispose() }
}

function Install-WingetPackage([string]$Id) {
    winget list --id $Id -e --source winget --accept-source-agreements --disable-interactivity | Out-Null
    if ($LASTEXITCODE -eq 0) { Write-Host "$Id is already installed."; return }
    Write-Host "Installing $Id ..."
    # Agreements are left for the person at the PC to accept.
    winget install --id $Id -e --source winget
    if ($LASTEXITCODE -ne 0) { throw "Installing $Id failed (winget exit code $LASTEXITCODE)." }
}

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    throw 'winget was not found. Install "App Installer" from the Microsoft Store, then run this again.'
}

Write-Host "`n[1/5] Installing programs"
Install-WingetPackage 'Jellyfin.Server'
if (-not $SkipTailscale) { Install-WingetPackage 'Tailscale.Tailscale' }

Write-Host "`n[2/5] Preparing the video folder: $MediaPath"
New-Item -ItemType Directory -Path $MediaPath -Force | Out-Null
# Jellyfin's Windows service runs as NETWORK SERVICE (S-1-5-20). Give it read-only access.
icacls $MediaPath /grant '*S-1-5-20:(OI)(CI)RX' | Out-Null
if ($LASTEXITCODE -ne 0) { throw "Could not set permissions on $MediaPath." }

Write-Host "`n[3/5] Waiting for Jellyfin to start"
$deadline = (Get-Date).AddSeconds(90)
while (-not (Test-JellyfinPort)) {
    if ((Get-Date) -gt $deadline) {
        throw "Jellyfin is not answering on port $port. Open Jellyfin from the Start menu, then run this again."
    }
    Start-Sleep -Seconds 3
}

Write-Host "`n[4/5] Create the admin account"
Write-Host "Your browser will open Jellyfin. Finish its setup pages with a strong password."
Write-Host "When it asks for a library, choose 'Home Videos and Photos' and the folder $MediaPath"
Start-Process "http://localhost:$port"
Read-Host 'Press Enter here once the Jellyfin setup pages are finished' | Out-Null

Write-Host "`n[5/5] Letting the TVs connect"
# Only this local network and Tailscale addresses are allowed in.
Get-NetFirewallRule -Name $ruleName -ErrorAction SilentlyContinue | Remove-NetFirewallRule
New-NetFirewallRule -Name $ruleName -DisplayName 'Jellyfin for the TVs (local network and Tailscale)' `
    -Direction Inbound -Action Allow -Protocol TCP -LocalPort $port `
    -RemoteAddress @('LocalSubnet', '100.64.0.0/10') | Out-Null

if ($KeepAwake) {
    powercfg /change standby-timeout-ac 0
    if ($LASTEXITCODE -ne 0) { Write-Warning 'Could not change the sleep setting.' }
}

Write-Host "`nDone. In JellyRock on each TV, enter this server address:" -ForegroundColor Green
Get-NetIPConfiguration |
    Where-Object { $_.IPv4DefaultGateway -and $_.NetAdapter.Status -eq 'Up' } |
    ForEach-Object {
        foreach ($ip in $_.IPv4Address) {
            Write-Host "  http://$($ip.IPAddress):$port   ($($_.InterfaceAlias), MAC $($_.NetAdapter.MacAddress))"
        }
    }
Write-Host 'Reserve that address for this PC in your router so it does not change.'
if (-not $SkipTailscale) { Write-Host 'Next, open Tailscale from the Start menu and sign in with your own account.' }
