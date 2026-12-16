param(
    [string]$BuildDirectory = 'bin',
    [string]$ArchivePath = 'bin/Kamals-PC-App-Windows-11-Portable-Preview.zip',
    [string]$LicensePath = ''
)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
if (!$LicensePath) { $LicensePath = Join-Path (Split-Path -Parent $root) 'LICENSE' }
$executable = Join-Path (Join-Path $root $BuildDirectory) 'KamalsPCApp.exe'
if (!(Test-Path -LiteralPath $executable -PathType Leaf)) {
    throw "Build Kamals PC App before creating the portable ZIP."
}
$archive = [IO.Path]::GetFullPath((Join-Path $root $ArchivePath))
$archiveParent = Split-Path -Parent $archive
[IO.Directory]::CreateDirectory($archiveParent) | Out-Null
$staging = Join-Path $archiveParent ('.pcapp-package-' + [Guid]::NewGuid().ToString('N'))
[IO.Directory]::CreateDirectory($staging) | Out-Null
$temporaryArchive = Join-Path $archiveParent ([Guid]::NewGuid().ToString('N') + '.zip')
$backupArchive = $temporaryArchive + '.bak'
$expectedFiles = @('KamalsPCApp.exe','LICENSE.txt','README.txt','SHA256SUMS.txt')
try {
    Copy-Item -LiteralPath $executable -Destination $staging
    Copy-Item -LiteralPath $LicensePath -Destination (Join-Path $staging 'LICENSE.txt')
    @"
Kamals PC App - Windows 11 x64 portable preview
Code by Kulmedia - MIT

Extract the ZIP and double-click KamalsPCApp.exe. Quit any older preview first,
including an app running in the notification area. No installer is included.

Overview: Dashboard/Cockpit, Pause and Refresh.
Network: user-started connection check against Cloudflare.
Health: on-demand battery power, remaining energy and runtime estimate.
Sensors: available readings depend on Windows, hardware and drivers.
Settings: local history saving and tray monitoring are optional and start off.

Source and current limits:
https://github.com/kulmedia/kamals-mac-app/tree/windows-11/windows
"@ | Set-Content -LiteralPath (Join-Path $staging 'README.txt') -Encoding UTF8
    $binaryHash = (Get-FileHash -LiteralPath (Join-Path $staging 'KamalsPCApp.exe') -Algorithm SHA256).Hash.ToLowerInvariant()
    "$binaryHash  KamalsPCApp.exe" | Set-Content -LiteralPath (Join-Path $staging 'SHA256SUMS.txt') -Encoding ASCII
    $paths = $expectedFiles | ForEach-Object { Join-Path $staging $_ }
    Compress-Archive -LiteralPath $paths -DestinationPath $temporaryArchive
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::OpenRead($temporaryArchive)
    try {
        $names = @($zip.Entries | ForEach-Object FullName)
        if ($names.Count -ne 4 -or @($expectedFiles | Where-Object { $_ -notin $names }).Count -ne 0) {
            throw 'Unexpected package contents.'
        }
        $stream = $zip.GetEntry('KamalsPCApp.exe').Open()
        $sha = [Security.Cryptography.SHA256]::Create()
        try { $verified = [BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-','').ToLowerInvariant() }
        finally { $sha.Dispose(); $stream.Dispose() }
        if ($verified -ne $binaryHash) { throw 'Packaged executable checksum mismatch.' }
    } finally { $zip.Dispose() }

    if ([IO.File]::Exists($archive)) { [IO.File]::Replace($temporaryArchive, $archive, $backupArchive) }
    else { [IO.File]::Move($temporaryArchive, $archive) }
    Get-FileHash -LiteralPath $archive -Algorithm SHA256
} finally {
    foreach ($file in $expectedFiles) {
        $stagedFile = Join-Path $staging $file
        if ([IO.File]::Exists($stagedFile)) { [IO.File]::Delete($stagedFile) }
    }
    if ([IO.File]::Exists($temporaryArchive)) { [IO.File]::Delete($temporaryArchive) }
    if ([IO.File]::Exists($backupArchive)) { [IO.File]::Delete($backupArchive) }
    [IO.Directory]::Delete($staging)
}
