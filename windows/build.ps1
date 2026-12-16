param([switch]$Test, [string]$CaptureDirectory, [string]$BuildDirectory = 'bin')
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$framework = Join-Path $env:windir 'Microsoft.NET\Framework64\v4.0.30319'
$compiler = Join-Path $framework 'csc.exe'
$build = New-Item -Force -ItemType Directory (Join-Path $root $BuildDirectory)
$refs = @('PresentationFramework','PresentationCore','WindowsBase') |
    ForEach-Object { '/reference:' + (Join-Path $framework "WPF\$_.dll") }
$refs += @('/reference:System.Web.Extensions.dll', '/reference:System.Drawing.dll', '/reference:System.Management.dll', '/reference:System.Windows.Forms.dll', '/reference:System.Net.Http.dll', ('/reference:' + (Join-Path $framework 'System.Xaml.dll')))
$sources = @('App.cs','Collector.cs','Sharing.cs','Hardware.cs','MonitorPages.cs','LocalHistory.cs','Tray.cs','Cockpit.cs') | ForEach-Object { Join-Path $root $_ }
if ($Test) {
    $target = Join-Path $build.FullName 'WindowsMonitor.Tests.exe'
    & $compiler /nologo /optimize+ /platform:x64 /target:exe /main:Kulmedia.WindowsMonitor.Tests "/out:$target" @refs @sources (Join-Path $root 'Tests.cs')
    if ($LASTEXITCODE) { throw 'Test compilation failed.' }
    if ($CaptureDirectory) { & $target $CaptureDirectory } else { & $target }
    if ($LASTEXITCODE) { throw 'Tests failed.' }
} else {
    $target = Join-Path $build.FullName 'KamalsPCApp.exe'
    & $compiler /nologo /optimize+ /platform:x64 /target:winexe "/out:$target" @refs @sources
    if ($LASTEXITCODE) { throw 'Build failed.' }
    Get-Item -LiteralPath $target
}
