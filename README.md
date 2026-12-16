# Kamal’s Mac App

**Know what your Mac is doing. Understand what needs attention.**

A native, open-source Mac health dashboard: Intel first, local by default, read-only with respect to system settings, with separately reviewed cache-to-Trash maintenance.

**Code by Kulmedia** · [MIT License](LICENSE) · **v0.5 development preview** · macOS 14+

## Current release: v0.5

New: Wi-Fi upload/download/latency/responsiveness testing, remembered MCP category choices (sharing always off at startup), configurable local history and CSV export, alerts, optional menu bar/background mode, manual update checking, best-effort GPU/disk metrics and separately reviewed cache-to-Trash maintenance.

Read the [v0.5 feature and privacy guide](docs/V0_5_RELEASE_GUIDE.md) for exact limits and changes that supersede older material below. Signing/notarisation and Apple silicon hardware validation remain pending. [Other-Mac build handover](docs/APPLE_SILICON_HANDOVER.md).

[Download v0.5 Intel installer](https://kulmedia.com/kamals-mac-app/downloads/Kamals-Mac-App-v0.5-Intel.pkg) · [ZIP alternative](https://kulmedia.com/kamals-mac-app/downloads/Kamals-Mac-App-v0.5-Intel.zip) · [30-page lookbook and installation manual](https://kulmedia.com/kamals-mac-app/downloads/Kamals-Mac-App-Lookbook.pdf)

[Watch the 60-second desktop explainer](https://kulmedia.com/kamals-mac-app/#explainer) — 1080p widescreen, simulated readings and staged interactions.

## Shared feature reference

Use the [Intel v0.5 baseline and cross-platform checklist](docs/CROSS_PLATFORM_FEATURE_BASELINE.md), [editable comparison CSV](docs/Platform-coverage.csv) and [requirement registry](docs/Feature-baseline-v0.5.json) for Apple silicon and Windows 11 work. Preserve feature IDs, record evidence and report gaps when a comparison is requested.

## Two dashboard views

Switch between **Dashboard**, with equal-height metric cards, and **Cockpit**, with a performance-car-inspired instrument cluster. Both show the same real readings. Click a card or its expand button for a live detail view; click outside, press Escape or choose Close to return. Dark graphite surfaces, restrained shadows, inset corners, neon purple/cyan highlights and bold readings carry through every page.

No simulated values are used in the app. Unavailable readings stay unavailable.

## Monitoring and detailed pages

| Page | Current functionality |
|---|---|
| Overview | CPU load, macOS speed limits and thermal state, highest valid sampled CPU probe, both fans, battery, RAM, storage and Wi-Fi. |
| Activity | Accessible process CPU/resident memory, top processes and named Bitdefender/Contacts observations. No quit or force-quit actions. |
| Memory | Active, wired, compressor, inactive, free, speculative and purgeable bytes; swap use; largest accessible RAM users; observational memory advice. Categories overlap and are not summed as a pressure score. |
| Sensors | Best-effort Intel SMC temperatures/fans, on-demand raw channel inventory, valid-sample min/max/average/count and last-seen timestamps since launch. |
| Storage | Home-volume capacity/free space and macOS important/opportunistic availability; chosen-folder analysis; largest encountered files. Shared APFS capacity is not summed. |
| Network | Wi-Fi transmit link rate, RSSI/noise/channel where exposed, dedicated Wi-Fi upload/download traffic, aggregate active en* traffic, user-started Wi-Fi upload/download, latency and responsiveness tests, plus a smaller 5 MB default-route estimate. |
| Devices | On-demand visible mounted volumes and USB host devices. Internal/external classification where available. Not a complete Bluetooth/Thunderbolt inventory. No serial numbers collected. |
| Programs | On-demand installed app inventory, allocated bundle size per app and measured total, largest-first sorting, search and relative size bars. Partial batches can be continued. Excludes support files and apps outside scanned folders. |
| Printers | Manual configured CUPS queue inventory and default/queue state; no jobs or configuration changes. |
| Antivirus | Known-vendor presence matching and limited process observations; does not verify active protection or assess XProtect. |
| CPU check | Optional one-worker ten-second load check with conservative sampled-temperature guards, Stop and a local report. No automatic stress testing. |
| Health | Battery condition/cycles/power, memory observations, read-only cache-size review and maintenance guidance. |
| Diagnostics | Allowlisted JSON report preview before saving. Process names/PIDs, network names/addresses, usernames, file paths, file inventories and device identifiers are omitted. Reports still contain system metrics. |
| AI connection | Optional local stdio MCP: off by default, per-category sharing, separate process-name opt-in, read-only cached snapshots. No built-in AI. |
| History | Configurable numeric minute samples, 1h/24h/7d/30d views and raw CSV export. |
| Alerts | Opt-in thresholds, three valid samples and ten-minute cooldown; optional macOS notifications. |
| Maintenance | Read-only disk/startup/backup and candidate-leftover review; separate exact-preview eligible user-cache-to-Trash action. |
| Settings | Opt-in menu bar/background mode using the same collector; local preferences. |
| Updates | Manual compatible-version checks and optional daily checks; user-controlled installer link, no silent replacement. |
| About | Code by Kulmedia, MIT licence and platform/privacy information. |

Adapter watts are macOS-reported capability, not measured consumption or an independently verified USB-C contract. A CPU speed limit does not establish its cause. CPU proximity may be substantially lower than other CPU probes. GPU temperature is separate from best-effort driver-reported GPU utilisation. GPU power and live CPU frequency remain unavailable.

## Lightweight by design

- Optimised native SwiftUI/Swift Charts build, no web runtime or third-party runtime dependencies.
- One 5-second schedule while active, AI sharing or opt-in background mode is enabled; process collection every third sample. Otherwise inactive sampling pauses. Closing quits unless optional menu bar/background mode is enabled; Quit always stops monitoring.
- Session graphs are capped at 720 points. Configurable numeric SQLite history stores one sample per minute for up to 30 days / 43,200 rows; chart queries use at most 720 averaged buckets. CSV exports raw rows. Gaps remain gaps.
- No continuous gauge animations, telemetry, privileged helper, login item or daemon.
- Folder scans, cache review, device refresh and sensor discovery are on demand. Folder analysis is capped at 20,000 entries / roughly 5 seconds, supports cancellation and labels partial results. Cache review uses a 10,000-entry / roughly 3-second cap.
- No permanent file deletion, memory purging, fan overrides, automatic repairs, account changes or system-setting writes. A separate exact-preview Maintenance flow can move selected user cache folders to Trash after confirmation. User-requested writes are reviewed diagnostic reports and, when AI sharing is enabled, a small private redacted snapshot replaced every sample.

Full-window CPU, wakeups, memory and energy budgets still require broader profiling; lightweight design choices are not a measured performance guarantee.

## Build and run

Requires Apple’s Swift 6 toolchain, using Swift 5 language mode. The distributed local build targets Intel. Apple silicon sensors are not implemented.

```sh
git clone https://github.com/kulmedia/kamals-mac-app.git
cd kamals-mac-app
./build.sh
open ../KamalsMacApp.app
```

For a script-free, unsigned test installer, run `./package.sh` after building. The `.pkg` installs the app to Applications and may request administrator authentication. The installer and generated app are unsigned and not notarised. An unsigned test installer is available from [the project page](https://kulmedia.com/kamals-mac-app/); a signed public installer/DMG is not available yet. Do not disable security protections to run a development build.

Open `Package.swift` in Xcode or use `swift run KamalsMacApp` for development. Run `./test.sh` for checks covering counter arithmetic, sensor decoding/statistics, memory observations, diagnostic redaction, bounded folder analysis, app-size measurement and CPU-check guards (without running a stress workload). GitHub Actions builds/checks the Intel source and packages a workflow artifact when successful.

The optional `--probe` command prints a local sample, including process names/PIDs and Wi-Fi information when exposed. Unlike the Diagnostics page, this developer probe is **not redacted**. Do not publish it without review.

## Privacy and network use

Routine monitoring stays on the Mac. The optional download-estimate button contacts `https://speed.cloudflare.com/__down?bytes=5000000`; Cloudflare receives your IP and request metadata. It downloads 5 MB, uses an ephemeral session, does not upload a test payload or send app diagnostics, supports cancellation and times out. The separate Wi-Fi test invokes macOS networkQuality, generates upload/download traffic, supports Stop and is bounded to 45 seconds. It may use substantial data and affect calls; its service sees IP/request metadata. Test payload files are not saved. Optional update checks contact Kulmedia without system readings. No test runs automatically. Neither test guarantees ISP speeds.

Wi-Fi names and signal information may be unavailable because of macOS privacy restrictions. The app does not request location access or change permissions. Diagnostic export never uploads a report.

## Optional AI connection (experimental)

Choose **AI connection** in the sidebar. Sharing starts off each session; category/name choices persist locally. Select individual categories and connect a compatible local-stdio MCP client using the copied configuration. A native companion reads only the current approved snapshot; it performs no scans, commands, stress tests or repairs. Data already received by a client cannot be recalled. A local model can keep inference on the Mac; cloud clients may transmit shared readings to their provider.

[Connection and privacy guide](docs/AI_CONNECTION.md) · [Trial prompts and website examples](docs/MCP_TEST_PROMPTS.md) · [In-depth AI troubleshooting handbook](docs/AI_TROUBLESHOOTING_GUIDE.md) · [Download handbook PDF](https://kulmedia.com/kamals-mac-app/downloads/AI-Mac-Troubleshooting-Guide-v0.5.pdf)

Run `python3 Tests/mcp_integration.py ../KamalsMacApp.app/Contents/MacOS/KamalsMacApp` after building for actual stdio tests. No Python is required by the distributed app or companion. Client/model compatibility and real-world overhead require the first user trial.

## Current limits and roadmap

Initial physical validation is on MacBookPro15,1. Intel SMC is an undocumented, read-only protocol; channels/encodings vary by model and permissions. Wider sensor and resource validation is ongoing.

GPU utilisation and disk throughput are now best effort; missing sources stay unavailable. GPU power and live CPU frequency remain unavailable. Local history, alerts and optional menu bar mode are included in v0.5. Signed releases and Apple silicon sensor providers need further work. Only separately reviewed user-cache folders can be moved to Trash; no automatic repairs are implemented. This is not a replacement for a verified backup or hardware diagnosis.

[User guide](docs/USER_GUIDE.md) · [Technical research](docs/RESEARCH.md) · [Contributing](CONTRIBUTING.md)
