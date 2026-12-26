#Requires -Version 5.1
#Requires -RunAsAdministrator
# Closes the firewall opening made by setup.ps1. Your videos and installed programs are not touched.
$ErrorActionPreference = 'Stop'
Get-NetFirewallRule -Name 'TwoTV-Jellyfin-8096' -ErrorAction SilentlyContinue | Remove-NetFirewallRule
Write-Host 'Firewall rule removed.'
Write-Host 'To finish, uninstall Jellyfin Server and Tailscale in Settings > Apps.'
Write-Host 'If you used -KeepAwake, turn sleep back on in Settings > System > Power.'
