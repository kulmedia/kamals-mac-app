# Kamal’s Mac App

**Know what your Mac is doing. Understand what needs attention.**

Kamal’s Mac App is a lightweight, open-source health dashboard for macOS. It brings CPU activity, thermal pressure, memory, battery, charger information, storage and process activity into a native interface, with Intel Macs as the first priority.

**Code by Kulmedia** · [MIT License](LICENSE) · **Early development: v0.2**

The app reads system information without changing system settings. Every displayed number comes from a live read; unavailable readings stay unavailable. There is no automatic cleaning, fan control, process termination or background maintenance.

## Available now

- CPU load and macOS thermal pressure; CPU speed limit when macOS exposes it.
- RAM usage estimate and compressed memory.
- Battery percentage, charging state, reported condition and cycle count when accessible.
- macOS-reported adapter watts and estimated battery power when accessible. Adapter capability is distinct from measured draw or a verified USB-C negotiation.
- Home volume capacity/free space and network rates on active `en*` interfaces.
- Accessible process CPU and memory, with Bitdefender and Contacts-related names brought forward when observed.
- Experimental read-only Intel AppleSMC temperature/fan reader, including fan 0 and fan 1. Missing or denied channels are labelled unavailable.
- On-demand temperature/fan channel discovery and bounded, read-only user-cache size review.
- Native sidebar, About section, system appearance and Swift Charts history since launch.

## Lightweight by design

No web runtime, third-party runtime dependencies, analytics, privileged helper, login item or daemon. One 5-second sampling schedule while the app is active, process sampling every third update, timer tolerance, no continuous animation, and at most 720 points per chart. Sampling pauses when the app is inactive; closing the window quits the app. Cache review and sensor discovery run only when requested.

These are design choices, not a claim of a measured energy budget. Full GUI CPU, memory, wakeups and energy profiling on physical Intel hardware remains required.

## Build and run

Requires macOS 14+ and Apple’s Swift 6 toolchain (Swift 5 language mode). Intel is the current sensor priority. The code does not require downloading a monitoring package.

```sh
git clone https://github.com/kulmedia/kamals-mac-app.git
cd kamals-mac-app
./build.sh
open ../KamalsMacApp.app
```

The build creates a local unsigned app beside the repository. Distribution signing and notarisation are not implemented. You can also open `Package.swift` in Xcode or use `swift run KamalsMacApp`.

Run checks with `./test.sh`. For a read-only command-line sample, run `../KamalsMacApp.app/Contents/MacOS/KamalsMacApp --probe`. The probe prints local machine/process data: review and redact it before sharing.

## Current limits

Live CPU, RAM, battery, storage and process collection succeeded. The native app also read valid temperatures, both fans, macOS CPU speed limit and adapter capability on a MacBookPro15,1. The restricted command-line session denied SMC access, confirming the unavailable-state fallback. Wider hardware and measurement validation is still required. GPU utilisation/power, disk throughput and CPU frequency are not implemented. There is no persistent history, export UI, alerting, menu bar mode, cache deletion or installable release yet.

The interface uses macOS system controls and adapts to system appearance on supported Intel operating systems. It does not require the latest macOS or claim to reproduce newer OS-only materials on older hardware.

## Roadmap

1. Validate Intel sensors and CPU limit/charger semantics on physical hardware; profile resource use.
2. Add GPU/disk readers, a fuller sensor map, min/max/averages and stale-reading handling.
3. Add bounded local history, exports, alerts, menu bar mode and diagnostics.
4. Add reviewed storage/cache candidates and app leftovers, with exact paths and explicit final confirmation before removal.
5. Consider targeted repair tools and health reminders. No blanket scheduled cleanup, memory purging or automatic snapshot deletion.
6. Publish signed, notarised releases and a DMG; add Apple silicon through a separate sensor provider after Intel validation.

[User guide](docs/USER_GUIDE.md) · [Tool and OnyX research](docs/RESEARCH.md) · [Contributing](CONTRIBUTING.md)
