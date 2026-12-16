# Kamals PC App

**Code by Kulmedia · MIT · Windows 11 x64 development prototype**

A separate Windows edition of Kamal’s Mac App. The WPF dashboard reads local Windows data. Dashboard and Cockpit share one collector. Open a card for details and press Escape to close it. Use Inventories to refresh volume, program and printer information.

The graphite surfaces, purple and cyan accents, dark sidebar, large typography and two views follow the macOS v0.5 project. The Windows prototype has no telemetry, updater, persistent history, automatic maintenance or browser runtime.

## Build and test locally

This prototype targets x64 Windows 11 with .NET Framework 4.8.1. The build script uses the Windows Framework C# compiler and inbox WPF assemblies. It has no package restore or Visual Studio dependency.

```powershell
cd windows
.\build.ps1
.\build.ps1 -Test
.\bin\KamalsPCApp.exe
```

Build before running the tests. The tests launch a local WPF window and a real redirected stdio companion. If policy prevents running scripts, use an approved PowerShell or Visual Studio build workflow. This project does not change execution policy. For optional captures, pass an existing output directory with `-Test -CaptureDirectory <path>`.

## Readings and coverage

| Reading | Source and limits |
| --- | --- |
| Overall CPU | Win32 GetSystemTimes. Delta of busy and total time. Warm-up and invalid deltas are unavailable. Validated on an eight-logical-processor PC. On systems over 64 logical processors the API reports the calling thread’s processor group. |
| Processes | Accessible processes, matched by PID and start time between samples. Rows show working set and CPU where accessible. 100% means one logical core. Working sets may overlap. |
| RAM | GlobalMemoryStatusEx physical bytes. “Used” is total less available. Compare sustained low available memory and page reads with normal workload before drawing conclusions. |
| Paging and disk activity | Windows Memory pages-input/output counters and PhysicalDisk aggregate read/write bytes per second. English counter names, Windows provider availability and access affect coverage. Page counters include mapped-file reads/writes. Pagefile occupancy is unavailable. Disk rates are physical-disk totals. |
| Volumes | Local fixed and removable drive capacity and available bytes via DriveInfo. No network-drive traversal or file scans. Quotas can affect available bytes. |
| Installed programs | Read-only uninstall registry for machine and current user, 32-bit and 64-bit. EstimatedSize values only. Shows the 20 largest reported estimates and groups matching display names by maximum estimate. Store and portable apps can be missing. Shared files, user data and multiple same-name installations are not measured. |
| Network | .NET network-interface byte counters on matched active adapters. Virtual adapters can duplicate VPN traffic. Wi-Fi link rate where exposed. SSID, signal strength and internet speed tests are unavailable. |
| Power | GetSystemPowerStatus for AC, charge and battery presence. Missing battery or Windows unknown state is explicit. Wattage and battery health are unavailable. |
| Printers | Up to 50 visible configured printer queue names on demand. Queue presence does not establish that a physical printer is attached or online. |
| GPU, temperature, fans, devices, antivirus | Explicitly unavailable in this increment. An installed antivirus product would only establish presence. |

The sampler uses one background collection every five seconds and refreshes accessible process rows every third sample. It skips repeats while busy, skips minimized sampling with AI off, and retains at most 120 graph samples in memory. Inventories are user-initiated.

## Optional local MCP

Sharing starts off each launch. The AI connection page provides category checkboxes, Select all, Deselect all and a separate process-name checkbox. Select all leaves names off. Only selected categories are available. Process IDs, paths, program/printer lists, adapter names and addresses stay out of snapshots.

Copy the generated configuration into a client that can launch a local stdio server. The command is `KamalsPCApp.exe --mcp` using the absolute executable path. Client configuration and local-stdio support vary. The two tools are `sharing_status` and `read_snapshot`. No other tools or arbitrary arguments are accepted.

The stdio process reads approved cached data from a short-lived local snapshot with a current-user ACL. It has no sensor collector or network listener. Snapshots have a 20-second freshness limit and are written only while sharing is enabled with categories selected. Turning sharing off removes the snapshot. If removal fails, the snapshot expires within 20 seconds. Other software running under the same user account can access the local snapshot when it is open. A client can retain previously received data or send it to its model provider. This prototype has a real subprocess integration test, with individual AI-client compatibility pending.

## Installation plan

Use the x64 executable as a local developer build. No installer or elevated component is needed for this test. Before distribution, validate a signed portable ZIP and a per-user installer on a clean Windows 11 x64 standard-user account. Test install, launch, upgrade, rollback and uninstall, with no automatic startup, elevated service or driver. Verify stdio executable discovery after install and upgrade. Publish SHA-256 checksums and Windows-specific release assets only after validation. Evaluate ARM64 separately. See [VALIDATION.md](VALIDATION.md) for the validation method and provider research.
