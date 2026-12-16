# Kamals PC App

**Code by Kulmedia · MIT · Windows 11 x64 development prototype**

A separate Windows edition of Kamal’s Mac App. The WPF dashboard reads local Windows data. Dashboard and Cockpit share one collector. Open a card for details and press Escape to close it. Use Inventories to refresh volume, program and printer information.

The graphite surfaces, purple and cyan accents, dark sidebar, large typography and two views follow the macOS v0.5 project. The Windows prototype has no telemetry, updater, automatic maintenance or browser runtime.

## Build and test locally

This development build targets x64 Windows 11 with .NET Framework 4.8.1. The build script uses the Windows Framework C# compiler and inbox WPF assemblies. It has no package restore or Visual Studio dependency.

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
| Paging and disk activity | Windows PDH provides language-neutral Memory pages-input/output, Paging File usage and PhysicalDisk aggregate read/write counters. Page counters include mapped-file reads/writes. Windows provider availability and permissions affect coverage. |
| Volumes | Local fixed and removable drive capacity and available bytes via DriveInfo. No network-drive traversal or file scans. Quotas can affect available bytes. |
| Installed programs | Read-only uninstall registry for machine and current user, 32-bit and 64-bit. EstimatedSize values only. Shows the 20 largest reported estimates and groups matching display names by maximum estimate. Store and portable apps can be missing. Shared files, user data and multiple same-name installations are not measured. |
| Network | .NET network-interface byte counters on matched active adapters. Virtual adapters can duplicate VPN traffic. Wi-Fi link rate where exposed. SSID, signal strength and internet speed tests are unavailable. |
| Power | GetSystemPowerStatus for AC, charge and battery presence. Missing battery or Windows unknown state is explicit. Wattage and battery health are unavailable. |
| Printers | Up to 50 visible configured printer queue names on demand. Queue presence does not establish that a physical printer is attached or online. |
| GPU and temperatures | On-demand highest reported GPU process-engine reading and firmware ACPI thermal-zone readings. The system's existing NVIDIA NVML driver library is queried for GPU utilisation, temperature, fan percentage and watts, where the driver supports them. No NVIDIA binary is bundled or installed. Thermal zones are not assigned to components. CPU package temperatures and system fan RPM remain hardware-dependent. |\n| Devices and antivirus | Present devices from Windows WMI, without device identifiers. Windows Security Center reports aggregate antivirus health when available. |

The sampler uses one background collection every five seconds and refreshes accessible process rows every third sample. It skips repeats while busy, skips minimized sampling with AI off, and retains at most 120 graph samples in memory. Inventories are user-initiated.

## Mac-style tools on Windows

Overview is the first sidebar entry. Its neon switch selects Dashboard and Cockpit. Pause stops automatic sampling. Refresh takes one reading even while paused, without publishing it to AI or adding a local-history entry. Graphs use shaded areas, labelled axes in expanded views and History, and gaps for unavailable readings. CPU temperature stays blank without a verified component sensor. Cockpit uses three ticked dials for CPU, CPU temperature and RAM. The CPU-temperature dial explicitly stays unavailable on systems without a reliable component sensor. Expanded cards stay inside the main window and close with Escape, the close button or the backdrop. The grouped sidebar brings together Overview views, activity, memory, history, alerts, hardware, inventories, diagnostics, settings and project links. History shows 1 hour, 24 hours, 7 days and 30 days, with averaged charts and raw CSV export for the selected range. Session history keeps up to 1,440 minute samples in memory. Opt-in local saving makes up to 30 days and 43,200 minute rows available across launches. Only numeric metrics and timestamps are stored. Saving starts off at each launch. CPU, RAM and battery alerts are opt-in, with a three-sample threshold and ten-minute cooldown. Diagnostics previews a numeric JSON export. Maintenance provides startup, folder-size and storage-provider health reviews. Folder review skips links and uses entry and time limits. Sampling can pause or continue when minimised. An opt-in Windows tray icon shows CPU and RAM in its tooltip and offers Show, Pause and Quit. An additional setting keeps the app in the tray when the main window closes.

The Updates page links to the project. Network includes a user-started, cancellable Cloudflare default-route connection check. It measures median HTTPS response time across three one-byte requests, a 5 MB download and a 1 MB generated upload, with a 30-second limit. Cloudflare receives the user's IP and request metadata. It does not select a physical Wi-Fi adapter or report loaded responsiveness. A guarded CPU load test remains unavailable without verified CPU thermal data. Battery wattage, signed updates and cache deletion remain outside this preview.

## Optional local MCP

Sharing starts off each launch. The AI connection page provides category checkboxes, Select all, Deselect all and a separate process-name checkbox. Select all leaves names off. Only selected categories are available. Process IDs, paths, program/printer lists, adapter names and addresses stay out of snapshots.

Copy the generated configuration into a client that can launch a local stdio server. The command is `KamalsPCApp.exe --mcp` using the absolute executable path. Client configuration and local-stdio support vary. The two tools are `sharing_status` and `read_snapshot`. No other tools or arbitrary arguments are accepted.

The stdio process reads approved cached data from a short-lived local snapshot with a current-user ACL. It has no sensor collector or network listener. Snapshots have a 20-second freshness limit and are written only while sharing is enabled with categories selected. Turning sharing off removes the snapshot. If removal fails, the snapshot expires within 20 seconds. Other software running under the same user account can access the local snapshot when it is open. A client can retain previously received data or send it to its model provider. This prototype has a real subprocess integration test, with individual AI-client compatibility pending.

## Installation plan

Use the x64 executable as a local developer build. No installer or elevated component is needed for this test. Before distribution, validate a signed portable ZIP and a per-user installer on a clean Windows 11 x64 standard-user account. Test install, launch, upgrade, rollback and uninstall, with no automatic startup, elevated service or driver. Verify stdio executable discovery after install and upgrade. Publish SHA-256 checksums and Windows-specific release assets only after validation. Evaluate ARM64 separately. See [VALIDATION.md](VALIDATION.md) for the validation method and provider research.

On **Health**, use **Read battery power, runtime and cycles** for a one-off Windows battery report. It can show remaining energy, battery charging or discharging watts, and a Windows runtime estimate. Driver support varies and charger wattage remains unavailable.

For a repeatable portable package, run `./package.ps1` after building and testing. It includes the executable, licence, quick-start instructions and a SHA-256 manifest, then checks the archived executable before replacing the output. An installer and signing are separate release steps.
