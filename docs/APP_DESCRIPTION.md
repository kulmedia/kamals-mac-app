# Kamal’s Mac App

**See the signals. Understand your Mac.**

Kamal’s Mac App is an open-source, native macOS health dashboard by Kulmedia. Choose a clean card Dashboard or an instrument-led Cockpit, then click a card for a larger live view. Graphite surfaces, purple and cyan instruments and clear units carry through the detailed pages.

Observe CPU load and reported performance limits, available Intel temperature probes, both fans, battery condition and adapter capability. Investigate accessible process CPU and RAM activity, including Bitdefender and Contacts observations; compare installed app bundle sizes; review storage, mounted drives, USB devices, printer queues and known antivirus components. Best-effort GPU utilisation and disk activity appear when supported; unavailable sensors stay labelled.

The v0.5 Intel preview adds bounded local history with raw CSV export, configurable alerts, opt-in menu bar/background monitoring, user-started Wi-Fi download/upload testing with latency and responsiveness, and small compatible-version checks. Optional MCP lets a compatible AI client read only the categories you choose. There is no built-in AI model and no repair or command tools. Category choices stay local; sharing always starts off.

Maintenance reviews disk/SMART information, startup configuration, a backup indication and possible leftovers without changing settings. A separate cache action shows exact eligible user-cache paths and requires explicit confirmation before moving them to Trash. No automatic cleanup, permanent erase, fan overrides, RAM purge, process killing or system-setting changes occur.

Built with SwiftUI and Swift Charts, one shared sampler and bounded work, the app has no web runtime, telemetry, privileged helper, login item or daemon. Numeric history remains local. Network tests and update checks contact their services only as disclosed; cloud AI clients may send allowed readings to their provider. Test payload files are not saved. The optional short CPU check deliberately generates load only when requested.

**Availability:** v0.5 development preview for Intel Macs on macOS 14+. The app and installer are unsigned and not notarised. Apple silicon sensor support and physical validation remain pending; Windows and server editions are future proposals. Nominal CPU clock is not live frequency; GPU power is unavailable. Sensor coverage varies by Mac. This is an observation tool, not an automatic repair service or a substitute for backups and hardware diagnosis.

Get the installer and 30-page lookbook: https://kulmedia.com/kamals-mac-app/

Source and contribution guide: https://github.com/kulmedia/kamals-mac-app

**Code by Kulmedia · Open source under the MIT License.**
