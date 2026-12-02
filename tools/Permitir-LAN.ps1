param(
    [ValidateRange(1024, 65535)]
    [int]$Puerto = 24680
)

$ErrorActionPreference = 'Stop'
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = [Security.Principal.WindowsPrincipal]::new($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Abre PowerShell como administrador y vuelve a ejecutar Permitir-LAN.ps1.'
}

$game = Get-Item -LiteralPath (Join-Path $PSScriptRoot 'ColombWar.exe')
$sha256 = [Security.Cryptography.SHA256]::Create()
try {
    $pathToken = [BitConverter]::ToString($sha256.ComputeHash(
        [Text.Encoding]::UTF8.GetBytes($game.FullName.ToLowerInvariant()))).Replace('-', '')
} finally {
    $sha256.Dispose()
}
$ruleName = "ColombWar-LAN-$($pathToken.Substring(0, 16))"
$ports = @('24679', $Puerto.ToString()) | Select-Object -Unique
$settings = @{
    Direction = 'Inbound'
    Action = 'Allow'
    Profile = 'Private', 'Public'
    Program = $game.FullName
    Protocol = 'UDP'
    LocalPort = $ports
    RemoteAddress = 'LocalSubnet', '100.64.0.0/10'
}
if (Get-NetFirewallRule -Name $ruleName -ErrorAction SilentlyContinue) {
    Set-NetFirewallRule -Name $ruleName @settings -Enabled True | Out-Null
} else {
    New-NetFirewallRule -Name $ruleName -DisplayName "ColombWar LAN ($($game.Directory.Name))" @settings | Out-Null
}
Write-Output "ColombWar puede recibir UDP por los puertos $($ports -join ', ') desde la LAN o la red privada 100.64/10."
