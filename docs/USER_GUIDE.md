# Kamal's Mac App - full user manual

Code by Kulmedia | v0.5 Intel development preview | 16 December 2026


## Kamal's Mac App


## Understand your Mac.


## Inside the app.


## Get the app. Install. Explore.

Intel test installer v0.5 | macOS 14 or later | Unsigned and not notarised


### 01  Download the installer

Get Kamals-Mac-App-v0.5-Intel.pkg from kulmedia.com/kamals-mac-app/. Use an Intel Mac on macOS 14+. Quit any running copy of the app. A ZIP alternative is also available: unzip it in Finder, then drag KamalsMacApp.app to Applications. GitHub Actions provides the packaged downloads after a successful build; its source-code ZIP is not a built app.


### 02  Open with Command + O

In Finder, open Downloads, select the .pkg and press Command + O, or double-click it. This opens the selected file; it does not override security warnings. Follow Installer to place the app in Applications. It may request administrator authentication. The package contains no install scripts, maintenance tasks, helper, login item or daemon.


### 03  Review a blocked download

Only proceed if you intended to download this preview and trust its source. After a blocked-opening attempt, review Apple menu > System Settings > Privacy & Security. If offered, Open Anyway approves that specific item after confirmation and authentication. Do not disable protections globally. Stop for a malware or will-damage-your-computer warning; wait for a signed release if approval is unavailable.


### 04  Launch, update or remove

Open KamalsMacApp from Applications. The unsigned app may require its own first-launch review. Choose Dashboard or Cockpit and wait for samples. Quit before updating. To remove it, quit and move the app to Trash. Signing and notarisation are still planned. Apple opening guidance: support.apple.com/en-us/102445


## Your first five minutes.

One app. Two dashboard views. The same local readings.


### Choose a view

Open Overview, then choose Dashboard or Cockpit in the top-right control. Switching changes presentation only; it does not create a second collector. The sidebar groups Monitor, Mac Care and Project pages. Scroll the page to reach cards below the first row.


### Open a live detail

Click a card surface or its expand icon. The card enlarges over the dashboard and continues to use live readings. Click the dimmed background, press Escape or choose the neon Close button to return. A button inside a card performs its own labelled action.


### Pause, refresh, wait

Pause stops the scheduled collector; Resume restores active sampling. The circular refresh button requests a sample. CPU and network rates need two observations. Accessible processes update every third sample, roughly 15 seconds while active. Initial missing values are expected.


### Read the status

The shared five-second sampler runs while active, AI sharing is enabled, or optional background mode is enabled. Otherwise inactive collection pauses. LIVE means sampled monitoring; ON DEMAND means a manual scan. Missing means unavailable, never zero. All live app values are real.


## Your Mac, at a glance.

A consistent view of load, heat, cooling, power, memory and space.


### Read together

Compare CPU load, the macOS speed limit, temperature and fan speed before drawing a conclusion. Battery and adapter capability add power context.


### Use the cards

Rows share a card height. Bold readings, inset instruments, graphs and units support comparison. Scroll for Wi-Fi traffic and best-effort GPU activity; unsupported values remain unavailable.


### Explore

Click any card to enlarge it. Use the sidebar when you need the complete process, storage or sensor pages.




Actual local screenshot. Values are a point-in-time snapshot of the test Mac; they are not a benchmark, safe-temperature target or promised reading on another model.


## A cockpit for your Mac.

The same collector, presented as an instrument cluster.


### Switch layouts

On Overview choose Cockpit. Three main dials show CPU load, the highest valid sampled CPU probe and estimated RAM use.


### Follow the evidence

Cooling, battery, Wi-Fi and supporting cards remain below the dials. Read their labels and notes; the dial scale is a display choice, not a safety threshold.


### Return instantly

Choose Dashboard to restore the card grid. Either layout can open the same live detail views.




The visual styling takes cues from performance instrumentation. It does not imply an affiliation with any vehicle manufacturer.


## Give a reading room.

A focused live view, with a matching neon close control.


### Open

Click the surface or expand icon on a card. The selected reading, explanatory rows and graph fill the central space.


### Inspect

Values continue to update under the same active sampling rules. Expanded views use the app palette, larger instruments and a scrollable content column.


### Close

Click outside on the dimmed background, press Escape, or choose Close. Buttons and text fields inside a card remain usable.




An expanded card is a larger presentation of the existing data. It does not start a separate monitor, probe or system-changing action.


## Heat. Load. Power. Context.

Numbers are useful when their meanings stay distinct.


### CPU load and speed limit

CPU load is an interval average. The macOS speed-limit percentage is a reported performance limit; it does not establish the cause. A qualitative thermal state such as Fair is separate from a sensor temperature. Compare repeated readings rather than treating one sample as a diagnosis.


### CPU temperatures and both fans

The headline CPU temperature is the highest valid configured TC probe. Proximity may read much cooler than other probes; this is not a calibrated junction-temperature claim. Fan 0 and Fan 1 use firmware numbering, with physical left/right mapping unverified. The app never overrides fan speed.


### Battery and charger

Battery state, condition, cycle count, reported adapter capability and estimated battery watts are separate values. Positive battery watts mean charging; negative means discharging. A reported 60 W capability is not measured wall draw or an independently verified USB-C contract, even with an 87 W-labelled adapter.


### Additional hardware metrics

Best-effort GPU utilisation comes from accessible driver statistics; disk rates use aggregate accessible block-driver counters. Unsupported channels remain unavailable. The reported nominal clock is a specification, not live CPU frequency. GPU power and live frequency are not implemented.


## See what is busy.

Accessible process activity, with CPU and resident memory kept distinct.


### What appears

The page shows the busiest accessible CPU process, the largest resident process and a watched-plus-busiest list of up to 20 processes.


### Read CPU correctly

100% means one logical core, so a multi-threaded process can exceed 100%. Process CPU needs two samples. "Not observed" can also mean inaccessible.


### Watch without stopping

Bitdefender and Contacts-related names are highlighted when observed. Names do not reveal a scan type, sync account or root cause. There are no quit or force-quit controls.




Processes refresh every third live sample, about 15 seconds while active. A screenshot showing waiting or unavailable CPU reflects insufficient process observations at that moment.


## Memory, in depth.

RAM categories, swap and the processes holding resident pages.


### Read the breakdown

Estimated used RAM is active + wired + compressor. Total, compressed RAM, allocated/used swap and kernel categories are shown separately.


### Find larger users

Scroll to Memory breakdown for the top 15 accessible processes by resident size. Shared pages may appear in more than one process, so totals do not equal physical RAM use.


### Use the advisor

The advisor flags high estimated use, swap growth over 256 MiB from the session baseline and the largest accessible resident process.




These are observations, not a memory-pressure measurement or a diagnosis. Categories overlap. The app never purges RAM, terminates a process or promises a performance improvement.


## Know your sensor coverage.

Readable channels, raw keys and valid-sample statistics.


### Session statistics

Min, max, average, valid-sample count and last-seen time cover dashboard sensor channels since launch. Invalid samples are excluded; zero fan speed can be valid.


### Discover channels

Choose Discover temperature & fan channels for a separate on-demand raw-key snapshot. It is not a verified complete map of every sensor.


### Understand gaps

A channel can be unavailable or stop reporting. Its last-seen timestamp stays visible. Quit the app to reset in-memory session statistics.




The Intel SMC provider is read-only and uses an undocumented protocol. Raw discovery results are not folded into continuous dashboard statistics. Apple silicon sensor support is not implemented.


## See where space goes.

Volume capacity, chosen-folder analysis and the largest encountered files.


### Volume overview

Read total/free capacity and important-use/opportunistic availability separately. APFS containers share capacity; the figures are not additive.


### Choose a folder

Choose folder to analyse opens a folder picker. The scan reads metadata at utility priority, for up to 20,000 entries or roughly five seconds. You can cancel.


### Inspect results

Top-level groups show allocated/logical sizes and file counts. Largest files shows up to 12 encountered files. Partial results and inaccessible/skipped entries are labelled.




Symlinks and ubiquitous cloud items are skipped. Allocated sizes can double-count shared blocks. A partial scan is not a complete disk inventory, and availability is not guaranteed cleanup savings. Nothing is deleted.


## Every discovered app, sized.

Find installed app bundles and compare their measured drive space.


### Scan once

Choose Scan programs & sizes. The app searches Applications, System Applications, CoreServices and your user Applications folder, then measures bundle space.


### Compare and search

Largest apps first is on by default. Search by app name or bundle identifier. Rows show version, source, path, allocated size and a relative size bar. The total includes measured rows hidden by search.


### Continue a partial scan

Metadata has a 10,000-entry / six-second budget. Size batches run for at most 20 seconds using one utility-priority system process. Stop or Continue remaining sizes as needed.




App-bundle sizes exclude documents, caches and support data elsewhere. Apps outside the scanned folders, embedded helpers and command-line tools may be missing. Unknown metadata stays labelled. Shared blocks mean the sum is an estimate, not guaranteed recoverable space.


## Wi-Fi, without confusion.

Wi-Fi upload, download, idle latency and responsiveness, on request.


### Before starting

Open Network, choose Run Wi-Fi speed test and review the confirmation. macOS networkQuality generates upload/download traffic on the discovered Wi-Fi interface.


### Read separately

Mbps is transfer capacity; idle latency is milliseconds; responsiveness is round-trips per minute under load. Missing or partial values stay unavailable.


### Keep control

Stop cancels the owned tester. A 45-second limit bounds the run. It can use substantial data and affect calls. The smaller 5 MB Cloudflare estimate uses the default route.




The service receives IP/request metadata. No downloaded payload files are saved, so there is no payload to move to Trash. Small results stay in memory until quit. Neither test runs automatically or through MCP.


## Connected, in view.

A manual snapshot of visible mounted volumes and USB host devices.


### Refresh deliberately

Choose Refresh drives & devices. The page updates both mounted-drive information and the USB host-device list without continuous hardware polling.


### Read a volume

Name, internal/external classification, format, free/capacity, mount location and volume mode appear where available. The app only reads writable volumes.


### Know the boundary

Unmounted media may be absent. Shared APFS volumes are not summed. USB host devices do not form a complete Bluetooth or Thunderbolt map.




No serial numbers are collected. No device is ejected, repaired, reformatted, configured or otherwise changed.


## Installed printer queues.

Configured printers, their default status and reported queue state.


### Refresh the list

Choose Refresh installed printers to read up to 128 queues returned by the local CUPS service.


### Interpret status

The list shows queue name, description, default status and an available state such as Idle, Printing or Stopped.


### Unavailable is distinct

Before refresh the count is not assumed to be zero. If the service is unavailable or access denied, the page labels that condition.




A configured queue does not prove its printer is online or reachable. No print jobs, device URIs, serial numbers, test pages or printer-setting changes are included.


## Security software, listed.

Known-vendor inventory with explicit limits on what it can establish.


### Read inventory

Choose Refresh program inventory. Known antivirus and related vendor components are matched by name or bundle identifier.


### Observe a process

A matching vendor process can be reported as observed. This is a limited, vendor-level observation rather than confirmation of a particular component.


### Keep the distinction

Installation does not verify active protection, current definitions, licence validity or security health. Matching can miss products or include related VPN components.




Built-in XProtect is not assessed. The app does not run malware scans, stop antivirus processes, disable protection or change security settings.


## A calmer care routine.

Battery context, memory observations and a read-only cache-size review.


### Review before acting

Use battery condition/cycles/power, free space and memory observations to understand current conditions. The app offers guidance rather than automatic repair.


### Review user caches

Choose Review user cache sizes. The bounded review reads up to 10,000 entries or roughly three seconds and shows the top 15 encountered groups.


### Choose practical habits

Check backups, compare heat with load and power context, and inspect actual large files before deciding what needs attention.




Health is read-only. The separate Maintenance page adds startup/disk/backup review and explicitly reviewed user-cache-to-Trash actions. No automatic cleaning, app-support removal, disk repair or settings changes occur.


## A short, optional load check.

One CPU worker. Ten seconds maximum. An explicit Stop and a local report.


### Start conditions

Start requires a fresh sampled CPU temperature below 80 C, adequate battery and no serious/critical thermal state. Missing, stale or hot readings block it.


### While it runs

The user-started check creates heat and CPU load. One utility-priority worker runs for up to ten seconds. It stops on the sampled 85 C guard, stale data, app inactivity or Stop.


### Review the report

Outcome, duration, unique samples, sampled peak CPU temperature/load and fan peaks appear locally. The last result is included in Diagnostics.




The guards are not a safety guarantee. Five-second sensor sampling can miss brief spikes. This is not an all-core, GPU, disk or certified stability benchmark. No stress workload was run for this lookbook.


## Preview before sharing.

An allowlisted JSON report, reviewed before you save it.


### Create a preview

Open Diagnostics and choose Preview redacted report. Read the exact JSON in the sheet.


### Save or cancel

Save JSON opens a location picker; Cancel closes the preview. This is an explicitly requested document write, not an upload.


### What is included

Model/OS, timestamps, CPU/RAM/power/storage readings, sensor statistics and the last CPU-check report when available.




Process names/PIDs, usernames, network names/addresses, paths, inventories and device identifiers are omitted. System readings remain, so review before sharing. The developer-only --probe output is different and is not redacted.


## Light by intention. Local by default.

Native monitoring with bounded work and explicit user controls.


### One collector

A shared five-second timer supplies every page. Processes update every third sample. Inactive sampling pauses unless AI sharing or optional background mode is on. Menu bar/background are opt-in. Quit stops monitoring.


### Bounded local storage

Session graphs keep at most 720 points. Optional numeric history saves one sample per minute, up to 30 days / 43,200 rows in bounded SQLite storage. No names, inventories or conversations are recorded. CSV export is explicit.


### Separate reviewed maintenance

No analytics, helper, login item or daemon. No RAM purge, process termination, fan overrides, automatic repair or settings changes. Maintenance can move eligible user-cache folders to Trash only after an exact preview and separate confirmation.


### Optional network contact

User-started network tests contact their services; update checks contact Kulmedia without system readings. Cloud AI clients may send allowed readings to their provider. No report is auto-uploaded. About shows this app CPU/RSS; broader energy profiling remains needed.


## When a reading looks wrong.

Use the smallest relevant check, then report what you observed.


### Blank values or flat graphs

Bring the app into active use, check Pause/Resume and use Refresh. CPU/network/process rates need two observations; process collection is slower than dashboard sampling. Inactive periods create graph gaps. Sensor denial or unsupported channels can remain unavailable.


### A hot Mac or reduced limit

Compare CPU activity, temperature, fan speed, thermal state and power capability across repeated samples. A speed limit does not prove heat caused it. The app does not fix a cause or override cooling. Let a hot Mac cool before considering the optional CPU check; its start guard may prevent it.


### Partial space or missing hardware

Folder and app inventories have budgets and access limits. Continue remaining app sizes when offered; choose a smaller folder for analysis. Read the stated scan coverage. Refresh Devices/Printers explicitly. A device can be unmounted or inaccessible, and an installed queue can be offline.


### Opening and reporting issues

Confirm Intel and macOS 14+. The current ZIP is an unsigned preview, so security checks may prevent opening. Do not disable protections. For a GitHub issue include app/macOS version, Mac model, the page and what you expected. Review screenshots and reports for personal details before posting.


## Open source. Intel first.

Code by Kulmedia | MIT License | v0.5 development preview


### Available now

Two dashboards, live detail, CPU/RAM/Intel probes, battery, storage/devices/app sizes, printers/AV, Wi-Fi tests, guarded CPU check, reviewed reports, optional MCP, bounded local history, alerts, menu bar mode and reviewed cache maintenance.


### Still pending

Developer ID signing and notarisation, wider Intel sensor validation and Apple silicon sensor providers/hardware tests. Windows PC, Windows Server and Linux server are proposed separate editions, not included in this download. No delivery dates are promised.


### Build and contribute

Public source: github.com/kulmedia/kamals-mac-app. Requires Apple Swift 6 in Swift 5 language mode. Build with ./build.sh; test with ./test.sh and Tests/mcp_integration.py. Release checks: 117 core checks and 16 stdio checks. No live workload or real cleanup is exercised.


### Apple silicon

BUILD_ARCH=arm64 prepares a build; successful compilation does not validate sensors. Intel SMC is disabled on arm64. Use the other Mac for native build, signed-in coding tools, real sensor checks and reviewed anonymous fixtures. The published installer remains Intel / macOS 14+.


## Your Mac over time.

Minute samples. Bounded storage. Clear gaps. Raw CSV export.


### Choose a range

Open History and choose 1 hour, 24 hours, 7 days or 30 days. Refresh loads available local samples. Charts use bucket averages, at most 720 points.


### What is saved

CPU, highest CPU probe, RAM totals/use, swap, battery, speed limit, free storage and traffic. No process names, paths, Wi-Fi names or AI conversations.


### Keep it local

Save local history can be switched off; existing rows remain local. Export raw samples to CSV opens a save picker. MCP does not expose this database.




One sample per minute while sampling runs; up to 30 days / 43,200 rows. Paused periods remain gaps. History is enabled by default. A full all-sensor/GPU/disk history is not implemented.


## Alerts on your terms.

Thresholds for attention, with stale readings rejected.


### Enable deliberately

In-app alerts and macOS notifications start off. Configure CPU, highest CPU probe, low battery and free-storage thresholds; thermal pressure is also observed.


### Avoid noisy repeats

Rules need three consecutive valid samples and have a ten-minute cooldown. Missing or stale readings do not trigger a measurement rule.


### Know the scope

Up to 100 alerts remain for the current session. Alerts run only while sampling runs. Notifications ask for permission only when enabled.




Thresholds are notification preferences, not manufacturer safety limits. No alert automatically fixes, cleans, closes apps or changes settings. An empty alert list is not a clean bill of health.


## Lightweight by choice.

One sampler for the window, optional menu bar and optional background mode.


### Menu bar

Settings can show CPU and RAM in the macOS menu bar. It reuses the existing monitor, with controls to show the window, pause/resume, check updates or quit.


### Background

Continued sampling when inactive/closed requires the menu bar option and its own opt-in. Both start off. Quit always stops the app.


### Remembered choices

App preferences and AI category/name choices stay local. AI sharing itself always starts off on launch. Numeric history is independently configurable.




No privileged helper, daemon or login item is installed. The app does not promise zero resource use. About shows sampled CPU and current resident memory for the running app.


## Let your own AI read.

Provider-neutral data access. No built-in model. No repair commands.


### Choose the data

Open AI connection. Select categories individually, Select all or Deselect all. Select all keeps process names off. Separate permission controls process names. Choices persist locally; Allow AI access always starts off on launch.


### Connect a compatible client

Copy the local stdio configuration into a client that supports it. The app provides sharing_status and read_snapshot only. ChatGPT, Claude, Grok and other client editions need individual compatibility checks; some require adapters or remote transport.


### Ask useful questions

Try: Why is my Mac hot? Use only allowed readings, compare load, temperature, cooling and power, and state what you cannot establish. Or: What do RAM, compression and swap suggest? AI suggestions can be wrong; review them yourself.


### Stop access

Pause, turn sharing off or quit to remove access. A crashed snapshot expires within 20 seconds. Already-shared data cannot be recalled. Cloud clients may send allowed data to their provider; a local model can keep inference local. MCP cannot start tests, clean files or change settings.


## Review. Then decide.

Read-only disk/startup review, with a separate exact-preview cache action.


### Disk, startup and backup

Run the read-only startup review to see available diskutil/SMART information, launch configurations and latest Time Machine backup indication. SMART may be unsupported and never proves complete health. No disk repair or startup change runs.


### Possible leftovers

Candidates are compared with the supplied installed-app inventory. Helpers and apps outside scanned folders can produce false positives. App-support and preferences remain review-only. Nothing is automatically uninstalled.


### Preview eligible caches

Measure user-cache groups, select candidates, then preview exact paths and estimated sizes. Apple/own-app folders, running-app matches/prefixes, links, nonfolders and non-owned folders are blocked. Preview identity is rechecked before action.


### Move only after review

A separate Move to Trash confirmation is required. Save work, quit the owning app and check a suitable backup first. Caches can hold working state and regenerate; sizes are not promised savings. Restore from macOS Trash if needed. No permanent erase or automatic routine occurs.


## Stay informed. Update yourself.

A small version check, with user-controlled download and installation.


### Check the release

Use Updates or the app menu Check for Updates. The app reads a small HTTPS version manifest from kulmedia.com. It checks architecture and macOS compatibility and shows notes plus an approved installer link.


### Optional daily check

Automatic checks start off. If enabled, attempts are at most daily while sampling runs, including after failures. No system readings are sent; the web host still sees ordinary connection/request metadata.


### Install an update

Download the offered installer, quit the app and follow Installer. There is no silent replacement or cryptographic installer verification inside the app. Published SHA-256 values support independent checking. The v0.5 installer is unsigned and not notarised.


### Future release work

Developer ID Application and Installer identities plus notarisation are needed for trusted distribution. The repository includes an explicit signing script, but no valid signing identity was available for this release. Apple silicon remains a separately tested future edition.
