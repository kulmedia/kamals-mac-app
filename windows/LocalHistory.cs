using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;

namespace Kulmedia.WindowsMonitor
{
    internal sealed class LocalHistory
    {
        internal const int MaximumRows = 43200;
        private const int MaximumBytes = 6 * 1024 * 1024;
        private readonly string path;
        private readonly object gate = new object();
        private DateTime compactedDay = DateTime.MinValue;

        internal LocalHistory(string file) { path = file; }
        internal static string DefaultFile()
        {
            return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                "Code by Kulmedia", "Kamals PC App", "history-v1.csv");
        }

        internal List<Sample> Read(DateTime now)
        {
            lock (gate) return ReadCore(now.ToUniversalTime());
        }

        internal void Append(Sample sample)
        {
            lock (gate)
            {
                var utc = sample.Time.ToUniversalTime();
                Directory.CreateDirectory(Path.GetDirectoryName(path));
                if (compactedDay != utc.Date)
                {
                    var records = ReadCore(utc);
                    records = Merge(records, new[] { sample }, utc);
                    var temporary = path + "." + Guid.NewGuid().ToString("N") + ".tmp";
                    try
                    {
                        File.WriteAllLines(temporary, records.Select(Encode), new UTF8Encoding(false));
                        if (File.Exists(path)) File.Replace(temporary, path, null);
                        else File.Move(temporary, path);
                    }
                    finally { if (File.Exists(temporary)) File.Delete(temporary); }
                    compactedDay = utc.Date;
                }
                else File.AppendAllText(path, Encode(sample) + Environment.NewLine, new UTF8Encoding(false));
            }
        }

        private List<Sample> ReadCore(DateTime utc)
        {
            var info = new FileInfo(path);
            if (!info.Exists) return new List<Sample>();
            if (info.Length > MaximumBytes) throw new IOException("Local history file exceeds its supported size.");
            return Merge(File.ReadLines(path).Select(Decode).Where(sample => sample != null),
                Enumerable.Empty<Sample>(), utc);
        }

        internal static List<Sample> Merge(IEnumerable<Sample> saved, IEnumerable<Sample> session, DateTime now)
        {
            var utc = now.ToUniversalTime();
            return saved.Concat(session)
                .Where(sample => sample.Time.ToUniversalTime() >= utc.AddDays(-30) &&
                                 sample.Time.ToUniversalTime() <= utc.AddMinutes(1))
                .GroupBy(sample => sample.Time.ToUniversalTime().Ticks / TimeSpan.TicksPerMinute)
                .Select(group => group.Last()).OrderBy(sample => sample.Time.ToUniversalTime())
                .Reverse().Take(MaximumRows).Reverse().ToList();
        }

        internal static IEnumerable<Sample> Buckets(IEnumerable<Sample> rows, DateTime utc, TimeSpan period)
        {
            var start = utc.ToUniversalTime().Subtract(period);
            long width = Math.Max(TimeSpan.TicksPerMinute, (period.Ticks + 719) / 720);
            return rows.Where(row => row.Time.ToUniversalTime() >= start && row.Time.ToUniversalTime() <= utc.ToUniversalTime())
                .GroupBy(row => Math.Min(719, (row.Time.ToUniversalTime().Ticks - start.Ticks) / width))
                .OrderBy(group => group.Key).Select(group => new Sample
                {
                    Time = start.AddTicks(group.Key * width),
                    Cpu = group.Average(row => row.Cpu), Ram = group.Average(row => row.Ram),
                    Charge = group.Average(row => row.Charge)
                });
        }

        internal static string Encode(Sample row)
        {
            return string.Join(",", new[] { row.Time.ToUniversalTime().ToString("o", CultureInfo.InvariantCulture),
                Numeric(row.Cpu), Numeric(row.Ram), Numeric(row.Charge), Numeric(row.DiskRead), Numeric(row.DiskWrite) });
        }

        internal static Sample Decode(string line)
        {
            if (line.Length > 256) return null;
            var fields = line.Split(',');
            DateTime time;
            if (fields.Length != 6 || !DateTime.TryParseExact(fields[0], "o", CultureInfo.InvariantCulture,
                DateTimeStyles.RoundtripKind, out time) || time.Kind != DateTimeKind.Utc) return null;
            return new Sample { Time = time, Cpu = Parse(fields[1], 100), Ram = Parse(fields[2], 100),
                Charge = Parse(fields[3], 100), DiskRead = Parse(fields[4], double.MaxValue), DiskWrite = Parse(fields[5], double.MaxValue) };
        }

        private static double? Parse(string text, double maximum)
        {
            double value;
            return double.TryParse(text, NumberStyles.Float, CultureInfo.InvariantCulture, out value) &&
                value >= 0 && value <= maximum ? (double?)value : null;
        }

        private static string Numeric(double? number)
        {
            return number.HasValue ? number.Value.ToString("R", CultureInfo.InvariantCulture) : "";
        }
    }
}
