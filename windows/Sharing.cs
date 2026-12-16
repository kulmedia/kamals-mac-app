using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using Microsoft.Win32;
using System.Drawing.Printing;
using System.Linq;
using System.Security.AccessControl;
using System.Security.Principal;
using System.Text;
using System.Web.Script.Serialization;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;

namespace Kulmedia.WindowsMonitor
{
    internal sealed class Sharing : IDisposable
    {
        internal static readonly string[] Categories = { "cpu", "memory", "network", "power", "hardware", "processes" };
        private static readonly SecurityIdentifier User = WindowsIdentity.GetCurrent().User;
        private static readonly string DataDirectory = Path.Combine(
            Environment.GetEnvironmentVariable("KULMEDIA_PC_APP_DATA") ??
                Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
            "KamalsPCApp-Sharing");
        private static readonly string Snapshot = Path.Combine(DataDirectory, "snapshot.json");
        private const int MaxMessage = 65536;
        private readonly HashSet<string> scopes = new HashSet<string>();
        private readonly object stateLock = new object();
        private bool enabled, names;
        private Sample last;
        internal bool Enabled { get { return enabled; } }

        internal void Update(Sample sample)
        {
            lock (stateLock) { last = sample; RefreshSnapshot(); }
        }

        internal static Dictionary<string, object> Project(Sample sample, IEnumerable<string> selected, bool names)
        {
            var data = new Dictionary<string, object>();
            foreach (var key in selected)
            {
                switch (key)
                {
                    case "cpu": data[key] = new { percent = sample.Cpu }; break;
                    case "memory": data[key] = new { total_bytes = sample.Total > 0 ? (ulong?)sample.Total : null,
                        available_bytes = sample.Total > 0 ? (ulong?)sample.Available : null,
                        pages_input_per_second = sample.PagesIn, pages_output_per_second = sample.PagesOut }; break;
                    case "network": data[key] = new { download_bytes_per_second = sample.Down, upload_bytes_per_second = sample.Up }; break;
                    case "power": data[key] = new { percent = sample.Charge, battery = sample.Battery, ac = sample.Power }; break;
                    case "hardware": data[key] = new { disk_read_bytes_per_second = sample.DiskRead,
                        disk_write_bytes_per_second = sample.DiskWrite, gpu_percent = (double?)null,
                        temperature_celsius = (double?)null, fan_rpm = (double?)null }; break;
                    case "processes":
                        data[key] = sample.Processes.Take(20).Select((row, i) =>
                        {
                            var item = new Dictionary<string, object> { { "label", "Process " + (i + 1) },
                                { "cpu_percent_one_core", row.Cpu }, { "working_set_bytes", row.Memory } };
                            if (names && row.Name != null) item["name_untrusted"] = row.Name.Substring(0, Math.Min(128, row.Name.Length));
                            return item;
                        }).ToArray();
                        break;
                }
            }
            return data;
        }

        internal static bool Fresh(long published, long now)
        {
            return published > 0 && now >= published && (now - published) / (double)TimeSpan.TicksPerSecond <= 20;
        }

        private static DirectorySecurity PrivateDirectory()
        {
            var acl = new DirectorySecurity();
            acl.SetOwner(User);
            acl.SetAccessRuleProtection(true, false);
            acl.AddAccessRule(new FileSystemAccessRule(User, FileSystemRights.FullControl,
                InheritanceFlags.ContainerInherit | InheritanceFlags.ObjectInherit, PropagationFlags.None,
                AccessControlType.Allow));
            return acl;
        }

        private static bool Trusted(FileSystemInfo item, FileSystemSecurity acl)
        {
            if ((item.Attributes & FileAttributes.ReparsePoint) != 0 ||
                !User.Equals(acl.GetOwner(typeof(SecurityIdentifier)))) return false;
            var rules = acl.GetAccessRules(true, true, typeof(SecurityIdentifier));
            return rules.Cast<FileSystemAccessRule>().All(rule => rule.AccessControlType == AccessControlType.Deny ||
                User.Equals(rule.IdentityReference));
        }

        private static bool DirectoryIsPrivate()
        {
            var folder = new DirectoryInfo(DataDirectory);
            return folder.Exists && Trusted(folder, folder.GetAccessControl());
        }

        private bool RefreshSnapshot()
        {
            try
            {
                if (!enabled || scopes.Count == 0 || last == null ||
                    (DateTime.Now - last.Time).Duration() > TimeSpan.FromSeconds(15))
                {
                    if (DirectoryIsPrivate() && File.Exists(Snapshot)) File.Delete(Snapshot);
                    return true;
                }
                Directory.CreateDirectory(DataDirectory, PrivateDirectory());
                if (!DirectoryIsPrivate()) return false;
                var payload = Json().Serialize(new { sampled_at = last.Time.ToUniversalTime().ToString("o"),
                    sampled_at_ticks = last.Time.ToUniversalTime().Ticks, simulated = false,
                    granted_categories = scopes.OrderBy(key => key).ToArray(),
                    process_names_shared = names && scopes.Contains("processes"),
                    data = Project(last, scopes, names) });
                var temp = Path.Combine(DataDirectory, Guid.NewGuid().ToString("N") + ".tmp");
                try
                {
                    File.WriteAllText(temp, payload, new UTF8Encoding(false));
                    if (File.Exists(Snapshot)) File.Replace(temp, Snapshot, null);
                    else File.Move(temp, Snapshot);
                }
                finally { if (File.Exists(temp)) File.Delete(temp); }
                return true;
            }
            catch (IOException) { return false; }
            catch (UnauthorizedAccessException) { return false; }
            catch (System.Security.SecurityException) { return false; }
        }

        internal void Build(StackPanel page)
        {
            var explanation = MonitorWindow.Label("Share selected readings with a compatible local stdio MCP client. A cloud-backed client may send the readings to its provider. Information already received by a client cannot be recalled.", 15, Brushes.White);
            explanation.Margin = new Thickness(0, 0, 0, 15);
            page.Children.Add(explanation);
            var allow = Toggle("Allow AI access this session", enabled);
            var feedback = MonitorWindow.Label("", 13, Brushes.LightCyan);
            allow.Checked += delegate
            {
                try
                {
                    Directory.CreateDirectory(DataDirectory, PrivateDirectory());
                    if (!DirectoryIsPrivate()) throw new UnauthorizedAccessException();
                    lock (stateLock)
                    {
                        enabled = true;
                        if (!RefreshSnapshot()) throw new IOException();
                    }
                    feedback.Text = "Sharing permission on. Only fresh selected readings are available.";
                }
                catch (IOException) { allow.IsChecked = false; feedback.Text = "Local snapshot unavailable."; }
                catch (UnauthorizedAccessException) { allow.IsChecked = false; feedback.Text = "Local snapshot access denied."; }
                catch (System.Security.SecurityException) { allow.IsChecked = false; feedback.Text = "Local snapshot access denied."; }
            };
            allow.Unchecked += delegate
            {
                lock (stateLock)
                {
                    enabled = false;
                    feedback.Text = RefreshSnapshot() ? "Sharing off." : "Sharing off. Last snapshot expires within 20 seconds.";
                }
            };
            page.Children.Add(allow);
            var buttons = new WrapPanel { Margin = new Thickness(0, 8, 0, 8) };
            var all = MonitorWindow.ActionButton("Select all");
            var none = MonitorWindow.ActionButton("Deselect all");
            var copy = MonitorWindow.ActionButton("Copy MCP configuration");
            buttons.Children.Add(all); buttons.Children.Add(none); buttons.Children.Add(copy);
            page.Children.Add(buttons);
            var toggles = new List<CheckBox>();
            foreach (var category in Categories)
            {
                string key = category;
                var toggle = Toggle(char.ToUpperInvariant(key[0]) + key.Substring(1), scopes.Contains(key));
                toggle.Checked += delegate { lock (stateLock) { scopes.Add(key); RefreshSnapshot(); } };
                toggle.Unchecked += delegate { lock (stateLock) { scopes.Remove(key); RefreshSnapshot(); } };
                toggles.Add(toggle);
                page.Children.Add(toggle);
            }
            var processNames = Toggle("Also share process names", names);
            processNames.Checked += delegate { lock (stateLock) { names = true; RefreshSnapshot(); } };
            processNames.Unchecked += delegate { lock (stateLock) { names = false; RefreshSnapshot(); } };
            page.Children.Add(processNames);
            all.Click += delegate { lock (stateLock) { processNames.IsChecked = false; foreach (var t in toggles) t.IsChecked = true; } };
            none.Click += delegate { lock (stateLock) { processNames.IsChecked = false; foreach (var t in toggles) t.IsChecked = false; } };
            copy.Click += delegate
            {
                try
                {
                    Clipboard.SetText(Json().Serialize(new { mcpServers = new Dictionary<string, object>
                    {
                        { "kamals-pc-app", new { command = Process.GetCurrentProcess().MainModule.FileName, args = new[] { "--mcp" } } }
                    } }));
                    feedback.Text = "Copied local stdio configuration.";
                }
                catch (System.Runtime.InteropServices.ExternalException) { feedback.Text = "Clipboard busy. Try copying again."; }
            };
            page.Children.Add(feedback);
        }

        private static CheckBox Toggle(string text, bool value)
        {
            return new CheckBox { Content = text, IsChecked = value, Foreground = Brushes.White, Margin = new Thickness(0, 4, 0, 4) };
        }

        private static JavaScriptSerializer Json()
        {
            return new JavaScriptSerializer { MaxJsonLength = MaxMessage, RecursionLimit = 20 };
        }

        private static string ReadLine(Stream input)
        {
            using (var bytes = new MemoryStream())
            {
                int value;
                while ((value = input.ReadByte()) >= 0 && value != '\n')
                {
                    if (bytes.Length >= MaxMessage) throw new InvalidDataException();
                    bytes.WriteByte((byte)value);
                }
                if (value < 0 && bytes.Length == 0) return null;
                return Encoding.UTF8.GetString(bytes.ToArray());
            }
        }

        internal static void RunStdio()
        {
            var json = Json();
            using (var input = new BufferedStream(Console.OpenStandardInput()))
            using (var output = new StreamWriter(Console.OpenStandardOutput(), new UTF8Encoding(false)) { AutoFlush = true, NewLine = "\n" })
            {
                bool firstRecord = true;
                while (true)
                {
                    string line;
                    try { line = ReadLine(input); }
                    catch (InvalidDataException) { return; }
                    catch (IOException) { return; }
                    if (line == null) return;
                    if (firstRecord && line.Length > 0 && line[0] == '\uFEFF') line = line.Substring(1);
                    firstRecord = false;
                    object id = null, result = null;
                    int error = 0;
                    try
                    {
                        var request = json.Deserialize<Dictionary<string, object>>(line);
                        if (request == null || Get(request, "jsonrpc") as string != "2.0") { error = -32600; }
                        else if (!request.TryGetValue("id", out id)) continue;
                        else
                        {
                            var args = Get(request, "params") as Dictionary<string, object>;
                            switch (Get(request, "method") as string)
                            {
                                case "initialize":
                                    var version = Get(args, "protocolVersion") as string;
                                    result = new { protocolVersion = version == "2024-11-05" || version == "2025-03-26" ||
                                        version == "2025-06-18" ? version : "2025-11-25",
                                        capabilities = new { tools = new { listChanged = false } },
                                        serverInfo = new { name = "kamals-pc-app", version = "0.1" } };
                                    break;
                                case "ping": result = new { }; break;
                                case "tools/list":
                                    result = new { tools = new[] { Tool("sharing_status", "Read sharing status"),
                                        Tool("read_snapshot", "Read the current user-approved monitoring snapshot") } };
                                    break;
                                case "tools/call":
                                    var name = Get(args, "name") as string;
                                    var arguments = Get(args, "arguments");
                                    var fields = arguments as Dictionary<string, object>;
                                    if ((name != "sharing_status" && name != "read_snapshot") ||
                                        (arguments != null && (fields == null || fields.Count != 0))) { error = -32602; break; }
                                    string response = ReadSnapshot(name);
                                    result = new { content = new[] { new { type = "text", text = response } } };
                                    break;
                                default: error = -32601; break;
                            }
                        }
                    }
                    catch (ArgumentException) { error = -32700; }
                    catch (InvalidOperationException) { error = -32700; }
                    if (error == 0) output.WriteLine(json.Serialize(new { jsonrpc = "2.0", id = id, result = result }));
                    else output.WriteLine(json.Serialize(new { jsonrpc = "2.0", id = id, error = new { code = error, message = "Invalid or unsupported request" } }));
                }
            }
        }

        private static object Get(Dictionary<string, object> fields, string key)
        {
            object value;
            return fields != null && fields.TryGetValue(key, out value) ? value : null;
        }

        private static object Tool(string name, string description)
        {
            return new { name = name, description = description, inputSchema = new
                { type = "object", properties = new { }, additionalProperties = false },
                annotations = new { readOnlyHint = true, destructiveHint = false, openWorldHint = false } };
        }

        private static string ReadSnapshot(string name)
        {
            var status = name == "sharing_status";
            try
            {
                if (DirectoryIsPrivate())
                {
                    var file = new FileInfo(Snapshot);
                    if (file.Exists && Trusted(file, file.GetAccessControl()))
                    {
                        using (var input = file.Open(FileMode.Open, FileAccess.Read, FileShare.Read | FileShare.Delete))
                        {
                            if (input.Length <= MaxMessage)
                            {
                                var json = Json();
                                var payload = json.Deserialize<Dictionary<string, object>>(ReadLine(input));
                                long now = DateTime.UtcNow.Ticks;
                                long sampled = Convert.ToInt64(Get(payload, "sampled_at_ticks"));
                                if (Fresh(sampled, now))
                                {
                                    return status ? json.Serialize(new { sharing_enabled = true, snapshot_available = true,
                                        granted_categories = payload["granted_categories"],
                                        process_names_shared = payload["process_names_shared"] })
                                        : json.Serialize(payload);
                                }
                            }
                        }
                    }
                }
            }
            catch (IOException) { }
            catch (UnauthorizedAccessException) { }
            catch (System.Security.SecurityException) { }
            catch (ArgumentException) { }
            catch (InvalidOperationException) { }
            catch (FormatException) { }
            catch (OverflowException) { }
            return status ? "{\"sharing_enabled\":false,\"snapshot_available\":false}" : "{\"snapshot_available\":false}";
        }

        public void Dispose()
        {
            lock (stateLock) { enabled = false; last = null; RefreshSnapshot(); }
        }
    }

    internal static class Inventory
    {
        private static string Limit(string value)
        {
            return value.Replace('\r', ' ').Replace('\n', ' ').Substring(0, Math.Min(180, value.Length));
        }

        internal static string Read(string section = null)
        {
            var output = new StringBuilder();
            if (section == null || section == "volumes") ReadVolumes(output);
            if (section == null || section == "programs") ReadPrograms(output);
            if (section == null || section == "printers") ReadPrinters(output);
            return output.ToString();
        }

        private static void ReadVolumes(StringBuilder output)
        {
            output.AppendLine("Local fixed and removable volumes");
            foreach (var drive in System.IO.DriveInfo.GetDrives())
            {
                try
                {
                    if (drive.DriveType != System.IO.DriveType.Fixed && drive.DriveType != System.IO.DriveType.Removable) continue;
                    if (drive.IsReady)
                        output.AppendLine(drive.Name + "   " + MonitorWindow.Bytes((ulong)drive.AvailableFreeSpace) +
                            " available / " + MonitorWindow.Bytes((ulong)drive.TotalSize));
                }
                catch (System.IO.IOException) { }
                catch (UnauthorizedAccessException) { }
            }
        }

        private static void ReadPrograms(StringBuilder output)
        {
            output.AppendLine("\nInstalled programs · top 20 reported estimates");
            var programs = new Dictionary<string, long>(StringComparer.CurrentCultureIgnoreCase);
            int scanned = 0, withoutEstimate = 0, unreadable = 0;
            bool capped = false;
            foreach (var hive in new[] { RegistryHive.LocalMachine, RegistryHive.CurrentUser })
            foreach (var view in new[] { RegistryView.Registry64, RegistryView.Registry32 })
            {
                try
                {
                    using (var root = RegistryKey.OpenBaseKey(hive, view))
                    using (var uninstall = root.OpenSubKey(@"SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall"))
                    {
                        if (uninstall == null) continue;
                        foreach (var key in uninstall.GetSubKeyNames())
                        {
                            if (scanned >= 4000) { capped = true; break; }
                            scanned++;
                            using (var app = uninstall.OpenSubKey(key))
                            {
                                if (app == null || object.Equals(app.GetValue("SystemComponent"), 1)) continue;
                                var name = app.GetValue("DisplayName") as string;
                                if (string.IsNullOrWhiteSpace(name)) continue;
                                long kib;
                                if (!long.TryParse(Convert.ToString(app.GetValue("EstimatedSize")), out kib) ||
                                    kib <= 0 || kib > long.MaxValue / 1024) { withoutEstimate++; continue; }
                                name = name.Trim();
                                long previous;
                                programs.TryGetValue(name, out previous);
                                programs[name] = Math.Max(previous, kib);
                            }
                        }
                    }
                }
                catch (System.Security.SecurityException) { unreadable++; }
                catch (UnauthorizedAccessException) { unreadable++; }
                catch (IOException) { unreadable++; }
            }
            foreach (var app in programs.OrderByDescending(p => p.Value).Take(20))
                output.AppendLine(Limit(app.Key) + "   " + MonitorWindow.Bytes((ulong)app.Value * 1024));
            output.AppendLine(programs.Count + " distinct names with estimates. " + withoutEstimate + " visible registry entries lacked an estimate.");
            if (unreadable > 0 || capped) output.AppendLine("Partial registry coverage.");
            output.AppendLine("Windows uninstall metadata, 32-bit and 64-bit, machine and current user. Same display names are grouped using the largest estimate. Store apps, portable apps and related files may be omitted. Estimates are not measured disk usage.");
        }

        private static void ReadPrinters(StringBuilder output)
        {
            output.AppendLine("\nConfigured printer queues");
            try
            {
                var queues = PrinterSettings.InstalledPrinters.Cast<string>().Take(51).ToList();
                foreach (var name in queues.Take(50)) output.AppendLine(Limit(name));
                if (queues.Count == 0) output.AppendLine("No visible queues.");
                if (queues.Count > 50) output.AppendLine("Limited to 50 queues.");
            }
            catch (System.ComponentModel.Win32Exception) { output.AppendLine("Unavailable."); }
            catch (InvalidPrinterException) { output.AppendLine("Unavailable."); }
            catch (System.Security.SecurityException) { output.AppendLine("Unavailable."); }
        }
    }
}
