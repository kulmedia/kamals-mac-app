using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Management;
using System.Runtime.InteropServices;

namespace Kulmedia.WindowsMonitor
{
    internal sealed class WindowsCounters : IDisposable
    {
        [StructLayout(LayoutKind.Explicit, Size = 16)]
        private struct Value
        {
            [FieldOffset(0)] internal uint Status;
            [FieldOffset(8)] internal double Number;
        }

        [DllImport("pdh.dll", CharSet = CharSet.Unicode)] private static extern uint PdhOpenQuery(string source, UIntPtr user, out IntPtr query);
        [DllImport("pdh.dll", CharSet = CharSet.Unicode)] private static extern uint PdhAddEnglishCounter(IntPtr query, string path, UIntPtr user, out IntPtr counter);
        [DllImport("pdh.dll")] private static extern uint PdhCollectQueryData(IntPtr query);
        [DllImport("pdh.dll")] private static extern uint PdhGetFormattedCounterValue(IntPtr counter, uint format, IntPtr type, out Value value);
        [DllImport("pdh.dll")] private static extern uint PdhCloseQuery(IntPtr query);

        private readonly IntPtr query;
        private readonly Dictionary<string, IntPtr> counters = new Dictionary<string, IntPtr>();
        private bool ready;

        internal WindowsCounters()
        {
            if (PdhOpenQuery(null, UIntPtr.Zero, out query) != 0) return;
            Add("Page reads", @"\Memory\Pages Input/sec");
            Add("Page writes", @"\Memory\Pages Output/sec");
            Add("Disk reads", @"\PhysicalDisk(_Total)\Disk Read Bytes/sec");
            Add("Disk writes", @"\PhysicalDisk(_Total)\Disk Write Bytes/sec");
            Add("Pagefile use", @"\Paging File(_Total)\% Usage");
            Add("CPU performance", @"\Processor Information(_Total)\% Processor Performance");
        }

        private void Add(string name, string path)
        {
            IntPtr counter;
            if (PdhAddEnglishCounter(query, path, UIntPtr.Zero, out counter) == 0)
                counters.Add(name, counter);
        }

        internal void Read(Sample sample)
        {
            bool primed = ready;
            ready = query != IntPtr.Zero && counters.Count != 0 && PdhCollectQueryData(query) == 0;
            if (!ready || !primed) return;
            sample.PagesIn = Read("Page reads");
            sample.PagesOut = Read("Page writes");
            sample.DiskRead = Read("Disk reads");
            sample.DiskWrite = Read("Disk writes");
            sample.PagefileUse = Read("Pagefile use");
            sample.CpuPerformance = Read("CPU performance");
        }

        private double? Read(string name)
        {
            IntPtr counter;
            Value value;
            const uint formatDoubleNoCap = 0x00000200 | 0x00008000;
            if (!counters.TryGetValue(name, out counter) ||
                PdhGetFormattedCounterValue(counter, formatDoubleNoCap, IntPtr.Zero, out value) != 0 ||
                value.Status > 1 || double.IsNaN(value.Number) || double.IsInfinity(value.Number) || value.Number < 0)
                return null;
            return value.Number;
        }

        public void Dispose()
        {
            if (query != IntPtr.Zero) PdhCloseQuery(query);
        }
    }

    internal static class NvidiaSensors
    {
        private const string Library = "nvml.dll";
        private const DllImportSearchPath SearchPath = DllImportSearchPath.System32;
        [StructLayout(LayoutKind.Sequential)]
        private struct Utilization { public uint Gpu, Memory; }

        [DefaultDllImportSearchPaths(SearchPath)]
        [DllImport(Library, CallingConvention = CallingConvention.Cdecl)] private static extern int nvmlInit_v2();
        [DefaultDllImportSearchPaths(SearchPath)]
        [DllImport(Library, CallingConvention = CallingConvention.Cdecl)] private static extern int nvmlShutdown();
        [DefaultDllImportSearchPaths(SearchPath)]
        [DllImport(Library, CallingConvention = CallingConvention.Cdecl)] private static extern int nvmlDeviceGetCount_v2(out uint count);
        [DefaultDllImportSearchPaths(SearchPath)]
        [DllImport(Library, CallingConvention = CallingConvention.Cdecl)] private static extern int nvmlDeviceGetHandleByIndex_v2(uint index, out IntPtr device);
        [DefaultDllImportSearchPaths(SearchPath)]
        [DllImport(Library, CallingConvention = CallingConvention.Cdecl)] private static extern int nvmlDeviceGetUtilizationRates(IntPtr device, out Utilization value);
        [DefaultDllImportSearchPaths(SearchPath)]
        [DllImport(Library, CallingConvention = CallingConvention.Cdecl)] private static extern int nvmlDeviceGetTemperature(IntPtr device, uint sensor, out uint celsius);
        [DefaultDllImportSearchPaths(SearchPath)]
        [DllImport(Library, CallingConvention = CallingConvention.Cdecl)] private static extern int nvmlDeviceGetFanSpeed(IntPtr device, out uint value);
        [DefaultDllImportSearchPaths(SearchPath)]
        [DllImport(Library, CallingConvention = CallingConvention.Cdecl)] private static extern int nvmlDeviceGetPowerUsage(IntPtr device, out uint milliwatts);

        internal static string Read()
        {
            if (!System.IO.File.Exists(System.IO.Path.Combine(Environment.SystemDirectory, Library)))
                return "NVIDIA driver provider unavailable.";
            try
            {
                if (nvmlInit_v2() != 0) return "NVIDIA driver declined the sensor query.";
                try
                {
                    uint count;
                    if (nvmlDeviceGetCount_v2(out count) != 0 || count == 0)
                        return "No NVIDIA adapter accessible through the driver.";
                    var rows = new List<string>();
                    for (uint i = 0; i < Math.Min(8u, count); i++)
                    {
                        IntPtr device;
                        if (nvmlDeviceGetHandleByIndex_v2(i, out device) != 0) continue;
                        uint temperature, fan, power;
                        Utilization usage;
                        rows.Add("NVIDIA adapter " + (i + 1) + "\n  GPU activity: " +
                            Format(nvmlDeviceGetUtilizationRates(device, out usage), usage.Gpu, "%", 100) +
                            "\n  GPU temperature: " + Format(nvmlDeviceGetTemperature(device, 0, out temperature), temperature, " °C", 150) +
                            "\n  GPU fan: " + Format(nvmlDeviceGetFanSpeed(device, out fan), fan, "% of rated policy speed", 200) +
                            "\n  GPU power: " + Format(nvmlDeviceGetPowerUsage(device, out power), power / 1000.0, " W", 2000));
                    }
                    return rows.Count == 0 ? "No accessible NVIDIA adapter." : string.Join("\n\n", rows);
                }
                finally { nvmlShutdown(); }
            }
            catch (DllNotFoundException) { return "NVIDIA driver provider unavailable."; }
            catch (EntryPointNotFoundException) { return "NVIDIA driver does not expose the required query."; }
            catch (BadImageFormatException) { return "NVIDIA driver library architecture does not match."; }
        }

        private static string Format(int result, double value, string unit, double maximum)
        {
            return result == 0 && value <= maximum ? value.ToString("0.#") + unit : "Unavailable";
        }
    }

    internal static class Hardware
    {
        [DllImport("wscapi.dll")]
        private static extern int WscGetSecurityProviderHealth(uint providers, out int health);

        internal static string Antivirus()
        {
            int health;
            int result = WscGetSecurityProviderHealth(4, out health);
            if (result != 0) return "Windows Security Center health is unavailable.";
            switch (health)
            {
                case 0: return "Windows Security Center reports good aggregate antivirus health.";
                case 1: return "Windows Security Center reports antivirus protection is unavailable or disabled.";
                case 2: return "Windows Security Center reports poor aggregate antivirus health.";
                case 3: return "Windows Security Center reports antivirus protection is snoozed.";
                default: return "Windows Security Center health is unavailable.";
            }
        }

        internal static string Devices()
        {
            return Query(@"root\cimv2", "SELECT Name, PNPClass FROM Win32_PnPEntity WHERE Present = TRUE", 81,
                row => Text(row, "Name") + " (" + Text(row, "PNPClass") + ")");
        }

        internal static string Startup()
        {
            return Query(@"root\cimv2", "SELECT Name FROM Win32_StartupCommand", 81,
                row => Text(row, "Name"));
        }

        internal static string StorageHealth()
        {
            return Query(@"root\Microsoft\Windows\Storage", "SELECT HealthStatus FROM MSFT_PhysicalDisk", 24,
                row =>
                {
                    switch (Text(row, "HealthStatus"))
                    {
                        case "0": return "Storage provider health: healthy.";
                        case "1": return "Storage provider health: warning.";
                        case "2": return "Storage provider health: unhealthy.";
                        default: return "Storage provider health: unavailable.";
                    }
                });
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct SystemBatteryState
        {
            public byte AcOnline, Present, Charging, Discharging, Spare0, Spare1, Spare2, Tag;
            public uint Maximum, Remaining;
            public int Rate;
            public uint EstimatedTime, DefaultAlert1, DefaultAlert2;
        }

        [DllImport("powrprof.dll")]
        private static extern uint CallNtPowerInformation(int level, IntPtr input, uint inputLength,
            out SystemBatteryState output, uint outputLength);

        internal static string Power()
        {
            const int systemBatteryStateLevel = 5;
            SystemBatteryState state;
            var status = CallNtPowerInformation(systemBatteryStateLevel, IntPtr.Zero, 0, out state,
                (uint)Marshal.SizeOf(typeof(SystemBatteryState)));
            if (status == 0 && state.Present == 0) return "Windows reports no system battery.";
            string details = "Battery energy and power readings unavailable from Windows.";
            if (status == 0)
            {
                var watts = BatteryWatts(state.Rate, state.Charging != 0, state.Discharging != 0);
                var runtime = state.Discharging != 0 && state.EstimatedTime > 0 && state.EstimatedTime <= 7 * 24 * 3600
                    ? TimeSpan.FromSeconds(state.EstimatedTime) : (TimeSpan?)null;
                details = "Estimated energy remaining: " +
                    (state.Maximum > 0 && state.Maximum != uint.MaxValue && state.Remaining != uint.MaxValue
                        ? (state.Remaining / 1000.0).ToString("0.0") + " Wh" : "Unavailable") +
                    "\nBattery power: " + (watts.HasValue ? Math.Abs(watts.Value).ToString("0.0") +
                        (watts.Value < 0 ? " W discharging" : " W charging") : "Unavailable") +
                    "\nWindows runtime estimate: " + (runtime.HasValue ? (int)runtime.Value.TotalHours +
                        " h " + runtime.Value.Minutes + " min" : "Unavailable");
            }
            return details + "\n\nBattery cycle count\n" +
                Query(@"root\wmi", "SELECT CycleCount FROM BatteryCycleCount", 8,
                    row => "Battery cycles: " + Text(row, "CycleCount")) +
                "\n\nBattery power comes from the battery report. It does not give the charger rating or wall power.";
        }

        internal static double? BatteryWatts(int milliWatts, bool charging, bool discharging)
        {
            if (charging == discharging || milliWatts == -1 || milliWatts == int.MinValue) return null;
            if ((charging && milliWatts <= 0) || (discharging && milliWatts >= 0)) return null;
            return milliWatts / 1000.0;
        }

        internal static string Sensors()
        {
            string zones = Query(@"root\wmi", "SELECT CurrentTemperature FROM MSAcpi_ThermalZoneTemperature", 16,
                row =>
                {
                    double? temperature = AcpiCelsius(row["CurrentTemperature"]);
                    return temperature.HasValue ? "ACPI thermal zone: " + temperature.Value.ToString("0.0") + " °C" : null;
                });
            string gpu = Query(@"root\cimv2",
                "SELECT UtilizationPercentage FROM Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine", 513,
                row => Convert.ToString(row["UtilizationPercentage"], CultureInfo.InvariantCulture));
            double? engine = gpu.Split('\n').Select(x =>
            {
                double number;
                return double.TryParse(x, NumberStyles.None, CultureInfo.InvariantCulture, out number) && number <= 100 ? (double?)number : null;
            }).Max();
            return "GPU activity (highest reported process-engine instance): " +
                (engine.HasValue ? engine.Value.ToString("0") + "%" : "Unavailable") +
                "\n\n" + NvidiaSensors.Read() + "\n\n" + zones + "\n\nACPI zones are firmware readings without a verified component mapping. " +
                "CPU package temperature and measured system fan RPM require a supported hardware provider.";
        }

        internal static double? AcpiCelsius(object raw)
        {
            double number;
            if (!double.TryParse(Convert.ToString(raw, CultureInfo.InvariantCulture), NumberStyles.None,
                CultureInfo.InvariantCulture, out number)) return null;
            double celsius = number / 10 - 273.15;
            return celsius >= -40 && celsius <= 150 ? (double?)celsius : null;
        }

        private static string Text(ManagementBaseObject row, string property)
        {
            string value = Convert.ToString(row[property]);
            return string.IsNullOrWhiteSpace(value) ? "Unavailable" : value.Replace('\r', ' ').Replace('\n', ' ');
        }

        private static string Query(string scope, string query, int maximum, Func<ManagementBaseObject, string> format)
        {
            var rows = new List<string>();
            try
            {
                var options = new EnumerationOptions { ReturnImmediately = true, Rewindable = false, Timeout = TimeSpan.FromSeconds(3) };
                using (var request = new ManagementObjectSearcher(scope, query, options))
                using (var result = request.Get())
                {
                    foreach (ManagementBaseObject row in result)
                    {
                        using (row)
                        {
                            if (rows.Count == maximum) { rows.Add("Partial results: display limit reached."); break; }
                            string value = format(row);
                            if (!string.IsNullOrWhiteSpace(value)) rows.Add(value.Substring(0, Math.Min(value.Length, 160)));
                        }
                    }
                }
            }
            catch (ManagementException) { return "Unavailable from Windows on this PC."; }
            catch (UnauthorizedAccessException) { return "Unavailable: Windows denied access."; }
            catch (System.Security.SecurityException) { return "Unavailable: Windows denied access."; }
            catch (COMException) { return "Unavailable from Windows on this PC."; }
            return rows.Count == 0 ? "No readings exposed by Windows." : string.Join("\n", rows);
        }
    }
}
