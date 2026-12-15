# Tool and naming research

Reviewed 15 December 2026. Recommendations are for implementation planning; none of these applications was installed, executed for maintenance or bundled by this work.

| Reference | Useful idea | Decision |
|---|---|---|
| [Stats](https://github.com/exelban/stats) | Broad monitoring and Intel SMC coverage; MIT licence | Reference for validation; direct native providers keep this app small. No code vendored in this version. |
| [SMCKit](https://github.com/beltex/SMCKit) | Intel SMC protocol and limitations | Research reference; legacy tooling and private API constrain distribution. No write commands exposed by this app. |
| [smartmontools](https://github.com/smartmontools/smartmontools) | SMART/NVMe storage health | Candidate optional future diagnostic integration, subject to macOS/device access and GPL-2.0 distribution review. Not bundled; no daemon planned. |
| [OnyX](https://www.titanium-software.fr/en/onyx.html) | Targeted maintenance with OS-specific versions | Feature reference only. Proprietary code not copied. Avoid a generic “run everything” routine. |
| [Pearcleaner](https://github.com/alienator88/Pearcleaner) | App leftovers and understandable review flows | Source-available/fair-code terms; not an MIT dependency. Do not copy without verifying the exact licence and compatibility. |
| [Apple storage guidance](https://support.apple.com/en-gb/102624) | Review actual storage use and unneeded files | Prefer native volume readings and an explicit file review. Cache rebuilding can consume resources. |
| [Disk Utility](https://support.apple.com/guide/disk-utility/repair-a-storage-device-dskutl1040/mac) | Targeted filesystem checks/repair | Guidance now; no unattended repair. Back up before repair. |
| [Apple battery condition](https://support.apple.com/guide/mac-help/check-the-condition-of-your-computers-battery-mh20865/mac) | Read system-reported condition | Present health, cycles and charging as separate facts. No charge-control or settings writes. |

## Installed OnyX review

Inspected `/Applications/OnyX.app`, version **4.8.5**, and its English bundled help. Did not launch its scripts, run a task, change preferences or copy code/assets. These local findings are specific to that installed version.

- **Add first:** volume information, battery/memory information, bounded cache size inventory, readable diagnostic records and file checksums on demand.
- **Later, with exact review:** app leftovers, selective user cache removal and developer cache review. Xcode archives and old media libraries can contain valuable data; they must not be classified as disposable caches.
- **Advanced repairs only:** Spotlight reindexing, Launch Services rebuilding and Mail rebuilding. OnyX documents that Spotlight reindexing can increase CPU heat and fan activity. Launch Services rebuilding can change document/web application associations.
- **Keep out of automatic health routines:** APFS snapshot deletion, system-wide cache removal, clearing browser history, deleting print jobs, wallpaper resets, scheduled shutdown and settings tweaks. OnyX documents recovery consequences from snapshot deletion and temporary volume locking during filesystem verification.
- **Audit trail:** explain exactly what an eventual maintenance action would do, record user-approved actions locally and offer cancellation where practical. Do not schedule repairs just because time has elapsed.

## Naming

The original working name MagicMac conflicts with an existing [MagicMac repository](https://github.com/th-otto/MagicMac), historic [MagicMacX software](https://www.dsd.net/prod/mac/mmx.php?pmode=overview) and a [MagicMac Cleaner listing](https://www.no-subscription.com/apps/magicmac-cleaner).

The user chose **Kamal’s Mac App**. Repository slug: `kamals-mac-app`; executable/bundle folder: `KamalsMacApp`; About credit: **Code by Kulmedia**. A preliminary exact-name web search found no obvious exact-match application, but that is not trademark clearance or a comprehensive availability search.

## Design and compatibility

[Apple’s current macOS design](https://www.apple.com/os/macos/) emphasises readable native controls and refined glass materials. Keep native navigation, with app-local dark graphite, neon purple/cyan accents and restrained surfaces, as requested. Intel compatibility takes priority over requiring a newer Apple-silicon-only OS. This build uses the installed SDK and macOS 14+ controls; newer-only visual APIs are not implemented.
