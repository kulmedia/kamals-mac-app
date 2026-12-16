using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using Microsoft.Win32;
using System.Drawing.Printing;
using System.IO.Pipes;
using System.Linq;
using System.Security.AccessControl;
using System.Security.Principal;
using System.Text;
using System.Threading;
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
        private static readonly string PipeName = "Kulmedia.KamalsPCApp." + User.Value;
        private const int MaxMessage = 65536;
        private readonly HashSet<string> scopes = new HashSet<string>();
        private readonly object stateLock = new object();
        private NamedPipeServerStream pipe;
        private Thread worker;
        private bool enabled, names, disposed;
        private Sample last;
        private long lastPublished;
        internal bool Enabled { get { return enabled; } }

        internal void Update(Sample sample)
        {
            lock (stateLock) { last = sample; lastPublished = Stopwatch.GetTimestamp(); }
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
            return published > 0 && now >= published && (now - published) / (double)Stopwatch.Frequency <= 20;
        }

        private string Reply(string request)
        {
            lock (stateLock)
            {
                var active = enabled && scopes.Count > 0 && last != null && Fresh(lastPublished, Stopwatch.GetTimestamp());
                if (request == "sharing_status")
                    return Json().Serialize(new { sharing_enabled = enabled, snapshot_available = active,
                        granted_categories = enabled ? scopes.OrderBy(s => s).ToArray() : new string[0],
                        process_names_shared = active && names && scopes.Contains("processes") });
                if (request == "read_snapshot" && active)
                    return Json().Serialize(new { sampled_at = last.Time.ToUniversalTime().ToString("o"), simulated = false,
                        data = Project(last, scopes, names) });
                return "{\"snapshot_available\":false}";
            }
        }

        private void StartPipe()
        {
            if (worker != null) return;
            var security = new PipeSecurity();
            security.SetAccessRuleProtection(true, false);
            security.AddAccessRule(new PipeAccessRule(User, PipeAccessRights.FullControl, AccessControlType.Allow));
            security.AddAccessRule(new PipeAccessRule(new SecurityIdentifier("S-1-5-2"),
                PipeAccessRights.ReadWrite, AccessControlType.Deny));
            var server = new NamedPipeServerStream(PipeName, PipeDirection.InOut, 1, PipeTransmissionMode.Byte,
                PipeOptions.Asynchronous, 4096, 4096, security);
            pipe = server;
            worker = new Thread(() => Serve(server)) { IsBackground = true };
            worker.Start();
        }

        private void Serve(NamedPipeServerStream server)
        {
            while (true)
            {
                lock (stateLock) { if (disposed) return; }
                try
                {
                    server.WaitForConnection();
                    var request = new byte[1];
                    var read = server.ReadAsync(request, 0, 1);
                    if (!read.Wait(500) || read.Result != 1) continue;
                    string tool = request[0] == 1 ? "sharing_status" : request[0] == 2 ? "read_snapshot" : "";
                    byte[] bytes = Encoding.UTF8.GetBytes(Reply(tool) + "\n");
                    server.Write(bytes, 0, bytes.Length);
                }
                catch (IOException) { }
                catch (AggregateException) { }
                catch (ObjectDisposedException) { return; }
                finally
                {
                    try { if (server.IsConnected) server.Disconnect(); }
                    catch (IOException) { }
                    catch (ObjectDisposedException) { }
                }
            }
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
                    StartPipe();
                    lock (stateLock) enabled = true;
                    feedback.Text = "Sharing permission on. Only freshly sampled, selected categories are available.";
                }
                catch (IOException) { allow.IsChecked = false; feedback.Text = "Local connection unavailable."; }
                catch (UnauthorizedAccessException) { allow.IsChecked = false; feedback.Text = "Local connection access denied."; }
            };
            allow.Unchecked += delegate { lock (stateLock) enabled = false; feedback.Text = "Sharing off."; };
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
                toggle.Checked += delegate { lock (stateLock) scopes.Add(key); };
                toggle.Unchecked += delegate { lock (stateLock) scopes.Remove(key); };
                toggles.Add(toggle);
                page.Children.Add(toggle);
            }
            var processNames = Toggle("Also share process names", names);
            processNames.Checked += delegate { lock (stateLock) names = true; };
            processNames.Unchecked += delegate { lock (stateLock) names = false; };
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
                while (true)
                {
                    string line;
                    try { line = ReadLine(input); }
                    catch (InvalidDataException) { return; }
                    catch (IOException) { return; }
                    if (line == null) return;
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
                                    string response = ReadPipe(name);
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

        private static string ReadPipe(string name)
        {
            try
            {
                using (var client = new NamedPipeClientStream(".", PipeName, PipeDirection.InOut, PipeOptions.Asynchronous,
                    TokenImpersonationLevel.Identification))
                {
                    client.Connect(150);
                    client.WriteByte(name == "sharing_status" ? (byte)1 : (byte)2);
                    var response = TaskRead(client);
                    if (response != null) return response;
                }
            }
            catch (IOException) { }
            catch (TimeoutException) { }
            catch (UnauthorizedAccessException) { }
            return name == "sharing_status" ? "{\"sharing_enabled\":false,\"snapshot_available\":false}" : "{\"snapshot_available\":false}";
        }

        private static string TaskRead(Stream stream)
        {
            var read = System.Threading.Tasks.Task.Run(() => ReadLine(stream));
            try { return read.Wait(600) ? read.Result : null; }
            catch (AggregateException) { return null; }
        }

        public void Dispose()
        {
            lock (stateLock) { enabled = false; disposed = true; last = null; }
            if (pipe != null) pipe.Dispose();
        }
    }

    internal static class Inventory
    {
        private static string Limit(string value)
        {
            return value.Replace('\r', ' ').Replace('\n', ' ').Substring(0, Math.Min(180, value.Length));
        }

        internal static string Read()
        {
            var output = new System.Text.StringBuilder("Local fixed and removable volumes\n");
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
            output.AppendLine("\nConnected devices: unavailable.\nAntivirus protection: unavailable.");
            return output.ToString();
        }
    }
}
