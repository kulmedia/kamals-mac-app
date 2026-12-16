using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using System.Web.Script.Serialization;
using Microsoft.Win32;

namespace Kulmedia.WindowsMonitor
{
    internal sealed partial class MonitorWindow
    {
        private bool paused, backgroundSampling;
        private bool alertsEnabled;
        private double cpuThreshold = 85, ramThreshold = 90, batteryThreshold = 20;
        private readonly Queue<string> alerts = new Queue<string>();
        private readonly ThresholdAlert cpuAlert = new ThresholdAlert(), ramAlert = new ThresholdAlert(),
            batteryAlert = new ThresholdAlert();
        private TextBlock pageReading, alertLog;
        private Chart historyReadings, memoryHistoryGraph, thermalHistoryGraph, batteryHistoryGraph;
        private TextBlock historyStatus;
        private bool keepHistory, historyLoaded, loadingHistory, savingHistory;
        private string historyError;
        private TimeSpan historyPeriod = TimeSpan.FromHours(1);
        private List<Sample> storedHistory = new List<Sample>();
        private readonly LocalHistory historyFile = new LocalHistory(LocalHistory.DefaultFile());
        private StackPanel overviewActions;
        private readonly List<Sample> minuteHistory = new List<Sample>();
        private long previousMinute = -1;

        private static string[] NavigationRows()
        {
            return new[] { "MONITOR", "Overview", "Activity", "Memory", "History", "Alerts",
                "PC CARE", "Sensors", "Storage", "Network", "Devices", "Programs", "Printers", "Antivirus", "Health", "Maintenance",
                "PROJECT", "AI connection", "Diagnostics", "Settings", "Updates", "About" };
        }

        private static void StyleNavigationRow(object sender, RoutedEventArgs args)
        {
            var item = (ListBoxItem)sender;
            var text = item.Content as string;
            if (text != "MONITOR" && text != "PC CARE" && text != "PROJECT") return;
            item.IsEnabled = false;
            item.Focusable = false;
            item.FontSize = 11;
            item.FontWeight = FontWeights.Bold;
            item.Padding = new Thickness(10, 13, 8, 2);
        }

        private void BuildFeaturePage()
        {
            switch (view)
            {
                case "Memory":
                case "Activity":
                    AddLiveReading();
                    break;
                case "Network":
                    AddLiveReading();
                    AddConnectionCheck();
                    break;
                case "Storage":
                    AddLiveReading();
                    AddRefresh("Refresh volumes", () => Inventory.Read("volumes"));
                    AddFolderReview();
                    break;
                case "Sensors":
                    page.Children.Add(Label("Hardware readings depend on the driver and firmware. Windows may expose thermal zones with no component label.", 14, Muted));
                    AddRefresh("Read available sensors", Hardware.Sensors);
                    break;
                case "Devices": AddRefresh("Refresh connected devices", Hardware.Devices); break;
                case "Programs": AddRefresh("Refresh installed programs", () => Inventory.Read("programs")); break;
                case "Printers": AddRefresh("Refresh configured printer queues", () => Inventory.Read("printers")); break;
                case "Antivirus":
                    page.Children.Add(Label("Windows Security Center reports aggregate health. Product presence alone does not establish active protection.", 14, Muted));
                    AddRefresh("Check Windows Security Center", Hardware.Antivirus);
                    break;
                case "Health":
                    AddLiveReading();
                    AddRefresh("Read battery power, runtime and cycles", Hardware.Power);
                    break;
                case "Maintenance":
                    page.Children.Add(Label("Review local folders and startup entries. This page makes no system changes.", 14, Muted));
                    AddRefresh("Review startup entries", Hardware.Startup);
                    AddRefresh("Read storage provider health", Hardware.StorageHealth);
                    AddFolderReview();
                    break;
                case "History": BuildHistory(); break;
                case "Alerts": BuildAlerts(); break;
                case "Diagnostics": BuildDiagnostics(); break;
                case "Settings": BuildSettings(); break;
                case "Updates":
                    page.Children.Add(Label("Preview builds are published through the project. The Windows installer and automatic update feed are pending.", 14, Muted));
                    AddLink("Open Windows project", "https://github.com/kulmedia/kamals-mac-app/tree/windows-11/windows");
                    break;
                case "About":
                    page.Children.Add(Label("Kamals PC App · Windows 11 x64\nCode by Kulmedia · MIT licence\nOne shared collector, read-only monitoring and telemetry off.", 17, Ink));
                    AddLink("Kamals PC App website", "https://kulmedia.com/kamals-pc-app/");
                    break;
            }
        }

        private void AddLiveReading()
        {
            pageReading = Label("", 15, Ink);
            page.Children.Add(pageReading);
            Render();
        }

        private void AddRefresh(string label, Func<string> read)
        {
            var results = Label("", 14, Ink);
            var refresh = PageButton(label, async delegate
            {
                results.Text = "Reading Windows…";
                results.Text = await Task.Run(read);
            });
            page.Children.Add(refresh);
            page.Children.Add(results);
        }

        private void AddConnectionCheck()
        {
            page.Children.Add(Label("Check the default route with three lightweight HTTPS requests, a 5 MB download and a 1 MB upload of generated data. Cloudflare receives your IP and request metadata. No test file is saved.", 14, Muted));
            var controls = new WrapPanel();
            var result = Label("", 14, Ink);
            System.Threading.CancellationTokenSource cancellation = null;
            var stop = ActionButton("Stop");
            stop.IsEnabled = false;
            stop.Margin = new Thickness(8, 9, 0, 9);
            stop.Click += delegate { if (cancellation != null) cancellation.Cancel(); };
            var start = PageButton("Run connection check", async delegate
            {
                result.Text = "Checking HTTPS response time, download and upload…";
                using (var source = new System.Threading.CancellationTokenSource(TimeSpan.FromSeconds(30)))
                {
                    cancellation = source;
                    stop.IsEnabled = true;
                    try
                    {
                        var reading = await ConnectionCheck.Measure(source.Token);
                        result.Text = reading.Format();
                    }
                    catch (OperationCanceledException) { result.Text = "Test stopped or timed out."; }
                    catch (System.Net.Http.HttpRequestException) { result.Text = "The connection check could not reach Cloudflare."; }
                    catch (IOException) { result.Text = "The connection check did not complete."; }
                    finally { cancellation = null; stop.IsEnabled = false; }
                }
            });
            controls.Children.Add(start);
            controls.Children.Add(stop);
            page.Children.Add(controls);
            page.Children.Add(result);
        }

        private void AddFolderReview()
        {
            var result = Label("", 14, Ink);
            page.Children.Add(PageButton("Choose a folder to review", async delegate
            {
                using (var picker = new System.Windows.Forms.FolderBrowserDialog { ShowNewFolderButton = false })
                {
                    if (picker.ShowDialog() != System.Windows.Forms.DialogResult.OK) return;
                    result.Text = "Reading file sizes…";
                    result.Text = await Task.Run(() => FolderReview.Read(picker.SelectedPath));
                }
            }));
            page.Children.Add(result);
        }

        private Button PageButton(string caption, Func<Task> operation)
        {
            var button = ActionButton(caption);
            button.HorizontalAlignment = HorizontalAlignment.Left;
            button.Margin = new Thickness(0, 9, 0, 9);
            button.Click += async delegate
            {
                button.IsEnabled = false;
                try { await operation(); }
                catch (IOException) { MessageBox.Show(this, "Windows could not read or write the selected file.", Title); }
                catch (UnauthorizedAccessException) { MessageBox.Show(this, "Windows denied access.", Title); }
                finally { button.IsEnabled = true; }
            };
            return button;
        }

        private void AddLink(string caption, string url)
        {
            page.Children.Add(PageButton(caption, delegate
            {
                try { System.Diagnostics.Process.Start(new System.Diagnostics.ProcessStartInfo(url) { UseShellExecute = true }); }
                catch (System.ComponentModel.Win32Exception) { MessageBox.Show(this, url, caption); }
                return Task.FromResult(0);
            }));
        }

        private void BuildHistory()
        {
            var options = new WrapPanel();
            foreach (var range in new[] { Tuple.Create("1 hour", 1), Tuple.Create("24 hours", 24),
                Tuple.Create("7 days", 168), Tuple.Create("30 days", 720) })
            {
                var button = ActionButton(range.Item1);
                button.Margin = new Thickness(0, 0, 6, 5);
                button.Click += delegate { historyPeriod = TimeSpan.FromHours(range.Item2); RenderHistory(); };
                options.Children.Add(button);
            }
            page.Children.Add(options);
            historyStatus = Label("", 14, Muted);
            page.Children.Add(historyStatus);
            historyReadings = HistoryCard("CPU load", Purple);
            thermalHistoryGraph = HistoryCard("CPU temperature", ColorOf("#FFB45F"), 125, "°C");
            memoryHistoryGraph = HistoryCard("RAM in use", Cyan);
            batteryHistoryGraph = HistoryCard("Battery charge", Purple);
            page.Children.Add(PageButton("Export selected range as CSV", delegate
            {
                var now = DateTime.UtcNow;
                var csv = new StringBuilder("time_utc,cpu_percent,ram_percent,battery_percent,disk_read_bytes_per_second,disk_write_bytes_per_second\r\n");
                foreach (var sample in HistoryRows(now))
                    csv.AppendLine(LocalHistory.Encode(sample));
                SaveText("CSV files|*.csv", "kamals-pc-history.csv", csv.ToString());
                return Task.FromResult(0);
            }));
            RenderHistory();
            if (!historyLoaded && !loadingHistory) LoadHistory();
        }

        private Chart HistoryCard(string title, System.Windows.Media.Brush accent, double maximum = 100, string unit = "%")
        {
            var chart = new Chart(accent, maximum, unit) { ShowAxes = true, Height = 132,
                Margin = new Thickness(0, 8, 0, 0) };
            System.Windows.Automation.AutomationProperties.SetName(chart, title + " history graph");
            var body = new StackPanel();
            body.Children.Add(Label(title, 14, accent, true));
            body.Children.Add(chart);
            page.Children.Add(new Border { Background = Panel, BorderBrush = BorderColor, BorderThickness = new Thickness(1),
                CornerRadius = new CornerRadius(12), Padding = new Thickness(14), Margin = new Thickness(0, 10, 0, 0), Child = body });
            return chart;
        }

        private IEnumerable<Sample> HistoryRows(DateTime now)
        {
            return LocalHistory.Merge(storedHistory, minuteHistory, now)
                .Where(row => row.Time.ToUniversalTime() >= now.Subtract(historyPeriod));
        }

        private void RenderHistory()
        {
            if (historyReadings == null) return;
            var now = DateTime.UtcNow;
            var rows = HistoryRows(now).ToList();
            var buckets = LocalHistory.Buckets(rows, now, historyPeriod);
            var plotted = buckets.ToArray();
            historyReadings.UpdateRange(plotted, row => row.Cpu, now, historyPeriod);
            thermalHistoryGraph.UpdateRange(plotted, row => null, now, historyPeriod);
            memoryHistoryGraph.UpdateRange(plotted, row => row.Ram, now, historyPeriod);
            batteryHistoryGraph.UpdateRange(plotted, row => row.Charge, now, historyPeriod);
            historyStatus.Text = 
                (historyPeriod.TotalHours == 1 ? "1 hour" : historyPeriod.TotalHours == 24 ? "24 hours" : historyPeriod.Days + " days") +
                " · " + rows.Count + " minute samples · " +
                (loadingHistory ? "Loading local history…" : historyError ?? (keepHistory ? "Saving local history" : "Local saving off"));
        }

        private async void LoadHistory()
        {
            loadingHistory = true;
            RenderHistory();
            List<Sample> rows = null;
            string error = null;
            try { rows = await Task.Run(() => historyFile.Read(DateTime.UtcNow)).ConfigureAwait(false); }
            catch (IOException) { error = "Local history unavailable"; }
            catch (UnauthorizedAccessException) { error = "Windows denied access to local history"; }
            await Dispatcher.InvokeAsync(delegate
            {
                loadingHistory = false;
                if (closed) return;
                if (rows != null) { storedHistory = rows; historyLoaded = true; }
                historyError = error;
                RenderHistory();
            });
        }

        private async void PersistSample(Sample row)
        {
            if (savingHistory) return;
            savingHistory = true;
            string error = null;
            try { await Task.Run(() => historyFile.Append(row)).ConfigureAwait(false); }
            catch (IOException) { error = "Could not save local history"; }
            catch (UnauthorizedAccessException) { error = "Windows denied access to local history"; }
            await Dispatcher.InvokeAsync(delegate
            {
                savingHistory = false;
                if (closed) return;
                historyError = error;
                RenderHistory();
            });
        }

        private void BuildAlerts()
        {
            page.Children.Add(Label("Three consecutive readings trigger an alert, with a ten-minute cooldown per metric.", 14, Muted));
            var option = new CheckBox { Content = "Enable session alerts", Foreground = Ink, IsChecked = alertsEnabled, Margin = new Thickness(0, 10, 0, 8) };
            option.Checked += delegate { alertsEnabled = true; };
            option.Unchecked += delegate { alertsEnabled = false; ResetAlertStreaks(); };
            page.Children.Add(option);
            AddThreshold("CPU ≥", cpuThreshold, value => { cpuThreshold = value; cpuAlert.Reset(); });
            AddThreshold("Memory ≥", ramThreshold, value => { ramThreshold = value; ramAlert.Reset(); });
            AddThreshold("Battery ≤", batteryThreshold, value => { batteryThreshold = value; batteryAlert.Reset(); });
            alertLog = Label(FormatAlerts(), 14, Ink);
            page.Children.Add(alertLog);
        }

        private void AddThreshold(string caption, double value, Action<double> change)
        {
            var row = new StackPanel { Orientation = Orientation.Horizontal, Margin = new Thickness(0, 4, 0, 4) };
            row.Children.Add(Label(caption, 14, Ink));
            var slider = new Slider { Minimum = 0, Maximum = 100, Value = value, Width = 180, TickFrequency = 1,
                IsSnapToTickEnabled = true, Margin = new Thickness(12, 0, 12, 0) };
            System.Windows.Automation.AutomationProperties.SetName(slider, caption + " threshold percent");
            var number = Label(Percent(value), 14, Cyan);
            slider.ValueChanged += delegate { number.Text = Percent(slider.Value); change(slider.Value); };
            row.Children.Add(slider);
            row.Children.Add(number);
            page.Children.Add(row);
        }

        private void BuildDiagnostics()
        {
            page.Children.Add(Label("Preview numeric readings before saving. Process names, addresses, identifiers, inventories and paths are omitted.", 14, Muted));
            string preview = new JavaScriptSerializer().Serialize(new
            {
                sampled_at = history.Count > 0 ? latest.Time.ToUniversalTime().ToString("o") : null, cpu_percent = latest.Cpu,
                ram_percent = latest.Ram, available_memory_bytes = latest.Total == 0 ? (ulong?)null : latest.Available,
                battery_percent = latest.Charge, disk_read_bytes_per_second = latest.DiskRead,
                disk_write_bytes_per_second = latest.DiskWrite, pagefile_percent = latest.PagefileUse
            });
            var block = new TextBox { Text = preview, IsReadOnly = true, TextWrapping = TextWrapping.Wrap,
                Background = Panel, Foreground = Ink, Padding = new Thickness(12), Margin = new Thickness(0, 10, 0, 5) };
            page.Children.Add(block);
            page.Children.Add(PageButton("Save reviewed JSON", delegate
            {
                SaveText("JSON files|*.json", "kamals-pc-diagnostics.json", preview);
                return Task.FromResult(0);
            }));
        }

        private void SaveText(string filter, string name, string contents)
        {
            var save = new SaveFileDialog { Filter = filter, FileName = name, OverwritePrompt = true };
            if (save.ShowDialog(this) == true) File.WriteAllText(save.FileName, contents, new UTF8Encoding(false));
        }

        private void BuildSettings()
        {
            pauseOption = Setting("Pause sampling", paused);
            pauseOption.Checked += async delegate { await SetPaused(true); };
            pauseOption.Unchecked += async delegate { await SetPaused(false); };
            var minimized = Setting("Keep sampling while minimised", backgroundSampling);
            minimized.Checked += delegate { backgroundSampling = true; };
            minimized.Unchecked += delegate { backgroundSampling = false; };
            var historySave = Setting("Save numeric history on this PC", keepHistory);
            historySave.Checked += delegate { keepHistory = true; if (!historyLoaded && !loadingHistory) LoadHistory(); };
            historySave.Unchecked += delegate { keepHistory = false; };
            page.Children.Add(Label("Local history keeps up to 30 days. Saving starts off on each launch and leaves existing readings available.", 14, Muted));

            var tray = Setting("Show a Windows notification-area icon", trayIcon != null);
            var background = Setting("Keep monitoring in the tray when I close the window", continueInTray);
            background.IsEnabled = trayIcon != null;
            tray.Checked += delegate { EnableTray(); background.IsEnabled = true; };
            tray.Unchecked += delegate { background.IsChecked = false; background.IsEnabled = false; DisposeTray(); };
            background.Checked += delegate { continueInTray = true; };
            background.Unchecked += delegate { continueInTray = false; };
            page.Children.Add(Label("Use Quit in the tray menu to stop monitoring.", 14, Muted));
        }

        private CheckBox Setting(string label, bool selected)
        {
            var box = new CheckBox { Content = label, Foreground = Ink, IsChecked = selected, Margin = new Thickness(0, 6, 0, 6) };
            page.Children.Add(box);
            return box;
        }

        private void UpdatePages(Sample sample)
        {
            long minute = sample.Time.ToUniversalTime().Ticks / TimeSpan.TicksPerMinute;
            if (minute > previousMinute)
            {
                previousMinute = minute;
                var row = new Sample { Time = sample.Time, Cpu = sample.Cpu, Ram = sample.Ram,
                    Charge = sample.Charge, DiskRead = sample.DiskRead, DiskWrite = sample.DiskWrite };
                minuteHistory.Add(row);
                if (keepHistory) PersistSample(row);
                RenderHistory();
                if (minuteHistory.Count > 1440) minuteHistory.RemoveAt(0);
            }
            if (!alertsEnabled) return;
            if (cpuAlert.Observe(sample.Time, sample.Cpu, cpuThreshold, false)) AddAlert("High CPU", sample.Cpu);
            if (ramAlert.Observe(sample.Time, sample.Ram, ramThreshold, false)) AddAlert("High memory use", sample.Ram);
            if (batteryAlert.Observe(sample.Time, sample.Power == "AC disconnected" ? sample.Charge : null, batteryThreshold, true))
                AddAlert("Low battery", sample.Charge);
            if (alertLog != null) alertLog.Text = FormatAlerts();
        }

        private void ResetAlertStreaks() { cpuAlert.Reset(); ramAlert.Reset(); batteryAlert.Reset(); }
        private string FormatAlerts() { return alerts.Count == 0 ? "No alerts recorded." : string.Join("\n", alerts.Reverse()); }
        private void AddAlert(string name, double? value)
        {
            alerts.Enqueue(latest.Time.ToString("HH:mm:ss") + "   " + name + "   " + Percent(value));
            if (alerts.Count > 100) alerts.Dequeue();
        }
    }

    internal sealed class ConnectionResult
    {
        internal double? LatencyMilliseconds, DownloadMbps, UploadMbps;
        internal int SuccessfulLatencyRequests;
        internal bool Cancelled;
        internal readonly List<string> Failures = new List<string>();

        internal string Format()
        {
            return (Cancelled ? "Stopped or timed out. Completed readings are shown below.\n\n" : "") +
                "Default-route download: " + Unit(DownloadMbps, "Mbit/s") + "\n" +
                "Default-route upload: " + Unit(UploadMbps, "Mbit/s") + "\n" +
                "Median HTTPS response time: " + Unit(LatencyMilliseconds, "ms") +
                " (" + SuccessfulLatencyRequests + "/3 requests)\n\n" +
                (Failures.Count > 0 ? string.Join("\n", Failures) + "\n\n" : "") +
                "These are short end-to-end estimates, including request overhead. The route may use Ethernet, Wi-Fi or a VPN.";
        }

        private static string Unit(double? value, string unit)
        {
            return value.HasValue ? value.Value.ToString("0.0") + " " + unit : "Unavailable";
        }
    }

    internal static class ConnectionCheck
    {
        private const string Endpoint = "https://speed.cloudflare.com";

        private sealed class MeasurementHttpError : IOException
        {
            internal readonly int Status;
            internal MeasurementHttpError(int status) { Status = status; }
        }

        internal static async Task<ConnectionResult> Measure(System.Threading.CancellationToken token)
        {
            // The legacy Framework compiler's HTTPS path rejects SystemDefault on the test PC.
            // Use TLS 1.2 without changing Windows settings or certificate validation.
            System.Net.ServicePointManager.SecurityProtocol = System.Net.SecurityProtocolType.Tls12;
            using (var handler = new System.Net.Http.HttpClientHandler { AllowAutoRedirect = false })
            using (var client = new System.Net.Http.HttpClient(handler))
                return await Measure(client, token).ConfigureAwait(false);
        }

        internal static async Task<ConnectionResult> Measure(System.Net.Http.HttpClient client, System.Threading.CancellationToken token)
        {
            var result = new ConnectionResult();
            try
            {
                var timings = new List<double>();
                for (int i = 0; i < 3; i++)
                {
                    token.ThrowIfCancellationRequested();
                    double? value = await TryStage(() => Download(client, 1, token), token, result, "HTTPS response time").ConfigureAwait(false);
                    if (value.HasValue) timings.Add(value.Value * 1000);
                    result.SuccessfulLatencyRequests = timings.Count;
                    result.LatencyMilliseconds = timings.Count == 0 ? (double?)null : Median(timings);
                }
                token.ThrowIfCancellationRequested();
                if (timings.Count == 0) return result;
                const int downloadBytes = 5000000, uploadBytes = 1000000;
                double? download = await TryStage(() => Download(client, downloadBytes, token), token, result, "Download").ConfigureAwait(false);
                result.DownloadMbps = Bandwidth(downloadBytes, download);
                double? upload = await TryStage(() => Upload(client, uploadBytes, token), token, result, "Upload").ConfigureAwait(false);
                result.UploadMbps = Bandwidth(uploadBytes, upload);
            }
            catch (OperationCanceledException) { result.Cancelled = true; }
            return result;
        }

        private static async Task<double?> TryStage(Func<Task<double>> stage, System.Threading.CancellationToken token,
            ConnectionResult result, string label)
        {
            try { return await stage().ConfigureAwait(false); }
            catch (System.Net.Http.HttpRequestException error)
            {
                token.ThrowIfCancellationRequested();
                AddFailure(result, label, ExplainFailure(error));
                return null;
            }
            catch (IOException error)
            {
                token.ThrowIfCancellationRequested();
                AddFailure(result, label, ExplainFailure(error));
                return null;
            }
            catch (ObjectDisposedException) { token.ThrowIfCancellationRequested(); throw; }
        }

        private static void AddFailure(ConnectionResult result, string stage, string detail)
        {
            var message = stage + ": " + detail;
            if (!result.Failures.Contains(message)) result.Failures.Add(message);
        }

        internal static string ExplainFailure(Exception error)
        {
            for (Exception cause = error; cause != null; cause = cause.InnerException)
            {
                var http = cause as MeasurementHttpError;
                if (http != null)
                    return "Cloudflare returned HTTP " + http.Status.ToString(CultureInfo.InvariantCulture) + ".";
                var transport = cause as System.Net.WebException;
                if (transport != null)
                {
                    switch (transport.Status)
                    {
                        case System.Net.WebExceptionStatus.NameResolutionFailure:
                            return "Windows could not resolve speed.cloudflare.com.";
                        case System.Net.WebExceptionStatus.ProxyNameResolutionFailure:
                            return "Windows could not resolve the configured network proxy.";
                        case System.Net.WebExceptionStatus.TrustFailure:
                            return "Windows could not verify the server certificate.";
                        case System.Net.WebExceptionStatus.SecureChannelFailure:
                            return "Windows could not establish a TLS connection.";
                    }
                }
                var socket = cause as System.Net.Sockets.SocketException;
                if (socket != null && (socket.SocketErrorCode == System.Net.Sockets.SocketError.HostNotFound ||
                    socket.SocketErrorCode == System.Net.Sockets.SocketError.NoData ||
                    socket.SocketErrorCode == System.Net.Sockets.SocketError.TryAgain))
                    return "Windows could not resolve the server or proxy name.";
                if (cause is System.Security.Authentication.AuthenticationException)
                    return "Windows could not establish a TLS connection.";
            }
            return error is IOException ? "The connection ended before the measurement completed." :
                "Windows could not complete the HTTPS request.";
        }

        private static void CheckResponse(System.Net.Http.HttpResponseMessage response)
        {
            if (!response.IsSuccessStatusCode) throw new MeasurementHttpError((int)response.StatusCode);
        }

        private static async Task<double> Download(System.Net.Http.HttpClient client, int bytes, System.Threading.CancellationToken token)
        {
            var time = System.Diagnostics.Stopwatch.StartNew();
            using (var request = new System.Net.Http.HttpRequestMessage(System.Net.Http.HttpMethod.Get,
                Endpoint + "/__down?bytes=" + bytes.ToString(CultureInfo.InvariantCulture)))
            {
                request.Headers.CacheControl = new System.Net.Http.Headers.CacheControlHeaderValue { NoCache = true, NoStore = true };
                using (var response = await client.SendAsync(request, System.Net.Http.HttpCompletionOption.ResponseHeadersRead, token).ConfigureAwait(false))
                {
                    CheckResponse(response);
                    using (var stream = await response.Content.ReadAsStreamAsync().ConfigureAwait(false))
                    using (token.Register(() => stream.Dispose()))
                    {
                        var buffer = new byte[Math.Min(32768, bytes)];
                        int total = 0;
                        while (total < bytes)
                        {
                            int count = await stream.ReadAsync(buffer, 0, Math.Min(buffer.Length, bytes - total), token).ConfigureAwait(false);
                            if (count == 0) throw new IOException("Incomplete measurement response.");
                            total += count;
                        }
                    }
                }
            }
            token.ThrowIfCancellationRequested();
            return time.Elapsed.TotalSeconds;
        }

        private static async Task<double> Upload(System.Net.Http.HttpClient client, int bytes, System.Threading.CancellationToken token)
        {
            using (var request = new System.Net.Http.HttpRequestMessage(System.Net.Http.HttpMethod.Post,
                Endpoint + "/__up?bytes=" + bytes.ToString(CultureInfo.InvariantCulture)))
            {
                request.Content = new System.Net.Http.ByteArrayContent(new byte[bytes]);
                request.Content.Headers.ContentType = new System.Net.Http.Headers.MediaTypeHeaderValue("application/octet-stream");
                var time = System.Diagnostics.Stopwatch.StartNew();
                using (var response = await client.SendAsync(request, System.Net.Http.HttpCompletionOption.ResponseHeadersRead, token).ConfigureAwait(false))
                    CheckResponse(response);
                return time.Elapsed.TotalSeconds;
            }
        }

        internal static double Median(IEnumerable<double> values)
        {
            var sorted = values.OrderBy(value => value).ToArray();
            return (sorted[(sorted.Length - 1) / 2] + sorted[sorted.Length / 2]) / 2;
        }

        internal static double? Bandwidth(int bytes, double? seconds)
        {
            return bytes > 0 && seconds > 0 ? bytes * 8.0 / seconds / 1000000 : null;
        }
    }

    internal sealed class ThresholdAlert
    {
        private int consecutive;
        private DateTime lastSample, lastAlert;

        internal bool Observe(DateTime time, double? value, double limit, bool below)
        {
            if (time <= lastSample || time - lastSample > TimeSpan.FromSeconds(12)) consecutive = 0;
            lastSample = time;
            bool triggers = value.HasValue && (below ? value.Value <= limit : value.Value >= limit);
            consecutive = triggers ? Math.Min(3, consecutive + 1) : 0;
            if (consecutive < 3 || time - lastAlert < TimeSpan.FromMinutes(10)) return false;
            lastAlert = time;
            return true;
        }

        internal void Reset() { consecutive = 0; lastSample = DateTime.MinValue; }
    }

    internal static class FolderReview
    {
        internal static string Read(string root)
        {
            const int maxEntries = 10000;
            int entries = 0, skipped = 0;
            ulong total = 0;
            var largest = new List<Tuple<string, long>>();
            var pending = new Stack<string>();
            var clock = System.Diagnostics.Stopwatch.StartNew();
            var rootInfo = new DirectoryInfo(root);
            if ((rootInfo.Attributes & FileAttributes.ReparsePoint) != 0)
                return "This folder is a link. Choose the intended local folder directly.";
            if (root.StartsWith(@"\\", StringComparison.Ordinal) || new DriveInfo(rootInfo.Root.FullName).DriveType == DriveType.Network)
                return "Choose a folder on a local volume.";
            pending.Push(root);
            while (pending.Count > 0 && entries < maxEntries && clock.Elapsed.TotalSeconds < 3)
            {
                try
                {
                    var directory = new DirectoryInfo(pending.Pop());
                    if ((directory.Attributes & FileAttributes.ReparsePoint) != 0) { skipped++; continue; }
                    foreach (var item in directory.EnumerateFileSystemInfos())
                    {
                        if (entries >= maxEntries || clock.Elapsed.TotalSeconds >= 3) break;
                        entries++;
                        try
                        {
                            if ((item.Attributes & FileAttributes.ReparsePoint) != 0) { skipped++; continue; }
                            var folder = item as DirectoryInfo;
                            if (folder != null) { pending.Push(folder.FullName); continue; }
                            var file = (FileInfo)item;
                            long bytes = file.Length;
                            total += (ulong)bytes;
                            if (largest.Count < 10 || bytes > largest[largest.Count - 1].Item2)
                            {
                                largest.Add(Tuple.Create(file.Name, bytes));
                                largest.Sort((a, b) => b.Item2.CompareTo(a.Item2));
                                if (largest.Count > 10) largest.RemoveAt(10);
                            }
                        }
                        catch (IOException) { skipped++; }
                        catch (UnauthorizedAccessException) { skipped++; }
                    }
                }
                catch (IOException) { skipped++; }
                catch (UnauthorizedAccessException) { skipped++; }
            }
            bool partial = entries >= maxEntries || clock.Elapsed.TotalSeconds >= 3 || skipped > 0;
            return (partial ? "Partial review" : "Review complete") + " · " + entries + " entries · " + skipped +
                " skipped\nLogical file size: " + MonitorWindow.Bytes(total) +
                "\n\nLargest files seen\n" + string.Join("\n", largest.Select(file =>
                    file.Item1 + "   " + MonitorWindow.Bytes((ulong)file.Item2)));
        }
    }
}
