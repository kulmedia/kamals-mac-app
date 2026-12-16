# v0.5 release verification

Code by Kulmedia · 16 December 2026

- Intel release build completed for macOS 14+.
- 117 core checks passed: synthetic network output/cancellation/timeout, bounded temporary history, alert state, manifest validation, cache-path validation and existing monitoring/privacy checks.
- 16 native stdio MCP checks passed; only sharing_status and read_snapshot are exposed.
- Native UI reviewed for dashboards, expanded Wi-Fi, History, Alerts, Settings, Maintenance, AI connection, Updates and About. Remembered AI choices survived restart; sharing remained off. Menu bar toggle was checked and left off.
- Read-only disk/startup review completed. No live speed test, stress workload or real cache-to-Trash action was run during release QA.
- Thirty-page lookbook rendered and reviewed; archive screenshots are dated. AI handbook refreshed for v0.5.
- Installer is script-free, unsigned and unnotarised. No valid Developer ID identity was available.
- Physical Intel checks are initially on MacBookPro15,1. Wider coverage and energy profiling remain needed. Apple silicon sensor provider/hardware validation remains pending.
