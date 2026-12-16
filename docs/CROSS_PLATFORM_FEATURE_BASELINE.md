# Shared feature reference — Intel v0.5 baseline

**Kamal’s Mac App · Code by Kulmedia · Reference 1.0 · 16 December 2026**

This is the shared comparison reference for the Intel, Apple silicon and Windows 11 editions. It captures **134 individual requirements**, including known limits and future-only items, so features are not silently lost during a port.

Baseline source commit: [`432a428`](https://github.com/kulmedia/kamals-mac-app/commit/432a428078a5947e9f74031da2f34f456f7d578e). Changes made after that commit do not rewrite this frozen baseline automatically.

## How to use this reference

1. Read this document at the start of each platform task. Use the stable feature IDs in work items, tests, review notes and handovers.
2. Fill the corresponding platform fields in [Platform-coverage.csv](Platform-coverage.csv). Add implementation/test evidence, hardware, OS, commit, owner and date. Both new-platform columns initially say **Not assessed**, because no other machine has been checked here.
3. Use [Feature-baseline-v0.5.json](Feature-baseline-v0.5.json) for the full requirements, source pointers, acceptance checks and porting notes. Do not infer completion from a checkbox or a successful compilation.
4. For each shipped Intel feature, implement a trustworthy native equivalent or record an explicit gap and reason. An unsupported measurement must remain visible as unavailable, not disappear or become zero. OS-specific concepts need correct native labels, not a misleading copied formula.
5. Keep **Verified**, **Partial**, **Blocked**, **Unsupported** and **Not applicable** distinct. Not applicable needs a verified hardware/product reason, such as a fanless model or no battery; missing permissions or an unfinished provider do not establish that reason. Unsupported is an explained gap, not proof of parity.
6. When Kamal asks for a comparison, inspect the current source, builds and supplied/available hardware evidence, then report verified coverage, missing items, partial/unsupported items and remaining tests by ID. Do not start recurring checks or stress/speed/maintenance work merely because this reference exists.
7. Keep existing rows and IDs. Record corrections in the changelog; add later features with new IDs or a new baseline version. Each platform team should change its own evidence fields and preserve the others during merges.

**Intel column legend:** Present = implemented in the baseline source; Best effort = source/hardware/access-dependent; Limited = bounded or incomplete coverage; Unavailable = provider not connected; Planned = future work. These labels are **implementation inventory, not per-row hardware certification**. The acceptance column describes how to verify a port, not a claim that every scenario has already run.

The Intel release passed 117 core checks and 16 native stdio checks, with initial physical observations on MacBookPro15,1. The tests include synthetic fixtures. No real speed test, stress workload or user-cache move ran during release QA. Do not turn those counts into an Apple silicon/Windows validation claim.

## Defaults to preserve

| Setting | Fresh installation |
|---|---|
| Numeric minute history | On; configurable locally |
| Menu bar / tray and background collection | Off; separate opt-ins |
| In-app alerts and OS notifications | Off |
| Automatic update checks | Off |
| MCP master sharing | Off on every launch, even with remembered choices |
| Saved MCP category/name choices | Local; Select all resets names off |
| Speed test / CPU check / scans | No automatic run |
| Cache maintenance | No automatic action; exact preview plus separate confirmation |

## Cross-platform release rules

- Preserve the Intel release, source, test workflow and published downloads. Use isolated platform branches/directories and platform-specific installer/update routes.
- Keep monitoring read-only with respect to system settings. Reviewed export/history writes and separately confirmed recoverable cache maintenance are distinct actions; do not call the entire app filesystem-read-only.
- No privileged helper, kernel driver, fan override, process termination, RAM purge, AV disabling, account/sync change or automatic repair by default. MCP exposes no such action.
- Port file privacy/ownership and path safeguards properly: Windows needs native access controls and reparse/junction/file-identity handling, not Unix mode bits pasted into a new implementation.
- One shared collector, bounded data and on-demand inventories remain required. Measure overhead on each machine; do not promise identical CPU, memory or battery consumption.
- Persistent history is not the same as MCP recent session graphs. Speed-test results are not normal interface traffic. Adapter capability is not a verified charger contract.
- Current unavailable/planned items remain in the checklist as **future_only**; they must not be advertised as existing Intel features or secretly made launch gates for the new editions.
- No voiceover is currently requested. Keep the live music-and-text desktop explainer until the user changes that decision.

## Comparison checklist

Apple silicon and Windows entries below start as **— (Not assessed)**. Detailed implementation notes and evidence belong in the CSV/JSON companion files.


### Identity and design

| ID | Feature / required behaviour | Intel v0.5 | Acceptance check | Apple silicon | Windows 11 |
|---|---|---|---|---|---|
| UX-01 | Name, ownership and licence — Preserve Kamal’s Mac App, Code by Kulmedia in About, MIT licence and project attribution. Platform-specific naming needs an explicit recorded decision. | Present | Inspect About, installer metadata, repository licence and public copy. | — | — |
| UX-02 | Native and lightweight interface — Native SwiftUI/Swift Charts on macOS; native Windows equivalent. No bundled browser runtime. | Present | Record UI framework, dependencies, release size and runtime measurements. | — | — |
| UX-03 | Shared visual language — Graphite dark surfaces, purple/cyan accents, large bold headline figures, clear units and graphical detailed pages. | Present | Compare captures from every page at normal and minimum supported window sizes. | — | — |
| UX-04 | Dashboard layout — Overview contains CPU, temperatures, both fans, battery, memory, storage, Wi-Fi, traffic and best-effort GPU cards. | Present | Check each card against its underlying provider; record unsupported readings. | — | — |
| UX-05 | Cockpit layout — Instrument-led CPU/temperature/RAM dials with supporting cooling, power, Wi-Fi, storage and memory advice. | Present | Toggle between both views; readings and timestamps must share the same collector. | — | — |
| UX-06 | Expandable cards — Open live detail from a card or expand control; close by outside click, Escape or neon Close. | Present | Exercise open/close routes and internal buttons without triggering unintended actions. | — | — |
| UX-07 | Consistent geometry and controls — Equal-height rows, restrained shadows, outer/inner corner treatment and matching neon buttons, including expanded views. | Present | Check text, buttons, popovers and graphs for clipping/overlap during live changes. | — | — |
| UX-08 | Complete navigation — Twenty pages: Overview, Activity, Memory, Sensors, History, Alerts, Storage, Network, Devices, Programs, Printers, Antivirus, Health, Maintenance, CPU check, AI connection, Diagnostics, Settings, Updates, About. | Present | Visit all 20 destinations or document a platform-equivalent navigation mapping. | — | — |
| UX-09 | Readable state and keyboard access — Show sampling time, waiting/paused/live state and unavailable values. Keep labelled controls and keyboard dismissal. | Present | Check initial state, no data, long labels, focus and Escape. Do not mark full accessibility certification without an audit. | — | — |
| UX-10 | Light appearance — User-requested light/dark choice is a future item; the current app explicitly uses dark appearance. | Planned | Do not advertise a light theme until implemented and visually checked. | — | — |

### Collector and resource use

| ID | Feature / required behaviour | Intel v0.5 | Acceptance check | Apple silicon | Windows 11 |
|---|---|---|---|---|---|
| CORE-01 | One shared collector — A single five-second schedule serves views, history, alerts and optional AI sharing; accessible process sampling every third sample. | Present | Open multiple views/clients and show there are no duplicate hardware collectors. | — | — |
| CORE-02 | Pause, resume and refresh — Pause scheduled sampling; resume and manual refresh remain explicit. Preserve pause semantics in AI access and alerts. | Present | Check pause/resume/refresh, waiting for rate deltas and repeated refresh while busy. | — | — |
| CORE-03 | Inactive and background behaviour — Collection pauses when inactive unless sharing or opted-in background monitoring requires it. Quit stops monitoring; menu bar plus background mode controls close-to-background. | Present | Test active/inactive, closed window, reopen and Quit with each option off/on. | — | — |
| CORE-04 | Bounded session charts — At most 720 CPU, highest CPU temperature and memory points per series. Gaps across inactive sampling remain visible. | Present | Run synthetic long sessions and inactive gaps; inspect point counts and chart continuity. | — | — |
| CORE-05 | Data quality and units — Unavailable is not zero. Reject invalid/non-finite/reset rates. Explain units, timestamps, counter deltas and overlapping categories. | Present | Use missing, negative, reset, stale and boundary fixtures; distinguish valid zero. | — | — |
| CORE-06 | On-demand discovery — Folder scans, inventories, raw sensor discovery and maintenance review run on request with bounds and partial/error labels. | Present | Check time/entry/output caps, cancellation where offered and incomplete access. | — | — |
| CORE-07 | Local preferences — Persist app options, thresholds and AI choices locally; master AI sharing still resets off at launch. | Present | Restart with saved preferences; verify sharing off and options retained. | — | — |
| CORE-08 | Resource self-report — About shows sampled self CPU (100% = one logical core) and current resident memory. | Present | Compare appropriate OS observations; note sampling time and limitations. | — | — |
| CORE-09 | Broader performance validation — Small package and bounded work are design evidence, not a measured energy/wakeup guarantee. | Limited | Record CPU, RSS, wakeups/energy where available, scenario, hardware, build and duration. Avoid universal performance claims. | — | — |
| CORE-10 | No analytics or privileged resident component — No analytics, login item, daemon or privileged helper is installed by the current release. Background UI remains opt-in. | Present | Inspect packaging, startup registrations, network traffic and normal quit behaviour. | — | — |

### CPU, thermal and sensors

| ID | Feature / required behaviour | Intel v0.5 | Acceptance check | Apple silicon | Windows 11 |
|---|---|---|---|---|---|
| SENSOR-01 | Overall CPU load — Calculate interval CPU load; initial insufficient deltas remain unavailable. | Present | Compare repeated interval observations with OS tools under similar workload. | — | — |
| SENSOR-02 | Performance limit — Show macOS-reported CPU speed-limit percentage separately from load; do not infer a cause from it. | Best effort | Verify a real source or label unavailable. Never substitute a guessed throttling percentage. | — | — |
| SENSOR-03 | Thermal pressure — Show reported OS thermal state separately from probe temperature. | Present | Verify mapping and source; use unavailable if the target OS has no equivalent. | — | — |
| SENSOR-04 | Nominal CPU clock — Show a reported nominal specification only with an explicit nominal label. | Best effort | Ensure specification is not described as live clock speed. | — | — |
| SENSOR-05 | Live CPU frequency — No trustworthy live-frequency provider is connected in the baseline. | Unavailable | Keep unavailable; a future implementation needs a documented source and validation. | — | — |
| SENSOR-06 | Configured temperature probes — Read configured Intel CPU, proximity, GPU and battery probes where accessible; headline is highest valid configured CPU TC probe. | Best effort | Map source/channel/unit on real hardware; compare multiple samples. | — | — |
| SENSOR-07 | Both fan channels — Show Fan 0/Fan 1 actual and available maximum RPM, system-managed state and no controls. | Best effort | Distinguish valid zero, unavailable and verified fanless hardware; do not invent physical left/right mapping. | — | — |
| SENSOR-08 | Sensor statistics — Per dashboard channel: valid minimum, maximum, average, sample count and last-seen timestamp since launch. | Present | Exclude invalid samples; preserve last-seen when a channel stops reporting; reset on quit. | — | — |
| SENSOR-09 | Raw sensor discovery — Manual configured temperature/fan channel discovery shows raw keys and availability; it is not a complete verified sensor map. | Limited | Confirm discovery does not silently extend continuous statistics or claim every sensor is covered. | — | — |
| SENSOR-10 | No fan overrides or forced access — Do not change permissions, fan settings, power settings or drivers to force sensor readings. | Present | Review provider side effects and packaging; no elevated helper by default. | — | — |

### Battery and charger

| ID | Feature / required behaviour | Intel v0.5 | Acceptance check | Apple silicon | Windows 11 |
|---|---|---|---|---|---|
| POWER-01 | Charge and state — Show percentage, AC/charging/discharging state and reported condition where available. | Best effort | Check power transitions; desktop/no-battery hardware must not show a fictional battery. | — | — |
| POWER-02 | Cycle count — Display available battery cycle count with source limits. | Best effort | Compare OS-reported cycles on supported hardware. | — | — |
| POWER-03 | Battery power — Show estimated battery watts; positive charging and negative discharging in the current convention. | Best effort | Verify units and sign; explain a platform convention change explicitly. | — | — |
| POWER-04 | Adapter capability — Show reported adapter watts separately from battery watts, adapter label rating and measured draw. | Best effort | Do not describe a 60 W report as a verified USB-C negotiation or measured wall consumption. | — | — |
| POWER-05 | Verified negotiated charger contract — Independent verified voltage/current contract measurement is not implemented. | Unavailable | Keep this distinction visible; future support requires an actual trustworthy source. | — | — |

### Activity and memory

| ID | Feature / required behaviour | Intel v0.5 | Acceptance check | Apple silicon | Windows 11 |
|---|---|---|---|---|---|
| MEM-01 | Accessible process activity — Show busiest accessible CPU process, largest resident process and watched-plus-busiest activity list, with coverage limits. | Present | Test inaccessible processes, initial samples and refreshed process timestamps. | — | — |
| MEM-02 | Per-process CPU scale — 100% represents one logical core; multithreaded processes may exceed 100%. | Present | Validate deltas and processor scaling; do not compare directly with a differently normalised OS display. | — | — |
| MEM-03 | Watched AV and sync activity — Highlight observed Bitdefender and Contacts-related activity; absence is not proof of no process and names do not identify scan type/account/cause. | Limited | Use fixtures and available real processes without stopping any process. | — | — |
| MEM-04 | Aggregate RAM — Total and estimated used RAM; baseline estimated used = active + wired + compressor. | Present | Validate provider categories and formula; Windows categories need native labels rather than a copied macOS formula. | — | — |
| MEM-05 | Detailed memory categories — Show available active, wired, compressor, inactive, free, speculative and purgeable bytes; categories overlap. | Present | Record target OS category equivalents and non-equivalents; do not sum overlapping values as pressure. | — | — |
| MEM-06 | Compression and swap — Show compressed memory and swap used/allocated where available. | Present | Distinguish swap/paging/commit on the target OS; existing allocation alone is not a leak diagnosis. | — | — |
| MEM-07 | Resident users and breakdown — Memory breakdown includes top accessible resident processes; shared pages may appear repeatedly. | Present | Check top-15 breakdown and bounded process list; do not sum resident sizes as physical RAM. | — | — |
| MEM-08 | Memory advisor — Observational guidance on high estimated use, swap growth from session baseline and largest resident process. | Present | Test missing data and the existing >256 MiB swap-growth rule; no promise of diagnosis. | — | — |
| MEM-09 | No task termination or RAM purge — Activity views provide investigation, not quit/force-quit, service restart or memory-purge controls. | Present | Verify no such action is exposed, including through MCP. | — | — |

### GPU and disk activity

| ID | Feature / required behaviour | Intel v0.5 | Acceptance check | Apple silicon | Windows 11 |
|---|---|---|---|---|---|
| HW-01 | GPU utilisation — Best-effort recognised driver percentage statistics; GPU temperature is a separate reading. | Best effort | Record which GPUs/sources are visible and how the headline is selected; unsupported values remain unavailable. | — | — |
| HW-02 | GPU power — No GPU watts provider is connected. | Unavailable | Do not infer watts from temperature or utilisation. | — | — |
| HW-03 | Disk throughput — Aggregate accessible block-driver byte-counter deltas; reset/missing counters remain unavailable. | Best effort | Verify byte units, delta interval, counter resets and source coverage; not a disk benchmark. | — | — |

### Storage and program space

| ID | Feature / required behaviour | Intel v0.5 | Acceptance check | Apple silicon | Windows 11 |
|---|---|---|---|---|---|
| SPACE-01 | Monitored volume totals — Show capacity, free space, format and available volume information. | Present | Test missing access and shared/container capacity; avoid summing shared APFS capacity. | — | — |
| SPACE-02 | Reclaimable-space context — Important-use and opportunistic availability are separate macOS values, not additive guaranteed cleanup savings. | Best effort | Use trustworthy native equivalents or explain unsupported semantics on Windows. | — | — |
| SPACE-03 | Chosen-folder analysis — User chooses a folder; measure encountered groups with up to 20,000 entries / about five seconds and cancellation. | Present | Test large folders, access errors, cancellation and partial results; keep UI responsive. | — | — |
| SPACE-04 | Group sizes and largest files — Show logical/allocated group sizes, counts and up to 12 largest encountered files; scan is not a whole-disk inventory. | Present | Check partial coverage and shared/sparse/clone allocation limits. | — | — |
| SPACE-05 | Safe scan traversal — Skip symlinks and ubiquitous cloud items; do not download cloud content to analyse it. | Present | Test links, target escapes, inaccessible paths and cloud placeholders. | — | — |
| SPACE-06 | Installed program inventory — Discover standard app-bundle locations with bounded coverage; show name, bundle identifier, version, source and location where available. | Limited | List actual scan roots and omissions; Windows should cover documented installed-program sources with explicit scope. | — | — |
| SPACE-07 | Per-program and total sizes — Measure allocated bundle size per app; combined total includes measured rows hidden by search. Excludes external documents/caches/support data. | Present | Separate measured, reported, unknown and partial sizes; do not promise every installed program is fully sized. | — | — |
| SPACE-08 | Search and largest-first presentation — Search program name/identifier, largest-first sorting and relative size bars. | Present | Verify sort/search and unknown/partial-size labels. | — | — |
| SPACE-09 | Bounded size batches — Program metadata scan has 10,000-entry/about six-second budget; size batches about 20 seconds with Stop/Continue. | Present | Exercise partial batches and Continue without duplicated totals or unbounded subprocess output. | — | — |
| SPACE-10 | No uninstall action — Installed programs and size reports are review-only. | Present | Check UI and MCP have no uninstall or app-support removal action. | — | — |
| SPACE-11 | User-cache size review — Health page bounded cache-size review: 10,000 entries / about three seconds and top 15 encountered groups. | Present | Check partial labels and estimates; review itself must not move files. | — | — |

### Network and speed tests

| ID | Feature / required behaviour | Intel v0.5 | Acceptance check | Apple silicon | Windows 11 |
|---|---|---|---|---|---|
| NET-01 | Wi-Fi link information — Show local transmit link Mbps, interface/channel and power state where exposed; link rate is not internet capacity. | Best effort | Validate against a supported native source; missing Wi-Fi on Ethernet-only hardware stays explicit. | — | — |
| NET-02 | Wi-Fi signal — RSSI, noise and signal-to-noise where accessible; no invented quality score or forced location permission. | Best effort | Check unavailable/restricted signal and distinguish dBm from Mbps. | — | — |
| NET-03 | Upload and download traffic — Dedicated Wi-Fi traffic plus separate aggregate active en* traffic in the Mac baseline; excludes VPN/loopback from that aggregate. | Present | Record interface coverage and exclusions. Windows may use different interface names, but must explain aggregation. | — | — |
| NET-04 | Full Wi-Fi speed test — User confirmation starts native networkQuality on discovered Wi-Fi; download/upload Mbps, idle latency ms and responsiveness RPM where returned. | Present | Use synthetic parser/error fixtures first. Do not run a real transfer without the user requesting it. | — | — |
| NET-05 | Test bounds and cancellation — Stop, a 45-second limit, bounded captured output and termination only of the tester the app started. | Present | Test cancellation, timeout, oversized output, interface mismatch and partial/missing results. | — | — |
| NET-06 | Smaller download estimate — Separate optional 5 MB Cloudflare estimate uses the default route, potentially Ethernet/VPN. | Present | Disclose route and 5 MB limit; estimate includes overhead, no upload capacity result or ISP guarantee. | — | — |
| NET-07 | Test payload handling — Do not save downloaded payload files; small results stay in session memory. There is no payload file to move to Trash. | Present | Inspect storage/network handling; any new temp-file design needs explicit cleanup rules and disclosure. | — | — |
| NET-08 | Consent and service disclosure — No automatic test; disclose IP/request metadata, substantial data use and possible call/network disruption. | Present | Cancel confirmation and verify no test starts; no network test tool in MCP. | — | — |
| NET-09 | Result semantics — Keep link rate, current traffic, capacity test, idle latency and responsiveness distinct. Responsiveness RPM is not fan RPM. | Present | Check labels/units, invalid outputs and no fabricated zero/success. | — | — |

### Devices, printers and security inventory

| ID | Feature / required behaviour | Intel v0.5 | Acceptance check | Apple silicon | Windows 11 |
|---|---|---|---|---|---|
| DEVICE-01 | Mounted drives — On-demand visible mounted-volume snapshot: internal/external classification, format, free/capacity, mount and mode where available. | Best effort | Check visible external media; unmounted devices may be absent. Do not eject, repair or format. | — | — |
| DEVICE-02 | USB host devices — Manual USB snapshot with stated coverage; not a complete Bluetooth/Thunderbolt inventory. | Limited | Verify discovered devices and missing/denied states without collecting serial numbers. | — | — |
| DEVICE-03 | Installed printers — Manual local configured printer-queue list, default and reported queue state; baseline cap 128 queues. | Present | Distinguish unknown/unavailable from empty. Queue presence does not establish physical reachability. | — | — |
| DEVICE-04 | No printer/device changes — No jobs, device URIs, test pages, configuration changes or eject actions. | Present | Inspect collection/export and UI action boundaries. | — | — |
| DEVICE-05 | Antivirus inventory — Known-vendor presence matching and limited vendor-process observation; not proof of protection, licence or definitions status. | Limited | Record matched vendors, false-positive limits and detection sources. Mac baseline does not assess XProtect. | — | — |
| DEVICE-06 | Protection stays enabled — No malware scan, disabling AV, terminating protection or security-setting change. | Present | Verify no such operation exists in UI, MCP or installer. | — | — |

### History and alerts

| ID | Feature / required behaviour | Intel v0.5 | Acceptance check | Apple silicon | Windows 11 |
|---|---|---|---|---|---|
| HIST-01 | Persistent numeric history — One numeric sample per minute while sampling runs; history starts enabled and can be switched off. Existing rows remain local. | Present | Check minute gating, restart persistence, opt-out and paused gaps. | — | — |
| HIST-02 | History field coverage — Timestamp, CPU, highest CPU probe, RAM used/total, swap, battery, speed limit, free storage and aggregate network down/up. | Present | Check actual stored/CSV fields and missing values. GPU/disk and every sensor channel are not stored by this baseline. | — | — |
| HIST-03 | History retention bounds — Up to 30 days / 43,200 rows in bounded SQLite/WAL storage; max_page_count 4096 and WAL checkpointing in the Mac implementation. | Present | Use temporary databases to verify pruning, row cap and bounded growth. | — | — |
| HIST-04 | History ranges and aggregation — 1h, 24h, 7d and 30d views; at most 720 averaged chart buckets with unfilled gaps. | Present | Compare raw rows to bucket averages; single-point and empty ranges remain readable. | — | — |
| HIST-05 | Raw CSV export — Explicit save dialog exports available raw rows in selected range, with timestamp and units in headers. | Present | Verify raw rows rather than chart averages, unavailable blanks and safe destination handling. | — | — |
| HIST-06 | History privacy — No process names, Wi-Fi names, paths, inventories or AI conversations in persistent history. Database is not exposed through MCP. | Present | Inspect schema and exports; enable MCP History and verify it still shares session series only. | — | — |
| HIST-07 | Alert rules — Opt-in CPU, highest CPU probe, low battery, low free storage and serious/critical OS thermal-state rules. | Present | Test rule boundaries and unavailable sources; thresholds are preferences, not hardware safety limits. | — | — |
| HIST-08 | Alert stability — Three consecutive valid samples, stale rejection, sequence reset across gaps and ten-minute per-rule cooldown. | Present | Use deterministic fresh/stale/duplicate/gapped samples and cooldown fixtures. | — | — |
| HIST-09 | Alert delivery and retention — Session-local alert list capped at 100; optional OS notifications request permission only when enabled. | Present | Check denial, restart, cap, opt-out and no automatic remediation. | — | — |
| HIST-10 | Alert defaults and thresholds — Alerts/notifications default off; default thresholds CPU 95%, temperature 90°C, battery 20%, free storage 10 GiB. | Present | Confirm first-launch state and saved threshold restoration; platform changes need documented rationale. | — | — |
| HIST-11 | Full sensor/GPU/disk history — Complete per-channel persistent history is not implemented. | Planned | Keep future-only rather than advertising all-sensor history in current descriptions. | — | — |

### Health and reviewed maintenance

| ID | Feature / required behaviour | Intel v0.5 | Acceptance check | Apple silicon | Windows 11 |
|---|---|---|---|---|---|
| CARE-01 | Health guidance — Battery, storage, memory and practical backup/workload guidance; observations rather than automatic repair. | Present | Inspect advice against missing data; no promised improvement or clean bill of health. | — | — |
| CARE-02 | Disk health review — User-started bounded startup-volume/backing-disk information and available SMART status, with explicit limits. | Best effort | No First Aid/repair command; Verified SMART does not rule out failure. | — | — |
| CARE-03 | Startup review — Bounded launch-configuration presence review; configuration presence is not proof a service is running. | Limited | Verify bounds, inaccessible entries and no enable/disable action. | — | — |
| CARE-04 | Backup indication — Latest Time Machine backup indication where available; not content/restore verification or proof of no backup. | Best effort | Use a trustworthy native backup indication or say unavailable; do not invent a Windows Time Machine result. | — | — |
| CARE-05 | Possible leftovers — Bounded cache/Application Support candidates compared with supplied app IDs; no exact match is not proof of junk. | Limited | Do not scan candidates against an empty app inventory; show helper/shared/nonstandard-install caveats. | — | — |
| CARE-06 | Eligible cache selection — Only eligible direct user-cache child directories; block Apple/own app, running-app matches/prefixes, hidden/invalid names, links, nonfolders and non-owned folders. | Present | Test each exclusion with temporary fixtures. | — | — |
| CARE-07 | Exact preview and confirmation — Show exact selected paths and estimated sizes before a separate Move to Trash confirmation. | Present | Cancel each stage and verify no file mutation; never treat size as guaranteed recoverable space. | — | — |
| CARE-08 | Revalidation before action — Recheck current eligibility and preview identity/modification data before moving a selected cache folder. | Present | Change a temporary fixture after preview and require rejection; use native file identity semantics. | — | — |
| CARE-09 | Recoverable cache action only — Use macOS Trash / a correctly scoped Windows Recycle Bin equivalent. No permanent erase or automatic cleaning. | Present | Fixture-test reversibility where practical; real user-cache action needs explicit user selection/confirmation. | — | — |
| CARE-10 | No broader repair actions — App support, preferences and leftover removal stay review-only. No account/sync toggles, startup changes, disk repair or AV changes. | Present | Verify UI, commands and MCP remain inside this boundary. | — | — |
| CARE-11 | Scheduled automatic maintenance — No automatic cache cleaning, scheduled repair routines or junk guarantees. | Planned | Keep future-only; scheduling monitoring is not permission to modify files. | — | — |

### Optional CPU load check

| ID | Feature / required behaviour | Intel v0.5 | Acceptance check | Apple silicon | Windows 11 |
|---|---|---|---|---|---|
| LOAD-01 | Bounded user-started CPU check — One utility-priority CPU worker, at most ten seconds, explicit Stop and session report. | Present | Use synthetic guards first; no stress workload as part of routine automated tests. | — | — |
| LOAD-02 | Start guards — Fresh sample within ten seconds, available CPU probe below 80°C, no serious/critical thermal state and battery not below 20% when reported. | Present | Test unavailable/stale/hot/low-battery conditions; no trustworthy temperature means blocked. | — | — |
| LOAD-03 | Run guards and inactivity — Stop at sampled 85°C guard, stale/unavailable thermal data, serious/critical state, user Stop or app inactivity. | Present | Verify ownership/cancellation and no orphan worker; five-second sampling can miss spikes. | — | — |
| LOAD-04 | Load-check report — Outcome, timing, iteration count and unique sampled CPU/temperature/fan readings; last report appears in Diagnostics. | Present | Check incomplete/cancelled outcomes and unique sample timestamps; no safety certification claim. | — | — |
| LOAD-05 | Full stress/benchmark suite — All-core, GPU, disk and certified stability benchmarks are not implemented. | Unavailable | Do not label the short one-worker check a full Mac/PC stress test. | — | — |

### Optional AI and MCP

| ID | Feature / required behaviour | Intel v0.5 | Acceptance check | Apple silicon | Windows 11 |
|---|---|---|---|---|---|
| AI-01 | No embedded AI runtime — Optional provider-neutral local stdio MCP; companion reads approved cached snapshots, not sensors directly. No listening network port. | Present | Run native stdio integration tests; the distributed companion requires no Python/Node/model download. | — | — |
| AI-02 | Exactly two read-only tools — Expose sharing_status and read_snapshot only, with initialization/ping/tool protocol handling. | Present | Reject unknown tools, arbitrary arguments/paths/commands and calls before initialization. | — | — |
| AI-03 | Nine category controls — CPU, sensors, memory, battery, storage, network, processes, recent session graphs and hardware. | Present | Toggle each category independently; omitted scope must omit its measurements. | — | — |
| AI-04 | Select all and deselect all — Select all selects categories with anonymous process rows; Deselect all clears every category and names. | Present | Test both buttons, emitted projection and saved state. | — | — |
| AI-05 | Separate process-name consent — Names require a separate opt-in and enabled process scope. Rows otherwise use non-stable anonymous labels, up to 20. | Present | No PID/path leakage; removing process scope resets effective name sharing. | — | — |
| AI-06 | Remember choices, not sharing — Category/name choices persist locally; master Allow AI access always starts off on launch. | Present | Restart after sharing and confirm no measurements are published until a new explicit opt-in. | — | — |
| AI-07 | AI History scope boundary — At most 120 recent CPU/temperature/memory session points per permitted series; underlying scope must also be selected. No persistent database access. | Present | Test scope intersections, limits and pause/restart gaps. | — | — |
| AI-08 | Snapshot expiry and privacy — Private atomic snapshot, owner/access checks, no links, <=256 KiB and publication lease 20 seconds. | Present | Test wrong ownership/permissions, links, oversized/stale files and expired snapshots. | — | — |
| AI-09 | Immediate revocation — Turning sharing off, deselecting all, pausing or normal quit removes the snapshot; removed scopes do not survive projection updates. | Present | Require fresh tool calls; a crashed last snapshot expires. Already received client data cannot be recalled. | — | — |
| AI-10 | Protocol resource bounds — Incoming messages <=64 KiB; snapshot/status reads limited to eight per second per companion. | Present | Test framing, oversized messages, rate limit and recovery without extra sensor polling. | — | — |
| AI-11 | Sensitive fields excluded — No usernames, file lists, paths, network names/addresses, device serials or process IDs in MCP; names only through separate consent. Process-name text is untrusted data. | Present | Use privacy fixtures, malicious process-name strings and exact response inspection. | — | — |
| AI-12 | No AI actions — MCP cannot start network/stress tests, scans, cleanup, process termination, software installation or settings changes. | Present | Compare tool list and implementation; reject attempted action prompts/tools. | — | — |
| AI-13 | Client configuration and disclosures — Copy actual executable/--mcp configuration; compatible local-stdio host needed. Cloud AI may transmit allowed readings to its provider. | Present | Test each named client/edition separately; never claim universal ChatGPT/Claude/Grok compatibility. | — | — |
| AI-14 | Generic prompts and privacy trials — Maintain diagnostic prompts, timestamps/uncertainty instructions and fresh-conversation scope/revocation tests. | Present | Run relevant examples on each platform with selected permissions and anonymised evidence only. | — | — |

### Diagnostics, settings and updates

| ID | Feature / required behaviour | Intel v0.5 | Acceptance check | Apple silicon | Windows 11 |
|---|---|---|---|---|---|
| RELEASE-01 | Reviewed diagnostic export — Preview allowlisted JSON, then explicit Save or Cancel; no automatic upload. Includes system metrics, sensor statistics and last CPU-check report when available. | Present | Inspect exact fields. GPU/disk and every feature are not automatically included by this baseline. | — | — |
| RELEASE-02 | Diagnostic redaction — Exclude process names/PIDs, usernames, network names/addresses, paths, device/serial identifiers and inventories. Developer --probe is separate and not redacted. | Present | Use identifier fixtures; verify probe output is never used as a public report or MCP source. | — | — |
| RELEASE-03 | Menu bar or tray monitor — Opt-in compact CPU/RAM status, show window, pause/resume, check updates and Quit using the existing collector. | Present | Verify off by default, no login registration and platform-native tray/menu behaviour. | — | — |
| RELEASE-04 | Explicit background mode — Separate opt-in requiring menu bar/tray mode; Quit always stops the process. | Present | Check first-launch defaults and closed/inactive/reopen/quit lifecycle. | — | — |
| RELEASE-05 | Manual compatible-version check — Small HTTPS manifest supplies version/build/OS/architecture compatibility, notes and approved installer link. | Present | Fixture-test incompatible architecture/OS, malformed/oversized manifests and allowed download origins/paths. | — | — |
| RELEASE-06 | Opt-in daily checks — Automatic checks start off; at most one attempt per day while sampling, including after failures. No readings/inventories are sent. | Present | Check attempt timestamp on failure, cancellation/timeouts and no five-second retry loop. | — | — |
| RELEASE-07 | User-controlled installation — Offer approved download link; no silent self-replacement. Published SHA-256 supports independent checking, not in-app cryptographic verification. | Present | Verify user review, installer route and truthful signing status. | — | — |
| RELEASE-08 | Script-free Intel installer — Unsigned/unnotarised pkg installs one app to Applications; no install scripts, helper, daemon or maintenance task. ZIP alternative available. | Present | Inspect payload architecture/version and scripts; equivalent Windows packaging must disclose any new behaviour. | — | — |
| RELEASE-09 | Signing and notarisation — Signing preparation script exists, but no valid identities were available; public Intel preview is unsigned. | Planned | Do not claim signed/notarised distribution. Windows signing is a separate pending platform task. | — | — |
| RELEASE-10 | Removal and opening guidance — Document installation, trusted-download opening, unsigned limitations, quit-before-update and normal app removal; never disable security globally. | Present | Test the actual installation path on target hardware; document retained local data accurately. | — | — |

### Documentation, media and project continuity

| ID | Feature / required behaviour | Intel v0.5 | Acceptance check | Apple silicon | Windows 11 |
|---|---|---|---|---|---|
| DOC-01 | Open source and source continuity — MIT source on GitHub; platform work in separate branch/directory with Intel CI retained. | Present | Keep Intel source/tests/releases working; identify commit and build architecture in evidence. | — | — |
| DOC-02 | Feature and privacy descriptions — Current README, platform limits, release guide, installation guide and public descriptions agree with actual capabilities. | Present | Check language for unsupported, unavailable, staged and preview features; remove superseded claims. | — | — |
| DOC-03 | Lookbook and manual — Current Intel 30-page lookbook/manual; actual v0.5 and archived v0.3 captures are labelled. | Present | Update target-platform captures and coverage after hardware validation, without presenting archive shots as new. | — | — |
| DOC-04 | AI setup and troubleshooting guide — Connection guide, generic prompts and current 20-page AI handbook with consent, uncertainty and read-only boundaries. | Present | Verify platform-specific paths/configuration and current client documentation. | — | — |
| DOC-05 | Desktop explainer and media — One-minute 1920x1080/30fps desktop explainer; simulated figures and staged interactions labelled, CC0 music credited, captions/transcript. No voiceover per current user decision. | Present | Check video playback, credits, version labels and no real identifiers in public media. | — | — |
| DOC-06 | Social copy and brand kit — Maintain Code by Kulmedia credit, consistent icon/palette, social copy and licence provenance; prior third-party product branding removed. | Present | Check new assets and app/public copy for branding regressions. | — | — |
| DOC-07 | Published downloads and asset archive — Project page installer/ZIP, documentation, video and private Drive source/site/media archive remain current. | Present | Compare versions/hashes where available and actual download/playback; keep other website paths unchanged. | — | — |
| DOC-08 | Validation record — Intel baseline has 117 core and 16 native stdio checks; initial physical validation MacBookPro15,1. No live speed/stress/real cache cleanup run during release QA. | Limited | Run current relevant tests and record physical checks separately; code presence or compilation alone is not hardware validation. | — | — |
| DOC-09 | Platform-specific sensor validation — Wider Intel validation and Apple silicon physical providers/testing remain pending; Windows implementation not validated by the Intel release. | Planned | Record exact model/chip/OS, sources, omissions and measured overhead before compatibility claims. | — | — |
| DOC-10 | Other server platforms — Windows Server, Linux server and remote administration are roadmap proposals, outside these desktop editions. | Planned | Keep separate scope; do not advertise them as included. | — | — |

## Required comparison report when asked

For each target edition, record:

- Platform, app version/build, source commit, Mac/PC model, chip/CPU/GPU, OS and test date.
- Every feature ID with status and evidence; count future-only rows separately from current baseline requirements.
- Missing/partial features, unsupported providers and reasoned not-applicable cases. Do not label all of them completed.
- Tests actually run, tests not run, native hardware checks, resource observations and privacy/safety regressions.
- UI page comparison, installer architecture/signing status, update route and documentation/download consistency.
- A prioritised list of remaining work that preserves Intel compatibility. Cite files/tests/screenshots without publishing private process lists, network identifiers or raw probe output.

Suggested request: **“Compare the Apple silicon and Windows 11 builds with the shared Intel v0.5 feature reference. Show verified coverage, gaps and remaining tests by feature ID.”**

## Changelog

- **1.0 — 16 December 2026:** Frozen Intel v0.5 inventory and limits; created separate evidence columns for Apple silicon and Windows 11. No platform implementation or system setting changed.
