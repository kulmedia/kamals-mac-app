# Windows prototype validation

## UI and deployment

| Option | Deployment and resource considerations |
| --- | --- |
| WPF | In-process Windows desktop UI and vector chart drawing, with installed .NET Framework/WPF on this PC. No bundled browser runtime, additional app SDK, package restore or driver. Uses managed runtime and WPF graphics resources, measured below. |
| WinUI 3 | Modern Fluent controls and Windows App SDK features. Requires Windows App SDK tooling and a packaged or unpackaged runtime deployment plan. Measure on the same machine before making any comparative resource claims. |

WPF was selected to ship and measure the prototype with the installed tooling. WinUI 3 remains an option if a later build needs Fluent controls or Windows App SDK integration that justifies the additional deployment steps.

## Validation method

Build on Windows 11 and run the WPF and real stdio integration tests. Measure CPU time, working set and private bytes over a timed interval with the Dashboard open, sharing off and inventories idle. Convert CPU seconds to a percentage of total machine capacity using the logical processor count. Repeat for Cockpit, minimized state, process churn, inventories and active MCP access before setting budgets. Record machine-specific results privately.

## Sensor and protection research

- Prefer documented Windows per-engine GPU performance counters where the driver exposes them. Validate on supported WDDM hardware and account for multiple engines and adapters before presenting an aggregate.
- LibreHardwareMonitor is MPL 2.0 with separately licensed portions. Its documented hardware access can require administrator privileges and use kernel drivers. Defer integration pending file-level licence/notice review, hardware-specific validation and explicit agreement to any privileged component. It is absent from this build.
- Open Hardware Monitor is another MPL 2.0 candidate. Review project maintenance, Windows 11 driver compatibility and dependency notices before adoption. It is absent from this build.
- Evaluate SetupAPI/Configuration Manager for present devices without serial numbers and Windows Security Center health APIs for applicable protection categories. Aggregate Security Center health and per-product presence must be displayed as distinct claims.

## References

- [Microsoft Windows App SDK](https://learn.microsoft.com/windows/apps/windows-app-sdk/)
- [GetSystemTimes](https://learn.microsoft.com/windows/win32/api/processthreadsapi/nf-processthreadsapi-getsystemtimes)
- [GlobalMemoryStatusEx](https://learn.microsoft.com/windows/win32/api/sysinfoapi/nf-sysinfoapi-globalmemorystatusex)
- [GetSystemPowerStatus](https://learn.microsoft.com/windows/win32/api/winbase/nf-winbase-getsystempowerstatus)
- [Windows Installer uninstall registry](https://learn.microsoft.com/windows/win32/msi/uninstall-registry-key)
- [LibreHardwareMonitor](https://github.com/LibreHardwareMonitor/LibreHardwareMonitor)
- [Open Hardware Monitor](https://github.com/openhardwaremonitor/openhardwaremonitor)
- [MCP stdio transport](https://modelcontextprotocol.io/specification/2025-11-25/basic/transports)
