param([Parameter(Mandatory)][string]$InstallerPath)

$ErrorActionPreference = 'Stop'
$msi = (Resolve-Path -LiteralPath $InstallerPath).Path
$installed = Join-Path $env:LOCALAPPDATA 'Programs\Code by Kulmedia\Kamals PC App'
$program = Join-Path $installed 'KamalsPCApp.exe'
$shortcut = Join-Path ([Environment]::GetFolderPath('Programs')) 'Kamals PC App.lnk'
$registration = 'HKCU:\Software\Code by Kulmedia\Kamals PC App'
$logs = if ($env:RUNNER_TEMP) { $env:RUNNER_TEMP } else { $env:TEMP }

if ((Test-Path -LiteralPath $installed) -or (Test-Path -LiteralPath $shortcut) -or (Test-Path -LiteralPath $registration)) {
    throw 'Use a disposable Windows user or runner with no previous Kamals PC App installation.'
}

function Invoke-Msi([string]$operation, [string]$logName) {
    $log = Join-Path $logs $logName
    $arguments = "$operation `"$msi`" /qn /norestart /l*v `"$log`""
    $process = Start-Process -FilePath 'msiexec.exe' -ArgumentList $arguments -Wait -PassThru
    if ($process.ExitCode -ne 0) { throw "Windows Installer returned $($process.ExitCode). Log: $log" }
}

Invoke-Msi '/i' 'kamals-pc-install.log'
try {
    if (!(Test-Path -LiteralPath $program -PathType Leaf) -or !(Test-Path -LiteralPath $shortcut -PathType Leaf)) {
        throw 'The executable or the per-user Start menu shortcut is missing.'
    }
    $entry = (Get-ItemProperty -LiteralPath $registration -Name InstallDirectory).InstallDirectory
    if ($entry.TrimEnd('\') -ne $installed) { throw "Unexpected per-user install location: $entry" }

    $start = New-Object System.Diagnostics.ProcessStartInfo
    $start.FileName = $program
    $start.Arguments = '--mcp'
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardInput = $true
    $start.RedirectStandardOutput = $true
    $companion = [Diagnostics.Process]::Start($start)
    try {
        $request = [Text.Encoding]::UTF8.GetBytes('{"jsonrpc":"2.0","id":1,"method":"tools/list"}' + "`n")
        $inputStream = $companion.StandardInput.BaseStream
        $inputStream.Write($request, 0, $request.Length)
        $inputStream.Dispose()
        $reply = $companion.StandardOutput.ReadToEndAsync()
        if (!$companion.WaitForExit(5000) -or !$reply.Wait(1000) -or $companion.ExitCode -ne 0) {
            throw 'Installed MCP companion did not exit cleanly.'
        }
        $response = ConvertFrom-Json -InputObject $reply.Result.Trim()
        $names = @($response.result.tools | ForEach-Object { $_.name })
        if ($names.Count -ne 2 -or 'sharing_status' -notin $names -or 'read_snapshot' -notin $names) {
            throw "Installed executable did not expose the expected read-only tools. Protocol reply: $($reply.Result.Trim())"
        }
    } finally {
        if (!$companion.HasExited) { $companion.Kill() }
        $companion.Dispose()
    }
    'Per-user installation, shortcut and installed executable checks passed.'
} finally {
    Invoke-Msi '/x' 'kamals-pc-uninstall.log'
}
if ((Test-Path -LiteralPath $program) -or (Test-Path -LiteralPath $shortcut) -or (Test-Path -LiteralPath $registration)) {
    throw 'Uninstall left an app-owned executable, shortcut or registry entry.'
}
'Per-user uninstall checks passed.'
