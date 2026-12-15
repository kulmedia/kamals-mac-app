# Kamal’s Mac App — user guide

Code by Kulmedia · Version 0.2 · Early development

## What the app does

Kamal’s Mac App helps you see how your Mac is working and spot patterns worth investigating. It shows live system readings and brings temperatures, cooling, power and busy processes into one view where access is available. It does not diagnose a hardware fault from a single reading.

The current app is read-only: it cannot change settings, control fans, stop processes, delete caches, repair disks or alter accounts.

## Start the app

Follow the build instructions in the repository README, then open the generated `KamalsMacApp.app`. This is a local unsigned development build, not a signed public release. No administrator password or helper installation is required by the app. If macOS or your environment blocks access, the affected readings remain unavailable; do not disable security protections to obtain them.

The app reads the machine it runs on. The model shown in the sidebar comes from macOS; it is no longer a simulated target profile.

## Overview

- **CPU & throttling:** CPU load is the share of CPU ticks spent working between samples. The macOS speed-limit percentage, when available, is a performance limit; it does not identify its cause. Thermal pressure is macOS’s qualitative state, not a temperature.
- **Temperatures:** named Intel SMC keys are best-effort mappings. The prominent CPU temperature is the highest valid reading among the sampled TC probes. CPU proximity is shown separately and can be substantially lower. This is not a calibrated junction-temperature claim. An unavailable channel is not a zero reading.
- **Cooling:** fan 0 and fan 1 show firmware numbering. Physical left/right mapping has not yet been verified. Maximum RPM is the firmware-reported maximum, not a command to the fan.
- **Battery & charger:** percentage, condition, cycles and charging state are separate facts. Adapter watts are macOS-reported capability, not actual power consumption or independently verified USB-C negotiation. Battery power is derived from exposed voltage/current: positive means charging and negative means discharging. These best-effort values need comparison with System Information on your machine.
- **Memory:** used memory is active + wired + compressor bytes. This differs from Activity Monitor’s complete presentation and is not a memory-pressure measurement.
- **Storage:** free space and capacity describe the volume containing your home directory. APFS shared capacity, snapshots and purgeable space can make other tools report different totals.
- **Network:** rates include active `en*` interfaces only. VPN and loopback traffic are excluded. They are not total Internet usage.
- **GPU and disk throughput:** currently unavailable; no replacement values are fabricated.

Graphs contain real samples gathered since launch, with at most 720 points per series. They are not a preloaded hour of data and do not survive quitting.

## Activity

Accessible processes are sampled every 15 seconds while active. CPU percentages need two observations, so initial rows show unavailable CPU until the next process sample. 100% means one logical CPU core; a process may exceed 100%.

Bitdefender and Contacts-related names are highlighted when observed. A process name cannot tell you which antivirus scan or Contacts account is responsible. “Not observed / inaccessible” does not prove the process is stopped. There are no kill or disable controls.

## Sensors

Choose **Discover temperature & fan channels** for an on-demand Intel SMC inventory. It lists raw keys and supported numeric readings as a timestamped snapshot. Unknown encodings remain unavailable. The inventory is not a verified map of every sensor in the computer, and it does not continuously refresh.

## Health and cache review

Health shows battery/storage information and a short routine checklist. Choose **Review user cache sizes** to inspect the current user’s cache directory. The scan skips symlinks and protected locations, stops after roughly three seconds or 10,000 entries, and shows the 15 largest groups by allocated size. Partial results are labelled. Shared filesystem blocks mean the sizes are estimates, not guaranteed recoverable space.

Nothing is deleted. Cache clearing and app leftovers review are planned. Before removal is added, the app must show exact paths, ownership, expected effects and a final confirmation. Routine cache clearing can trigger rebuilding work; it is not a fix for thermal throttling, battery wear or an underpowered charger.

## Keep the app light

Readings update on one five-second schedule while the app is active; process reads happen every third update. It pauses sampling when inactive. Use **Pause** to hold readings, **Resume** to continue or the refresh button for a manual sample. Closing the window quits the app. There is no resident menu bar service yet.

## Privacy and open source

No analytics or network requests are made by the app. Chart history stays in memory. The command-line `--probe` prints machine readings and up to 20 process entries only when you explicitly run it; do not publish that output without reviewing it. No diagnostic file is uploaded automatically.

The project is MIT-licensed at https://github.com/kulmedia/kamals-mac-app. About displays **Code by Kulmedia**. Please report the app version, macOS version, Mac model and which reading is missing when filing an issue; redact private data.
