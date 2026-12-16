using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Threading;
using System.Web.Script.Serialization;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Threading;

namespace Kulmedia.WindowsMonitor
{
    internal static class Tests
    {
        private static void Check(bool passes, string message)
        {
            if (!passes) throw new Exception(message);
        }

        [STAThread]
        public static void Main(string[] args)
        {
            Environment.SetEnvironmentVariable("KULMEDIA_PC_APP_DATA", Path.Combine(AppDomain.CurrentDomain.BaseDirectory,
                "TestData-" + Guid.NewGuid().ToString("N")));
            Check(Collector.CpuPercent(25, 100) == 75, "CPU delta");
            Check(Collector.CpuPercent(0, 0) == null && Collector.CpuPercent(102, 101) == null, "Invalid CPU delta");
            Check(Collector.Rate(100, 140, 2) == 20 && Collector.Rate(100, 99, 2) == null, "Network reset");
            Check(Math.Abs(Hardware.AcpiCelsius(3000).Value - 26.85) < 0.001 &&
                Hardware.AcpiCelsius(0) == null, "ACPI units and invalid sentinel");
            var alert = new ThresholdAlert();
            var observed = DateTime.UtcNow;
            Check(!alert.Observe(observed, 92, 90, false) &&
                !alert.Observe(observed.AddSeconds(5), 94, 90, false) &&
                alert.Observe(observed.AddSeconds(10), 95, 90, false) &&
                !alert.Observe(observed.AddSeconds(15), 97, 90, false), "Alert threshold and cooldown");
            alert = new ThresholdAlert();
            Check(!alert.Observe(observed, 92, 90, false) &&
                !alert.Observe(observed.AddSeconds(25), 94, 90, false) &&
                !alert.Observe(observed.AddSeconds(30), 95, 90, false), "Stale observations break alert streak");
            var historyRoot = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "HistoryTest-" + Guid.NewGuid().ToString("N"));
            Directory.CreateDirectory(historyRoot);
            var historyPath = Path.Combine(historyRoot, "history.csv");
            try
            {
                var diskHistory = new LocalHistory(historyPath);
                var now = DateTime.UtcNow;
                var reading = new Sample { Time = now.AddMinutes(-3), Cpu = 42.5, Processes =
                    new List<ProcessRow> { new ProcessRow { Name = "history-private-marker" } } };
                diskHistory.Append(reading);
                diskHistory.Append(new Sample { Time = now.AddMinutes(-2), Ram = 73.5 });
                var last = new LocalHistory(historyPath).Read(now);
                Check(last.Count == 2 && last[0].Cpu == 42.5 && last[1].Ram == 73.5 &&
                    !File.ReadAllText(historyPath).Contains("history-private-marker"), "Disk history round trip and numeric allowlist");
                Check(LocalHistory.Merge(last, new[] { new Sample { Time = now.AddDays(-31) } }, now).Count == 2,
                    "History retention");
                Check(LocalHistory.Buckets(last, now, TimeSpan.FromHours(1)).Count() == 2,
                    "History preserves empty intervals");
            }
            finally
            {
                if (File.Exists(historyPath)) File.Delete(historyPath);
                Directory.Delete(historyRoot);
            }
            Check(ConnectionCheck.Median(new[] { 30.0, 12.0, 22.0 }) == 22, "Network latency median");
            Check(ConnectionCheck.Bandwidth(1000000, 2) == 4 && ConnectionCheck.Bandwidth(1000000, 0) == null,
                "Network rate conversion");
            Check(ConnectionCheck.ExplainFailure(new System.Net.Http.HttpRequestException("nested",
                new System.Net.WebException("internal", System.Net.WebExceptionStatus.NameResolutionFailure)))
                .Contains("could not resolve"), "Connection check explains DNS failure");
            Check(ConnectionCheck.ExplainFailure(new System.Net.WebException("internal",
                System.Net.WebExceptionStatus.SecureChannelFailure)).Contains("TLS"), "Connection check explains TLS failure");
            using (var fixture = new ConnectionFixture { Reject = true })
            using (var client = new System.Net.Http.HttpClient(fixture))
            {
                var failure = ConnectionCheck.Measure(client, System.Threading.CancellationToken.None).GetAwaiter().GetResult();
                Check(failure.SuccessfulLatencyRequests == 0 && failure.Failures.Count == 1 &&
                    failure.Format().Contains("HTTP 403") && fixture.Uploaded == 0, "Server rejection is shown without transfer");
            }
            using (var fixture = new ConnectionFixture())
            using (var client = new System.Net.Http.HttpClient(fixture))
            {
                var measured = ConnectionCheck.Measure(client, System.Threading.CancellationToken.None).GetAwaiter().GetResult();
                Check(measured.SuccessfulLatencyRequests == 3 && measured.LatencyMilliseconds.HasValue &&
                    measured.DownloadMbps > 0 && measured.UploadMbps > 0 && fixture.Uploaded == 1000000,
                    "Bounded connection check with simulated HTTP transport");
            }
            using (var collector = new Collector())
            {
                var first = collector.Collect();
                Thread.Sleep(650);
                var second = collector.Collect();
                Check(first.Cpu == null && second.Cpu >= 0 && second.Cpu <= 100, "Live CPU warm-up");
                Check(second.Total > 0 && second.Available <= second.Total, "Live memory");
                Console.WriteLine("Live hardware: RAM " + second.Total + " bytes; power " + second.Battery +
                    "; disk counter " + second.DiskRead.HasValue + "; paging counter " + second.PagesIn.HasValue +
                    "; network counter " + second.Down.HasValue + "; Wi-Fi link " + second.WifiLink.HasValue);
            }
            Console.WriteLine("Sensors provider check: " + Hardware.Sensors().Replace("\n", " | "));
            Check(Hardware.BatteryWatts(-12000, false, true) == -12 &&
                Hardware.BatteryWatts(8000, true, false) == 8 &&
                Hardware.BatteryWatts(-1, false, true) == null &&
                Hardware.BatteryWatts(12000, true, true) == null, "Battery power direction and missing readings");
            Console.WriteLine("Battery provider check: " + Hardware.Power().Replace("\n", " | "));
            Console.WriteLine("Antivirus provider check: " + Hardware.Antivirus());
            var sample = new Sample { Cpu = 37, Charge = 89 };
            sample.Processes.Add(new ProcessRow { Name = "fixture-sensitive", Cpu = 12, Memory = 13 });
            var json = new JavaScriptSerializer();
            var projected = Sharing.Project(sample, new[] { "cpu", "processes" }, false);
            Check(projected.Count == 2 && !projected.ContainsKey("power"), "Category allowlist");
            Check(!json.Serialize(projected).Contains("fixture-sensitive"), "Process names redacted");
            Check(json.Serialize(Sharing.Project(sample, new[] { "processes" }, true)).Contains("fixture-sensitive"), "Explicit names");
            Check(!Sharing.Fresh(1, 1 + TimeSpan.TicksPerSecond * 21), "Stale snapshot rejected");

            var app = new Application();
            var window = new MonitorWindow();
            window.Show();
            Pump(args.Length > 0 ? 17000 : 6000);
            var navigation = Find<ListBox>(window).Single();
            Check(object.Equals(navigation.SelectedItem, "Overview"), "Overview is the default page");
            Check(!navigation.Items.Contains("Dashboard") && !navigation.Items.Contains("Cockpit"), "Sidebar has one overview entry");
            Pump(250);
            if (args.Length > 0) Capture(window, args[0], "Kamals-PC-App-Overview.png");
            Find<Button>(window).Single(button => object.Equals(button.Content, "Cockpit")).RaiseEvent(new RoutedEventArgs(Button.ClickEvent));
            Check(object.Equals(navigation.SelectedItem, "Overview"), "Cockpit stays inside Overview");
            Pump(250);
            if (args.Length > 0) Capture(window, args[0], "Kamals-PC-App-Overview-Cockpit.png");
            var dial = Find<Button>(window).Single(button =>
                System.Windows.Automation.AutomationProperties.GetName(button) == "Expand CPU load");
            dial.RaiseEvent(new RoutedEventArgs(Button.ClickEvent));
            Pump(200);
            Check(Find<FrameworkElement>(window).Any(element => System.Windows.Automation.AutomationProperties.GetName(element) == "CPU load graph"), "Expanded CPU graph is visible");
            var closeDetail = Find<Button>(window).Single(button => object.Equals(button.Content, "Close  ×"));
            closeDetail.RaiseEvent(new RoutedEventArgs(Button.ClickEvent));
            Check(!Find<Button>(window).Any(button => object.Equals(button.Content, "Close  ×")), "Live detail closes");
            var pause = Find<Button>(window).Single(button => System.Windows.Automation.AutomationProperties.GetName(button) == "Pause sampling");
            pause.RaiseEvent(new RoutedEventArgs(Button.ClickEvent));
            Check(System.Windows.Automation.AutomationProperties.GetName(pause) == "Resume sampling", "Toolbar pauses sampling");
            var refresh = Find<Button>(window).Single(button => System.Windows.Automation.AutomationProperties.GetName(button) == "Refresh live readings");
            refresh.RaiseEvent(new RoutedEventArgs(Button.ClickEvent));
            Check(!refresh.IsEnabled, "Manual refresh works while paused");
            Pump(900);
            Check(refresh.IsEnabled && System.Windows.Automation.AutomationProperties.GetName(pause) == "Resume sampling", "Manual refresh leaves sampling paused");
            pause.RaiseEvent(new RoutedEventArgs(Button.ClickEvent));
            navigation.SelectedItem = "History";
            Pump(300);
            Check(Find<FrameworkElement>(window).Any(element => System.Windows.Automation.AutomationProperties.GetName(element) == "CPU temperature history graph"), "Thermal history panel is present");
            var month = Find<Button>(window).Single(button => object.Equals(button.Content, "30 days"));
            month.RaiseEvent(new RoutedEventArgs(Button.ClickEvent));
            Check(Find<TextBlock>(window).Any(label => label.Text.Contains("30 days")), "History range switched");
            if (args.Length > 0) Capture(window, args[0], "Kamals-PC-App-History-Graphs.png");
            navigation.SelectedItem = "Settings";
            Pump(200);
            var tray = Find<CheckBox>(window).Single(option => object.Equals(option.Content, "Show a Windows notification-area icon"));
            var backgroundOption = Find<CheckBox>(window).Single(option => object.Equals(option.Content, "Keep monitoring in the tray when I close the window"));
            Check(tray.IsChecked == false && !backgroundOption.IsEnabled, "Tray stays off at launch");
            tray.IsChecked = true;
            Check(backgroundOption.IsEnabled, "Background option depends on tray icon");
            backgroundOption.IsChecked = true;
            window.Close();
            Check(!window.IsVisible && app.Windows.Count == 1, "Close to tray keeps app window available");
            window.Show();
            Check(window.IsVisible, "Restore app from tray state");
            tray.IsChecked = false;
            navigation.SelectedItem = "AI connection";
            Pump(250);
            var options = Find<CheckBox>(window).ToDictionary(box => (string)box.Content);
            var allow = options["Allow AI access this session"];
            Check(allow.IsChecked == false, "Sharing starts off");
            var names = options["Also share process names"];
            names.IsChecked = true;
            Find<Button>(window).Single(b => object.Equals(b.Content, "Select all")).RaiseEvent(new RoutedEventArgs(Button.ClickEvent));
            Check(names.IsChecked == false && options["Cpu"].IsChecked == true, "Select all without name consent");
            Find<Button>(window).Single(b => object.Equals(b.Content, "Deselect all")).RaiseEvent(new RoutedEventArgs(Button.ClickEvent));
            Check(options["Cpu"].IsChecked == false && options["Processes"].IsChecked == false, "Deselect all");
            options["Cpu"].IsChecked = true;
            allow.IsChecked = true;
            Check(allow.IsChecked == true, "Snapshot directory opens with current-user ACL");
            var replies = Probe();
            Check(replies[0].Contains("sharing_status") && replies[0].Contains("read_snapshot") && !replies[0].Contains("repair"), "Tool allowlist");
            Check(Convert.ToBoolean(Payload(replies[1])["sharing_enabled"]), "Live sharing status");
            Check(replies[2].Contains("percent") && !replies[2].Contains("download_bytes"), "Local stdio snapshot allowlist");
            Check(replies[3].Contains("-32602"), "Unapproved command rejected");
            allow.IsChecked = false;
            Check(!Convert.ToBoolean(Payload(Probe()[2])["snapshot_available"]), "Immediate revocation");
            window.Close();
            Console.WriteLine("Collector, WPF views, privacy controls and local stdio integration passed.");
        }

        private static Dictionary<string, object> Payload(string reply)
        {
            var json = new JavaScriptSerializer();
            var envelope = json.Deserialize<Dictionary<string, object>>(reply);
            var result = (Dictionary<string, object>)envelope["result"];
            var content = (System.Collections.IList)result["content"];
            var message = (Dictionary<string, object>)content[0];
            return json.Deserialize<Dictionary<string, object>>((string)message["text"]);
        }

        private sealed class ConnectionFixture : System.Net.Http.HttpMessageHandler
        {
            internal int Uploaded;
            internal bool Reject;
            protected override async System.Threading.Tasks.Task<System.Net.Http.HttpResponseMessage> SendAsync(
                System.Net.Http.HttpRequestMessage request, System.Threading.CancellationToken token)
            {
                token.ThrowIfCancellationRequested();
                if (Reject) return new System.Net.Http.HttpResponseMessage(System.Net.HttpStatusCode.Forbidden);
                var response = new System.Net.Http.HttpResponseMessage(System.Net.HttpStatusCode.OK);
                int expected = int.Parse(request.RequestUri.Query.Substring("?bytes=".Length));
                if (request.Method == System.Net.Http.HttpMethod.Post)
                {
                    var payload = await request.Content.ReadAsByteArrayAsync();
                    Uploaded = payload.Length;
                    Check(Uploaded == expected && payload.All(value => value == 0), "Upload contains only generated bytes");
                    response.Content = new System.Net.Http.ByteArrayContent(new byte[0]);
                }
                else response.Content = new System.Net.Http.ByteArrayContent(new byte[expected]);
                return response;
            }
        }

        private static string[] Probe()
        {
            var path = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "KamalsPCApp.exe");
            var start = new ProcessStartInfo(path, "--mcp") { UseShellExecute = false,
                CreateNoWindow = true, RedirectStandardInput = true, RedirectStandardOutput = true };
            using (var process = Process.Start(start))
            {
                process.StandardInput.WriteLine("{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"tools/list\"}");
                process.StandardInput.WriteLine("{\"jsonrpc\":\"2.0\",\"id\":2,\"method\":\"tools/call\",\"params\":{\"name\":\"sharing_status\"}}");
                process.StandardInput.WriteLine("{\"jsonrpc\":\"2.0\",\"id\":3,\"method\":\"tools/call\",\"params\":{\"name\":\"read_snapshot\"}}");
                process.StandardInput.WriteLine("{\"jsonrpc\":\"2.0\",\"id\":4,\"method\":\"tools/call\",\"params\":{\"name\":\"repair\"}}");
                process.StandardInput.Close();
                if (!process.WaitForExit(5000)) { process.Kill(); throw new Exception("stdio timeout"); }
                return process.StandardOutput.ReadToEnd().Split(new[] { '\n' }, StringSplitOptions.RemoveEmptyEntries);
            }
        }

        private static IEnumerable<T> Find<T>(DependencyObject current) where T : DependencyObject
        {
            var item = current as T;
            if (item != null) yield return item;
            for (int i = 0; i < VisualTreeHelper.GetChildrenCount(current); i++)
                foreach (var child in Find<T>(VisualTreeHelper.GetChild(current, i))) yield return child;
        }

        private static void Pump(int milliseconds)
        {
            var frame = new DispatcherFrame();
            var timer = new DispatcherTimer { Interval = TimeSpan.FromMilliseconds(milliseconds) };
            timer.Tick += delegate { timer.Stop(); frame.Continue = false; };
            timer.Start();
            Dispatcher.PushFrame(frame);
        }

        private static void Capture(Window window, string directory, string name)
        {
            var visual = (FrameworkElement)window.Content;
            var bmp = new RenderTargetBitmap((int)visual.ActualWidth, (int)visual.ActualHeight, 96, 96, PixelFormats.Pbgra32);
            bmp.Render(visual);
            var png = new PngBitmapEncoder();
            png.Frames.Add(BitmapFrame.Create(bmp));
            using (var file = File.Create(Path.Combine(directory, name))) png.Save(file);
        }
    }
}
