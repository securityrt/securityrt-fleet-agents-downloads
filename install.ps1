#requires -Version 5.1
[CmdletBinding()]
param(
    [string]$HubUrl = ([Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('d3NzOi8vZmxlZXQuc2VjdXJpdHlydC5jb20vYXBpL2ZsZWV0L3dz'))),
    [string]$Token = $env:SECURITYRT_AGENT_TOKEN,
    [ValidatePattern('^(latest|v\d+\.\d+\.\d+)$')][string]$ReleaseVersion = 'latest',
    [ValidateRange(1,86400)][int]$HeartbeatInterval = 30,
    [string]$TaskName = '\SecurityRT\FleetAgentPS1',
    [string]$AgentId,
    [string]$Config,
    [string]$InstallDirectory,
    [switch]$NoStart,
    [switch]$NoAutostart
)
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
$repository = 'securityrt/securityrt-fleet-agents-downloads'
$asset = 'Fleet-Agent-PowerShell.zip'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
if (-not $Token) { throw 'Informe -Token ou SECURITYRT_AGENT_TOKEN.' }
if ($ReleaseVersion -eq 'latest') {
    $request = [Net.HttpWebRequest]::Create('https://github.com/' + $repository + '/releases/latest')
    $request.Method = 'HEAD'; $request.Timeout = 30000; $request.AllowAutoRedirect = $true
    $response = $request.GetResponse()
    try { $uri = $response.ResponseUri } finally { $response.Dispose() }
    $pattern = '^/' + [regex]::Escape($repository) + '/releases/tag/(v\d+\.\d+\.\d+)$'
    if ($uri.Scheme -ne 'https' -or $uri.Host -ne 'github.com' -or $uri.AbsolutePath -notmatch $pattern) { throw 'Destino da Release inesperado.' }
    $ReleaseVersion = $Matches[1]
}
$temporary = Join-Path ([IO.Path]::GetTempPath()) ('securityrt-install-' + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($temporary)
try {
    $base = 'https://github.com/' + $repository + '/releases/download/' + $ReleaseVersion + '/'
    $manifestPath = Join-Path $temporary 'SHA256SUMS.txt'
    $archivePath = Join-Path $temporary $asset
    Invoke-WebRequest -UseBasicParsing -Uri ($base + 'SHA256SUMS.txt') -OutFile $manifestPath
    $checksum = @()
    foreach ($line in [IO.File]::ReadAllLines($manifestPath)) {
        if ($line -match '^([0-9a-fA-F]{64})\s+\*?Fleet-Agent-PowerShell\.zip$') { $checksum += $Matches[1].ToLowerInvariant() }
    }
    if ($checksum.Count -ne 1) { throw 'Checksum do pacote ausente ou duplicado no manifesto.' }
    Invoke-WebRequest -UseBasicParsing -Uri ($base + $asset) -OutFile $archivePath
    if ((Get-FileHash -LiteralPath $archivePath -Algorithm SHA256).Hash.ToLowerInvariant() -cne $checksum[0]) { throw 'SHA-256 do pacote nao coincide; instalacao cancelada.' }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::OpenRead($archivePath)
    $names = @('Fleet-Agent-PS1/Fleet-Agent.ps1','Fleet-Agent-PS1/LEIA-ME.txt','Fleet-Agent-PS1/SHA256.json')
    try {
        $actual = @($zip.Entries | ForEach-Object { $_.FullName })
        if ($actual.Count -ne $names.Count -or (Compare-Object ($actual | Sort-Object) ($names | Sort-Object))) { throw 'Conteudo inesperado no pacote.' }
        foreach ($entry in $zip.Entries) {
            $target = Join-Path $temporary ([IO.Path]::GetFileName($entry.FullName))
            $inputStream = $entry.Open(); $outputStream = [IO.File]::Create($target)
            try { $inputStream.CopyTo($outputStream) } finally { $inputStream.Dispose(); $outputStream.Dispose() }
        }
    } finally { $zip.Dispose() }
    $hashes = Get-Content -LiteralPath (Join-Path $temporary 'SHA256.json') -Raw | ConvertFrom-Json
    foreach ($name in @('Fleet-Agent.ps1','LEIA-ME.txt')) {
        $expected = [string]$hashes.$name
        if ((Get-FileHash -LiteralPath (Join-Path $temporary $name) -Algorithm SHA256).Hash.ToLowerInvariant() -cne $expected) { throw ('Checksum interno incorreto: ' + $name) }
    }
    $parameters = @{ HubUrl=$HubUrl; Token=$Token; HeartbeatInterval=$HeartbeatInterval; TaskName=$TaskName; NoStart=$NoStart.IsPresent; NoAutostart=$NoAutostart.IsPresent }
    if ($AgentId) { $parameters.AgentId=$AgentId }
    if ($Config) { $parameters.Config=$Config }
    if ($InstallDirectory) { $parameters.InstallDirectory=$InstallDirectory }
    Write-Host ('Release ' + $ReleaseVersion + ': pacote verificado.')
    & (Join-Path $temporary 'Fleet-Agent.ps1') install @parameters
} finally {
    Remove-Item -LiteralPath $temporary -Recurse -Force
}
