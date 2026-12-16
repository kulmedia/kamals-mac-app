using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Net.NetworkInformation;
using System.Runtime.InteropServices;

namespace Kulmedia.WindowsMonitor
{
    internal sealed class Sample
    {
        public DateTime Time = DateTime.Now;
        public double? Cpu, Ram, PagesIn, PagesOut, Down, Up, WifiLink, Charge, AppCpu, DiskRead, DiskWrite;
        public ulong Total, Available;
        public long AppMemory;
        public string Power = "Unavailable";
        public string Battery = "Unavailable";
        public List<ProcessRow> Processes = new List<ProcessRow>();
    }

    internal sealed class ProcessRow
    {
        public string Name;
        public double? Cpu;
        public long Memory;
    }

    internal sealed class Collector : IDisposable
    {
        [StructLayout(LayoutKind.Sequential)]
        private struct MemoryStatus
        {
            public uint Length, Load;
            public ulong Total, Available, CommitLimit, CommitAvailable, Virtual, VirtualAvailable, Extended;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct PowerStatus
        {
            public byte AC, Flags, Percent, SystemStatus;
            public uint Remaining, Full;
        }

        [DllImport("kernel32.dll")] private static extern bool GetSystemTimes(out long idle, out long kernel, out long user);
        [DllImport("kernel32.dll")] private static extern bool GlobalMemoryStatusEx(ref MemoryStatus status);
        [DllImport("kernel32.dll")] private static extern bool GetSystemPowerStatus(out PowerStatus status);

        private long idle, total;
        private bool cpuReady;
        private readonly Stopwatch clock = Stopwatch.StartNew();
        private double previousTime, processTime, appTime;
        private TimeSpan appCpu;
        private Dictionary<string, Tuple<long, long>> adapters = new Dictionary<string, Tuple<long, long>>();
        private Dictionary<string, TimeSpan> previousProcesses = new Dictionary<string, TimeSpan>();
        private List<ProcessRow> lastProcesses = new List<ProcessRow>();
        private int tick;
        private readonly PerformanceCounter pagesIn = Counter("Memory", "Pages Input/sec");
        private readonly PerformanceCounter pagesOut = Counter("Memory", "Pages Output/sec");
        private readonly PerformanceCounter diskRead = Counter("PhysicalDisk", "Disk Read Bytes/sec", "_Total");
        private readonly PerformanceCounter diskWrite = Counter("PhysicalDisk", "Disk Write Bytes/sec", "_Total");

        internal static double? CpuPercent(long idleDelta, long totalDelta)
        {
            if (totalDelta <= 0 || idleDelta < 0 || idleDelta > totalDelta) return null;
            return 100.0 * (totalDelta - idleDelta) / totalDelta;
        }

        internal static double? Rate(long previous, long current, double seconds)
        {
            if (seconds <= 0 || previous < 0 || current < previous) return null;
            return (current - previous) / seconds;
        }

        private static PerformanceCounter Counter(string category, string counter, string instance = "")
        {
            try { return new PerformanceCounter(category, counter, instance, true); }
            catch (InvalidOperationException) { return null; }
            catch (UnauthorizedAccessException) { return null; }
        }

        private static double? Read(PerformanceCounter counter, bool ready)
        {
            if (counter == null) return null;
            try
            {
                float value = counter.NextValue();
                return ready && value >= 0 && !float.IsInfinity(value) ? (double?)value : null;
            }
            catch (InvalidOperationException) { return null; }
            catch (UnauthorizedAccessException) { return null; }
            catch (System.ComponentModel.Win32Exception) { return null; }
        }

        internal Sample Collect()
        {
            var sample = new Sample();
            double now = clock.Elapsed.TotalSeconds;
            long currentIdle, kernel, user;
            if (GetSystemTimes(out currentIdle, out kernel, out user))
            {
                long currentTotal = kernel + user;
                if (cpuReady) sample.Cpu = CpuPercent(currentIdle - idle, currentTotal - total);
                idle = currentIdle;
                total = currentTotal;
                cpuReady = true;
            }
            else cpuReady = false;

            var memory = new MemoryStatus { Length = (uint)Marshal.SizeOf(typeof(MemoryStatus)) };
            if (GlobalMemoryStatusEx(ref memory) && memory.Total > 0 && memory.Available <= memory.Total)
            {
                sample.Total = memory.Total;
                sample.Available = memory.Available;
                sample.Ram = 100.0 * (memory.Total - memory.Available) / memory.Total;
            }

            sample.PagesIn = Read(pagesIn, tick > 0);
            sample.PagesOut = Read(pagesOut, tick > 0);
            sample.DiskRead = Read(diskRead, tick > 0);
            sample.DiskWrite = Read(diskWrite, tick > 0);
            PowerStatus power;
            if (GetSystemPowerStatus(out power))
            {
                sample.Power = power.AC == 1 ? "AC connected" : power.AC == 0 ? "AC disconnected" : "AC state unavailable";
                if (power.Flags == 255) sample.Battery = "Battery state unavailable";
                else if ((power.Flags & 128) != 0) sample.Battery = "No system battery detected";
                else
                {
                    if (power.Percent <= 100) sample.Charge = power.Percent;
                    sample.Battery = (power.Flags & 8) != 0 ? "Charging" : "Battery detected";
                }
            }

            ReadNetwork(sample, now);
            if (tick++ % 3 == 0) ReadProcesses(now);
            sample.Processes = lastProcesses;
            using (var self = Process.GetCurrentProcess())
            {
                var currentCpu = self.TotalProcessorTime;
                if (appTime > 0 && now > appTime)
                    sample.AppCpu = 100 * (currentCpu - appCpu).TotalSeconds / (now - appTime) / Environment.ProcessorCount;
                appCpu = currentCpu;
                appTime = now;
                sample.AppMemory = self.WorkingSet64;
            }
            return sample;
        }

        private void ReadNetwork(Sample sample, double now)
        {
            var current = new Dictionary<string, Tuple<long, long>>();
            double down = 0, up = 0;
            int matched = 0;
            try
            {
                foreach (var nic in NetworkInterface.GetAllNetworkInterfaces())
                {
                    if (nic.OperationalStatus != OperationalStatus.Up ||
                        nic.NetworkInterfaceType == NetworkInterfaceType.Loopback ||
                        nic.NetworkInterfaceType == NetworkInterfaceType.Tunnel) continue;
                    if (nic.NetworkInterfaceType == NetworkInterfaceType.Wireless80211 && nic.Speed > 0)
                        sample.WifiLink = Math.Max(sample.WifiLink ?? 0, nic.Speed / 1000000.0);
                    try
                    {
                        var stats = nic.GetIPStatistics();
                        current[nic.Id] = Tuple.Create(stats.BytesReceived, stats.BytesSent);
                        Tuple<long, long> old;
                        if (!adapters.TryGetValue(nic.Id, out old)) continue;
                        double? receive = Rate(old.Item1, stats.BytesReceived, now - previousTime);
                        double? send = Rate(old.Item2, stats.BytesSent, now - previousTime);
                        if (!receive.HasValue || !send.HasValue) continue;
                        matched++;
                        down += receive.Value;
                        up += send.Value;
                    }
                    catch (NetworkInformationException) { }
                }
            }
            catch (NetworkInformationException) { }
            if (matched > 0) { sample.Down = down; sample.Up = up; }
            adapters = current;
            previousTime = now;
        }

        private void ReadProcesses(double now)
        {
            var current = new Dictionary<string, TimeSpan>();
            var rows = new List<ProcessRow>();
            foreach (var process in Process.GetProcesses())
            {
                using (process)
                {
                    if (rows.Count >= 4096) continue;
                    try
                    {
                        if (process.Id == 0) continue;
                        string identity = process.Id + ":" + process.StartTime.ToUniversalTime().Ticks;
                        TimeSpan cpu = process.TotalProcessorTime, old;
                        bool known = previousProcesses.TryGetValue(identity, out old);
                        double? percent = known && now > processTime && cpu >= old
                            ? (double?)(100 * (cpu - old).TotalSeconds / (now - processTime)) : null;
                        rows.Add(new ProcessRow { Name = process.ProcessName, Cpu = percent, Memory = process.WorkingSet64 });
                        current[identity] = cpu;
                    }
                    catch (InvalidOperationException) { }
                    catch (System.ComponentModel.Win32Exception) { }
                    catch (NotSupportedException) { }
                }
            }
            previousProcesses = current;
            processTime = now;
            lastProcesses = rows.OrderByDescending(row => row.Cpu ?? -1).ThenByDescending(row => row.Memory).Take(20).ToList();
        }

        public void Dispose()
        {
            foreach (var counter in new[] { pagesIn, pagesOut, diskRead, diskWrite })
                if (counter != null) counter.Dispose();
        }
    }
}
