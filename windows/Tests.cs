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
            navigation.SelectedItem = "Dashboard";
            Pump(250);
            if (args.Length > 0) Capture(window, args[0], "Kamals-PC-App-Dashboard.png");
            navigation.SelectedItem = "Cockpit";
            Pump(250);
            if (args.Length > 0) Capture(window, args[0], "Kamals-PC-App-Cockpit.png");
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
