# Kamal's Mac App

**See the signals. Understand your Mac.**

Kamal's Mac App is an open-source, native Mac health dashboard that brings CPU activity, temperatures, cooling, battery, memory, storage and connected devices into one clear workspace.

Choose the clean Dashboard or instrument-led Cockpit, then expand any card for a closer live view. Inspect accessible process activity, compare installed app bundle sizes, see Wi-Fi upload and download traffic, review configured printers and known antivirus components, and preview a redacted diagnostic report before saving it.

Built with SwiftUI and Swift Charts, the app uses bounded, on-demand investigation and a single active monitoring schedule. Routine monitoring stays local. There are no automatic cleaners, fan overrides, process-killing controls, analytics or system-setting changes. An optional short CPU load check is user-started and guarded; an optional 5 MB download estimate contacts Cloudflare only when requested.

The current v0.3 development preview targets Intel Macs running macOS 14 or later. It is unsigned and not notarised. Sensor coverage varies by Mac; unavailable readings are labelled. Apple silicon support, persistent history, alerts, menu bar mode and signed releases are planned, not yet implemented.

**Code by Kulmedia. Open source under the MIT License.**

Project: https://github.com/kulmedia/kamals-mac-app
