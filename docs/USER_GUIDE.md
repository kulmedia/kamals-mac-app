# Kamal's Mac App - full user manual

Code by Kulmedia | v0.3 Intel development preview | 15 December 2026


## Kamal's Mac App


## Understand your Mac.


## Inside the app.


## Get the app. Install. Explore.

Intel test installer v0.3 | macOS 14 or later | Unsigned and not notarised


### 01  Download the installer

Get Kamals-Mac-App-v0.3-Intel.pkg from kulmedia.com/kamals-mac-app/. Use an Intel Mac on macOS 14+. Quit any running copy of the app. A ZIP alternative is also available: unzip it in Finder, then drag KamalsMacApp.app to Applications. GitHub Actions provides the packaged downloads after a successful build; its source-code ZIP is not a built app.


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

Routine sampling is every five seconds while the app is active and pauses when inactive. Graphs show gaps across inactive periods. LIVE means sampled monitoring; ON DEMAND means a manual snapshot or scan. Unavailable means a reading could not be obtained, not zero. No live-app values are simulated.


## Your Mac, at a glance.

A consistent view of load, heat, cooling, power, memory and space.


### Read together

Compare CPU load, the macOS speed limit, temperature and fan speed before drawing a conclusion. Battery and adapter capability add power context.


### Use the cards

Each row shares a card height. Bold readings, inset instruments, graphs and explicit units make changes easy to compare. Scroll for Wi-Fi, traffic and unavailable GPU activity.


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


### What is unavailable

GPU utilisation/power, disk throughput and CPU frequency are not connected in this release. A GPU temperature probe does not provide GPU load. Missing or denied channels remain unavailable. Model coverage and sensor encodings vary; no permission or system-setting changes are made to force access.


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

Link speed, observed upload/download traffic and an optional internet estimate.


### Three different readings

Link Mbps is the local transmit rate. Download/upload tiles show observed traffic on the Wi-Fi interface. Aggregate active en* traffic is separate. Neither is internet capacity.


### Signal context

RSSI closer to zero is stronger. Noise, signal-to-noise and channel appear where available. SSID/signal can be restricted; the app requests no location access.


### Optional download test

Run 5 MB download estimate contacts speed.cloudflare.com. It downloads 5 MB, supports Cancel and times out. It sends no upload-test payload or app diagnostics.




Cloudflare sees your IP and request metadata during the requested test. A short transfer includes connection overhead and can understate fast links. VPN/loopback are excluded from aggregate en* traffic. No internet test runs automatically.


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




Cache clearing, app-leftover removal, disk repairs and scheduled maintenance are not implemented. Nothing in this page deletes files or changes settings, and cache-size estimates are not guaranteed recoverable space.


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


### One sampling schedule

A single five-second active timer drives routine sampling; processes are read every third sample. Inactivity pauses collection. Manual refresh is available, and closing the window quits the app. There is no resident menu bar service in this version.


### Bounded memory and discovery

Each chart keeps at most 720 in-memory points; there is no multi-day history database. No continuously animated gauges are required in the live app. Folder/cache analysis, sensor discovery, inventories and app-size measurement run on demand with their stated budgets.


### No privileged maintenance

No analytics, login item, daemon or privileged helper is installed. There is no file deletion, RAM purge, process killing, fan override, automatic repair or account/settings write. The optional CPU check is the one intentionally requested workload.


### Network and performance limits

Routine monitoring stays on the Mac. Only the requested 5 MB test contacts Cloudflare. Diagnostic reports are never uploaded by the app. Broader CPU, wakeup, memory and energy profiling is still needed; the design choices do not constitute a measured performance guarantee.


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

Code by Kulmedia | MIT License | v0.3 development preview


### What is available now

Both dashboard views, expandable live cards, accessible process/RAM observations, Intel temperature/fan probes, battery/power context, storage review, Wi-Fi traffic, drive/USB snapshots, app bundle sizes, printer/AV inventory, a guarded CPU check and redacted diagnostic export.


### What comes later

Persistent local history, alerts, menu bar mode, more sensor validation, verified Apple silicon providers and signed installable releases are future work. Maintenance actions remain a future, user-reviewed design area. These are plans, not committed delivery dates.


### Build and contribute

The public repository is github.com/kulmedia/kamals-mac-app. Building requires Apple's Swift 6 toolchain using Swift 5 language mode. Run ./build.sh for the Intel bundle or open Package.swift for development. Run ./test.sh for the current 41 checks. Tests do not run a stress workload or internet speed test.


### Apple silicon and credits

The distributed build targets Intel; sensor validation began on MacBookPro15,1. A native Apple silicon provider and hardware validation are not implemented. You can develop cross-platform code on Intel, but native sensor testing needs suitable hardware. The app and this guide credit Code by Kulmedia.


## Optional AI connection — v0.4 addendum

The v0.3 screen walkthrough above remains applicable. The v0.4 test preview adds an **AI connection** sidebar page, off by default with individual data-category selections and separate process-name consent. There is no built-in model or automatic repair. See [setup and privacy](AI_CONNECTION.md) and [saved test prompts](MCP_TEST_PROMPTS.md). Sharing continues the existing five-second sampler when switching apps; pausing or turning sharing off removes access. Local AI stays local only if the selected client/model does.
