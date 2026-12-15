# Kamal's Mac App - social and project copy

Prepared for review. These posts have not been published.

## Facebook - project introduction

I've been building something for anyone who likes to know what their Mac is actually doing.

Meet **Kamal's Mac App** - an open-source Mac health dashboard, with a clean Dashboard and a neon Cockpit view. Click a card to zoom into live readings, see which accessible processes are busy, explore RAM and swap, compare installed app sizes, and check Wi-Fi upload/download traffic.

There's also a read-only view of temperatures, both fans, battery and charger information, storage, connected drives and USB devices, installed printer queues and known antivirus components. A diagnostic report can be previewed before you save it.

The aim is a native, lightweight experience with local monitoring and clear explanations. It doesn't automatically clear caches, kill apps or change system settings.

This is an early v0.3 preview for **Intel Macs running macOS 14+**. It's unsigned, sensor coverage varies, and Apple silicon support is still planned.

I'd love feedback: which information would help you most, and is Dashboard or Cockpit your favourite?

Code by Kulmedia. MIT open source.
https://github.com/kulmedia/kamals-mac-app

#Mac #OpenSource #SwiftUI #Kulmedia

## LinkedIn - product and development write-up

I've been developing **Kamal's Mac App**, an open-source native macOS project focused on a simple question: how can we make a Mac's health signals easier to understand?

The Intel-first v0.3 preview brings CPU activity, reported performance limits, temperatures, cooling, battery, memory and storage into one graphical workspace. It offers two dashboard layouts, expandable live cards and detailed pages for accessible process activity, app bundle sizes, Wi-Fi traffic, mounted drives, USB devices, configured printers and known antivirus components.

A few choices shape the project:

- Native SwiftUI and Swift Charts, with a consistent graphite, purple and cyan interface.
- A single active sampling schedule, capped in-memory charts and bounded, on-demand scans.
- Read-only system investigation, with no automatic cleaning, process termination or settings changes.
- Explicit limits: missing sensors remain unavailable, charger capability is distinct from measured power, and installed antivirus is distinct from verified active protection.
- A redacted diagnostic preview before saving, plus an optional short, guarded CPU load check.

The current app targets Intel Macs on macOS 14+. It is an unsigned development preview, and broader hardware and resource profiling is still needed. Apple silicon providers, persistent local history, alerts, menu bar mode and signed releases are future work.

The project is MIT licensed. I'd welcome feedback from Intel Mac users and Swift developers on readability, sensor coverage and useful diagnostics.

**Code by Kulmedia**
https://github.com/kulmedia/kamals-mac-app

#macOS #SwiftUI #OpenSource #ProductDevelopment #Kulmedia

## Instagram / short social caption - dashboard

Your Mac's signals, in one place.

Dashboard or Cockpit. Live readings. Click-to-expand detail. A native, open-source Mac health project by Kulmedia.

Intel-first v0.3 preview · macOS 14+ · unsigned development build. Sensor coverage varies.

Explore the project: github.com/kulmedia/kamals-mac-app

#MacSetup #SwiftUI #OpenSource #MacApps #Kulmedia

## Short post - app space

Which installed apps take the most drive space?

Kamal's Mac App now lists discovered app bundles with measured sizes, largest-first sorting, search and a combined estimate. Bundle sizes exclude documents, caches and support files elsewhere; scan coverage is clearly labelled.

Intel/macOS 14+ development preview. Code by Kulmedia.
https://github.com/kulmedia/kamals-mac-app

## Short post - design

Two ways to read your Mac: a clean card Dashboard or a neon instrument Cockpit. Click a card and it opens into a focused live view.

Kamal's Mac App is native SwiftUI, open source and Intel first.
https://github.com/kulmedia/kamals-mac-app

## Reel caption - simulated demo

A one-minute look at Kamal's Mac App: dashboard instruments, live-view detail, memory, storage and Wi-Fi traffic.

**This animated promo uses simulated demo data and a staged presentation. It is not a recording of live Mac readings or a benchmark.** The live app labels unavailable sensors.

Intel-first v0.3 preview · macOS 14+ · unsigned build.
Code by Kulmedia. Open source under MIT.
https://github.com/kulmedia/kamals-mac-app

Music: "Drum and bass" by bertsz, CC0, via OpenGameArt. Source: https://opengameart.org/content/drum-and-bass

## GitHub - short repository description

Native, open-source Intel Mac health dashboard built with SwiftUI and Swift Charts. CPU, sensors, memory, storage, Wi-Fi and app-size review. Read-only system investigation. Code by Kulmedia.

## GitHub - v0.3 release write-up

### Kamal's Mac App v0.3 - Intel development preview

This preview adds two native dashboard views and a consistent neon dark interface, with click-to-expand live cards and detailed monitoring pages.

Included:

- Dashboard and Cockpit layouts with bold instruments and capped session graphs.
- CPU activity, macOS performance limits, best-effort Intel temperatures and both fans.
- Battery condition/cycles, reported adapter capability and estimated battery power.
- Accessible process CPU/resident memory, RAM categories, swap and observational memory advice.
- Sensor inventory and valid-sample min/max/average/last-seen statistics.
- Bounded folder/cache review, app-bundle size inventory and mounted drive/USB snapshots.
- Wi-Fi upload/download traffic, link/signal context and an optional 5 MB internet estimate.
- Configured printer queues and known antivirus vendor inventory.
- A user-started, ten-second maximum, one-worker CPU check with sampled-data guards and reporting.
- Redacted diagnostic preview before saving JSON.

**Requirements:** Intel Mac, macOS 14 or later. The preview is unsigned and not notarised. Apple silicon sensor support is not implemented.

**Download/build:** use the companion Intel app ZIP, or the artifact from the latest successful Build and checks run in GitHub Actions. The source-code ZIP is not a built app. See the user guide for installation and current limits.

**Validation:** 41 local checks passed. The checks cover monitoring arithmetic, sensor decoding/statistics, diagnostic privacy, bounded scans, app-size measurement and CPU-check guards. No stress workload or internet speed test is run by the checks.

**Limits:** sensors vary by Mac and access. GPU utilisation/power, disk throughput, persistent multi-day history, alerts, menu bar mode and signed releases remain future work. Maintenance is read-only. No automatic cleaning or repair is implemented.

MIT License · Code by Kulmedia.
