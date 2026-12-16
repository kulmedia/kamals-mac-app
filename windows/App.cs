using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Automation;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Shapes;
using System.Windows.Threading;

namespace Kulmedia.WindowsMonitor
{
    internal sealed partial class MonitorWindow : Window
    {
        private static readonly Brush Canvas = ColorOf("#10111A"), Side = ColorOf("#161824"),
            Panel = ColorOf("#1D2030"), BorderColor = ColorOf("#363950"), Ink = ColorOf("#F0F1FA"),
            Muted = ColorOf("#B8BED5"), Cyan = ColorOf("#61F0ED"), Purple = ColorOf("#BC9BFF");
        private readonly Collector collector = new Collector();
        private readonly DispatcherTimer timer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(5) };
        private readonly List<Sample> history = new List<Sample>();
        private readonly StackPanel page = new StackPanel();
        private readonly TextBlock heading = Label("", 34, Ink, true);
        private readonly TextBlock status = Label("Waiting for first sample", 13, Cyan);
        private readonly Dictionary<string, TextBlock> values = new Dictionary<string, TextBlock>();
        private readonly Dictionary<string, TextBlock> notes = new Dictionary<string, TextBlock>();
        private readonly List<LiveGraph> charts = new List<LiveGraph>();
        private readonly List<LiveGraph> detailCharts = new List<LiveGraph>();
        private Sample latest = new Sample();
        private bool busy, closed;
        private string view = "Overview";
        private bool cockpit;
        private Border layoutSwitch;
        private Button dashboardSegment, cockpitSegment, pauseControl, refreshControl;
        private TextBlock liveDetail;
        private Grid contentRoot, contentLayout, detailOverlay;
        private IInputElement previousFocus;
        private readonly List<CockpitDial> dials = new List<CockpitDial>();
        private string detailName;
        private readonly Sharing sharing = new Sharing();
        private string inventoryText = "";
        private static readonly string[] Metrics =
            { "CPU", "Memory", "Network", "Power", "Storage", "Sensors" };

        [STAThread]
        public static void Main(string[] args)
        {
            if (args.Length == 1 && args[0] == "--mcp") { Sharing.RunStdio(); return; }
            using (var single = new Mutex(false, @"Local\Kulmedia.WindowsMonitor"))
            {
                bool owned;
                try { owned = single.WaitOne(0); }
                catch (AbandonedMutexException) { owned = true; }
                if (!owned) return;
                try { new Application().Run(new MonitorWindow()); }
                finally { single.ReleaseMutex(); }
            }
        }

        internal MonitorWindow()
        {
            Title = "Kamals PC App";
            Width = 1120; Height = 770; MinWidth = 810; MinHeight = 580;
            WindowStartupLocation = WindowStartupLocation.CenterScreen;
            Background = Canvas; Foreground = Ink; FontFamily = new FontFamily("Segoe UI");
            UseLayoutRounding = true;
            var layout = new Grid { Background = Canvas };
            layout.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(218) });
            layout.ColumnDefinitions.Add(new ColumnDefinition());
            contentLayout = layout;
            contentRoot = new Grid { Background = Canvas };
            contentRoot.Children.Add(layout);
            Content = contentRoot;
            PreviewKeyDown += delegate(object sender, KeyEventArgs args)
            {
                if (args.Key == Key.Escape && detailOverlay != null) { CloseDetail(); args.Handled = true; }
            };

            var side = new DockPanel { Background = Side, LastChildFill = true };
            layout.Children.Add(side);
            var credit = Label("Code by Kulmedia\nMIT licence · Preview", 13, Muted);
            credit.Margin = new Thickness(20);
            DockPanel.SetDock(credit, Dock.Bottom);
            side.Children.Add(credit);
            var nav = new StackPanel { Margin = new Thickness(16, 24, 16, 0) };
            side.Children.Add(nav);
            nav.Children.Add(Label("◈", 30, Cyan, true));
            var brand = Label("Kamals PC App", 21, Ink, true);
            brand.Margin = new Thickness(4, 5, 0, 24);
            nav.Children.Add(brand);
            var menu = new ListBox
            {
                Background = Side, Foreground = Ink, BorderThickness = new Thickness(0), FontSize = 15,
                Padding = new Thickness(0), ItemsSource = NavigationRows()
            };
            var itemStyle = new Style(typeof(ListBoxItem));
            itemStyle.Setters.Add(new Setter(Control.PaddingProperty, new Thickness(10, 5, 8, 5)));
            menu.ItemContainerStyle = itemStyle;
            menu.ItemContainerStyle.Setters.Add(new EventSetter(LoadedEvent, new RoutedEventHandler(StyleNavigationRow)));
            menu.SelectionChanged += delegate
            {
                if (menu.SelectedItem == null) return;
                view = (string)menu.SelectedItem;
                BuildPage();
            };
            nav.Children.Add(menu);
            ScrollViewer.SetVerticalScrollBarVisibility(menu, ScrollBarVisibility.Auto);
            ScrollViewer.SetHorizontalScrollBarVisibility(menu, ScrollBarVisibility.Disabled);
            SizeChanged += delegate { menu.MaxHeight = Math.Max(120, ActualHeight - 205); };

            var scroller = new ScrollViewer { VerticalScrollBarVisibility = ScrollBarVisibility.Auto };
            Grid.SetColumn(scroller, 1); layout.Children.Add(scroller);
            var main = new StackPanel { Margin = new Thickness(28, 24, 28, 30) };
            scroller.Content = main;
            main.Children.Add(Label("WINDOWS 11 / SYSTEM MONITOR", 12, Purple, true));
            heading.Margin = new Thickness(0, 4, 0, 3);
            var overviewHeader = new DockPanel { LastChildFill = true };
            overviewActions = new StackPanel { Orientation = Orientation.Horizontal, HorizontalAlignment = HorizontalAlignment.Right };
            CreateToolbar();
            var toolbar = new Border { Child = overviewActions, Padding = new Thickness(4), CornerRadius = new CornerRadius(13),
                BorderThickness = new Thickness(1), BorderBrush = BorderColor, Background = Side,
                VerticalAlignment = VerticalAlignment.Center };
            DockPanel.SetDock(toolbar, Dock.Right);
            overviewHeader.Children.Add(toolbar);
            overviewHeader.Children.Add(heading);
            main.Children.Add(overviewHeader);
            status.Margin = new Thickness(0, 0, 0, 17);
            main.Children.Add(status);
            StateChanged += async delegate { if (WindowState != WindowState.Minimized && !paused) await Refresh(); };
            main.Children.Add(page);
            menu.SelectedItem = "Overview";
            timer.Tick += async delegate { await Refresh(); };
            Loaded += async delegate { timer.Start(); await Refresh(); };
            Closing += delegate(object sender, System.ComponentModel.CancelEventArgs args)
            {
                if (trayIcon != null && continueInTray && !exitRequested)
                {
                    args.Cancel = true;
                    Hide();
                    UpdateTray();
                }
            };
            Closed += delegate { closed = true; timer.Stop(); DisposeTray(); sharing.Dispose(); if (!busy) collector.Dispose(); };
        }

        private async Task Refresh(bool manual = false)
        {
            if (busy || closed || (!manual && paused) ||
                ((WindowState == WindowState.Minimized || !IsVisible) && !backgroundSampling && !continueInTray && !sharing.Enabled)) return;
            busy = true;
            UpdateToolbar();
            Sample reading = null;
            string error = null;
            try { reading = await Task.Run(() => collector.Collect()).ConfigureAwait(false); }
            catch (InvalidOperationException) { error = "Sample unavailable · retrying"; }
            catch (System.ComponentModel.Win32Exception) { error = "Windows readings unavailable · retrying"; }
            await Dispatcher.InvokeAsync(delegate
            {
                busy = false;
                if (closed) { collector.Dispose(); return; }
                UpdateToolbar();
                if (error != null) { status.Text = error; return; }
                if (!manual && paused) return;
                latest = reading;
                history.Add(reading);
                if (history.Count > 120) history.RemoveAt(0);
                if (!paused) { sharing.Update(reading); UpdatePages(reading); }
                Render();
            });
        }

        private void BuildPage()
        {
            heading.Text = view;
            UpdateToolbar();
            page.Children.Clear(); values.Clear(); notes.Clear(); charts.Clear(); dials.Clear();
            pageReading = null; historyReadings = null; historyStatus = null; alertLog = null; pauseOption = null;
            if (view == "Inventories") { BuildInventory(); return; }
            if (view == "AI connection") { sharing.Build(page); return; }
            if (view != "Overview") { BuildFeaturePage(); return; }

            if (cockpit)
            {
                page.Children.Add(BuildCockpitDials());
                var secondary = new System.Windows.Controls.Primitives.UniformGrid { Columns = 3 };
                foreach (var metric in new[] { "Sensors", "Power", "Network", "Storage" }) secondary.Children.Add(Card(metric, false));
                page.Children.Add(secondary);
            }
            else
            {
                var cards = new System.Windows.Controls.Primitives.UniformGrid { Columns = 3 };
                foreach (var metric in Metrics) cards.Children.Add(Card(metric, false));
                page.Children.Add(cards);
            }
            var app = Label("", 13, Muted);
            app.Margin = new Thickness(4, 12, 0, 0);
            values["App"] = app;
            page.Children.Add(app);
            Render();
        }

        private Button Card(string metric, bool instrument)
        {
            Brush accent = metric == "CPU" || metric == "Power" || metric == "Storage" ? Purple : Cyan;
            var content = new StackPanel();
            content.Children.Add(Label(metric.ToUpperInvariant() + "  ↗", 13, accent, true));
            var number = Label("Unavailable", instrument ? 52 : 30, Ink, true);
            number.Margin = new Thickness(0, 8, 0, 4);
            values[metric] = number;
            content.Children.Add(number);
            AddMetricGraphs(content, metric, charts, false);
            var note = Label("", 13, Muted);
            note.MinHeight = 38;
            notes[metric] = note;
            content.Children.Add(note);
            var button = ActionButton(content);
            button.Margin = new Thickness(4);
            button.MinHeight = instrument ? 215 : cockpit ? 150 : 195;
            AutomationProperties.SetName(button, "Expand " + metric);
            button.Click += delegate { OpenDetail(metric); };
            return button;
        }

        private void Render()
        {
            status.Text = (history.Count == 0 ? "Waiting for first sample" : "●  " + latest.Time.ToString("HH:mm:ss") + "  ·  Local readings")
                + (paused ? "  ·  Paused" : sharing.Enabled ? "  ·  AI sharing on" : "  ·  AI sharing off");
            Set("CPU", Percent(latest.Cpu), "Total logical processor activity");
            Set("Memory", Percent(latest.Ram), latest.Total > 0 ? Bytes(latest.Total - latest.Available) + " / " + Bytes(latest.Total) : "Physical memory unavailable");
            Set("Network", Speed(latest.Down), "Download  ·  Upload " + Speed(latest.Up));
            Set("Power", Percent(latest.Charge), latest.Battery + " · " + latest.Power);
            Set("Storage", Speed(latest.DiskRead), "Read  ·  Write " + Speed(latest.DiskWrite));
            Set("Sensors", "On demand", "Open Sensors in the sidebar to read Windows hardware providers.");
            Set("App", "Monitor usage   " + Percent(latest.AppCpu) + " CPU  ·  " + Bytes((ulong)latest.AppMemory) + " working set  ·  5 s sampling", "");
            foreach (var graph in charts.Concat(detailCharts)) graph.Update(history);
            foreach (var dial in dials) dial.Update(latest);
            UpdateTray();
            if (liveDetail != null) liveDetail.Text = Detail(detailName);
            if (pageReading != null) pageReading.Text = Detail(view == "Activity" ? "CPU" : view == "Health" ? "Power" : view);
        }

        private void Set(string key, string value, string note)
        {
            TextBlock block;
            if (values.TryGetValue(key, out block)) block.Text = value;
            if (notes.TryGetValue(key, out block)) block.Text = note;
        }

        private void OpenDetail(string metric)
        {
            if (detailOverlay != null) CloseDetail();
            detailName = metric;
            previousFocus = Keyboard.FocusedElement;
            liveDetail = Label(Detail(metric), 16, Ink);
            var surface = new DockPanel { LastChildFill = true };
            var top = new DockPanel { Margin = new Thickness(0, 0, 0, 20) };
            var close = ActionButton("Close  ×");
            close.Foreground = Cyan;
            close.BorderBrush = Cyan;
            DockPanel.SetDock(close, Dock.Right);
            close.Click += delegate { CloseDetail(); };
            top.Children.Add(close);
            top.Children.Add(Label(metric, 34, Purple, true));
            DockPanel.SetDock(top, Dock.Top);
            surface.Children.Add(top);
            var details = new StackPanel();
            AddMetricGraphs(details, metric, detailCharts, true);
            details.Children.Add(liveDetail);
            foreach (var graph in detailCharts) graph.Update(history);
            surface.Children.Add(new ScrollViewer { Content = details, VerticalScrollBarVisibility = ScrollBarVisibility.Auto });
            var card = new Border
            {
                Child = surface, Background = Panel, BorderBrush = BorderColor, BorderThickness = new Thickness(1),
                CornerRadius = new CornerRadius(18), Margin = new Thickness(55, 38, 55, 38), Padding = new Thickness(26)
            };
            KeyboardNavigation.SetTabNavigation(card, KeyboardNavigationMode.Cycle);
            detailOverlay = new Grid { Background = ColorOf("#CF090B12"), Margin = new Thickness(0) };
            Grid.SetZIndex(detailOverlay, 10);
            detailOverlay.Children.Add(card);
            detailOverlay.MouseLeftButtonDown += delegate(object sender, MouseButtonEventArgs args)
            {
                if (ReferenceEquals(args.OriginalSource, detailOverlay)) CloseDetail();
            };
            contentRoot.Children.Add(detailOverlay);
            contentLayout.IsEnabled = false;
            close.Focus();
        }

        private void CloseDetail()
        {
            if (detailOverlay == null) return;
            contentRoot.Children.Remove(detailOverlay);
            detailOverlay = null;
            liveDetail = null;
            detailCharts.Clear();
            contentLayout.IsEnabled = true;
            if (previousFocus != null) Keyboard.Focus(previousFocus);
            previousFocus = null;
        }

        private string Detail(string item)
        {
            switch (item)
            {
                case "CPU":
                    return "Total CPU: " + Percent(latest.Cpu) + "\nProcessor performance relative to nominal: " + Percent(latest.CpuPerformance) +
                        "\n\nTop accessible processes · 100% per logical core · working sets can overlap\n\n" +
                        string.Join("\n", latest.Processes.Select(p => p.Name + "    " + Percent(p.Cpu) + "    " + Bytes((ulong)p.Memory)));
                case "Memory":
                    return "Physical RAM used: " + Percent(latest.Ram) + "\nAvailable: " +
                        (latest.Total > 0 ? Bytes(latest.Available) : "Unavailable") +
                        "\nPages read from disk: " + Number(latest.PagesIn) + "/s\nPages written to disk: " + Number(latest.PagesOut) + "/s\n\n" +
                        "Pagefile occupancy reported by Windows: " + Percent(latest.PagefileUse) + "\nPage counters include mapped-file I/O. " +
                        "If low available memory and sustained page reads coincide with slowdowns, review the largest working sets in CPU details.";
                case "Network":
                    return "Download: " + Speed(latest.Down) + "\nUpload: " + Speed(latest.Up) +
                        "\nWi-Fi reported link speed: " + (latest.WifiLink.HasValue ? Number(latest.WifiLink) + " Mbit/s" : "Unavailable") +
                        "\n\nTotals cover matched active interfaces, including virtual adapters where visible. VPN traffic can be counted twice. SSID and signal strength are unavailable.";
                case "Power": return latest.Battery + "\nCharge: " + Percent(latest.Charge) + "\n" + latest.Power + "\nCharger wattage and battery health are unavailable.";
                case "Storage": return "Physical disk read: " + Speed(latest.DiskRead) + "\nPhysical disk write: " + Speed(latest.DiskWrite) + "\n\nOpen Inventories to refresh volume free space and program size estimates.";
                default: return "CPU temperature requires a verified CPU package sensor. Windows thermal zones are firmware readings without a verified CPU mapping on this PC. Open Sensors to check the NVIDIA GPU and firmware providers separately.";
            }
        }

        private void BuildInventory()
        {
            var refresh = ActionButton("Refresh inventories");
            refresh.HorizontalAlignment = HorizontalAlignment.Left;
            var results = Label(inventoryText.Length == 0 ? "Refresh to read volumes, installed-program estimates and configured printer queues." : inventoryText, 14, Ink);
            results.Margin = new Thickness(0, 14, 0, 0);
            refresh.Click += async delegate
            {
                refresh.IsEnabled = false;
                results.Text = "Reading local inventories…";
                inventoryText = await Task.Run(() => Inventory.Read());
                results.Text = inventoryText;
                refresh.IsEnabled = true;
            };
            page.Children.Add(refresh); page.Children.Add(results);
        }

        internal static TextBlock Label(string text, double size, Brush color, bool bold = false)
        {
            return new TextBlock { Text = text, Foreground = color, FontSize = size,
                FontWeight = bold ? FontWeights.SemiBold : FontWeights.Normal, TextWrapping = TextWrapping.Wrap };
        }

        internal static Button ActionButton(object content)
        {
            var button = new Button { Content = content, Padding = new Thickness(13, 9, 13, 9),
                Background = Panel, Foreground = Ink, BorderBrush = BorderColor,
                HorizontalContentAlignment = HorizontalAlignment.Stretch, VerticalContentAlignment = VerticalAlignment.Top };
            var surface = new FrameworkElementFactory(typeof(Border), "Surface");
            surface.SetBinding(Border.BackgroundProperty, new System.Windows.Data.Binding("Background")
                { RelativeSource = System.Windows.Data.RelativeSource.TemplatedParent });
            surface.SetBinding(Border.PaddingProperty, new System.Windows.Data.Binding("Padding")
                { RelativeSource = System.Windows.Data.RelativeSource.TemplatedParent });
            surface.SetBinding(Border.BorderBrushProperty, new System.Windows.Data.Binding("BorderBrush")
                { RelativeSource = System.Windows.Data.RelativeSource.TemplatedParent });
            surface.SetValue(Border.BorderThicknessProperty, new Thickness(1));
            surface.SetValue(Border.CornerRadiusProperty, new CornerRadius(7));
            surface.AppendChild(new FrameworkElementFactory(typeof(ContentPresenter)));
            var template = new ControlTemplate(typeof(Button)) { VisualTree = surface };
            var hover = new Trigger { Property = UIElement.IsMouseOverProperty, Value = true };
            hover.Setters.Add(new Setter(Border.BackgroundProperty, ColorOf("#292D43"), "Surface"));
            template.Triggers.Add(hover);
            var focus = new Trigger { Property = UIElement.IsKeyboardFocusedProperty, Value = true };
            focus.Setters.Add(new Setter(Border.BorderBrushProperty, Cyan, "Surface"));
            template.Triggers.Add(focus);
            var disabled = new Trigger { Property = UIElement.IsEnabledProperty, Value = false };
            disabled.Setters.Add(new Setter(UIElement.OpacityProperty, 0.55, "Surface"));
            template.Triggers.Add(disabled);
            button.Template = template;
            return button;
        }

        private static Brush ColorOf(string hex)
        {
            var brush = (SolidColorBrush)new BrushConverter().ConvertFromString(hex);
            brush.Freeze();
            return brush;
        }

        internal static string Bytes(ulong bytes) { return (bytes / 1048576.0).ToString("0.0") + " MiB"; }
        internal static string Speed(double? value)
        {
            if (!value.HasValue) return "Unavailable";
            return value >= 1048576 ? (value.Value / 1048576).ToString("0.0") + " MiB/s" :
                (value.Value / 1024).ToString("0.0") + " KiB/s";
        }
        internal static string Number(double? value) { return value.HasValue ? value.Value.ToString("0.0") : "Unavailable"; }
        internal static string Percent(double? value) { return value.HasValue ? Number(value) + "%" : "Unavailable"; }

        private static void AddMetricGraphs(StackPanel host, string metric, List<LiveGraph> graphs, bool expanded)
        {
            switch (metric)
            {
                case "CPU": AddGraph(host, graphs, "CPU load", Purple, sample => sample.Cpu, expanded); break;
                case "Memory": AddGraph(host, graphs, "RAM in use", Cyan, sample => sample.Ram, expanded); break;
                case "Power": AddGraph(host, graphs, "Battery charge", Purple, sample => sample.Charge, expanded); break;
                case "Sensors":
                    AddGraph(host, graphs, "CPU temperature", ColorOf("#FFB45F"), sample => null, expanded, 125, "°C");
                    break;
                case "Network":
                    AddGraph(host, graphs, "Download", Cyan, sample => sample.Down, expanded, 0, "traffic rate");
                    if (expanded) AddGraph(host, graphs, "Upload", Purple, sample => sample.Up, true, 0, "traffic rate");
                    break;
                case "Storage":
                    AddGraph(host, graphs, "Disk read", Purple, sample => sample.DiskRead, expanded, 0, "transfer rate");
                    if (expanded) AddGraph(host, graphs, "Disk write", Cyan, sample => sample.DiskWrite, true, 0, "transfer rate");
                    break;
            }
        }

        private static void AddGraph(StackPanel host, List<LiveGraph> graphs, string title, Brush accent,
            Func<Sample, double?> select, bool expanded, double maximum = 100, string unit = "%")
        {
            var graph = new Chart(accent, maximum, unit) { Height = expanded ? 108 : 32,
                ShowAxes = expanded, Margin = new Thickness(0, 3, 0, 7) };
            AutomationProperties.SetName(graph, title + " graph");
            if (expanded) host.Children.Add(Label(title + " · recent samples", 13, accent, true));
            host.Children.Add(graph);
            graphs.Add(new LiveGraph(graph, select));
        }

        private sealed class LiveGraph
        {
            private readonly Chart chart;
            private readonly Func<Sample, double?> select;
            internal LiveGraph(Chart chart, Func<Sample, double?> select) { this.chart = chart; this.select = select; }
            internal void Update(List<Sample> samples) { chart.Update(samples, select); }
        }

        private sealed class Chart : FrameworkElement
        {
            private readonly Brush accent;
            private double?[] points = new double?[0];
            private double[] positions = new double[0];
            private readonly double maximum;
            private readonly string unit;
            private DateTime from, until;
            internal bool ShowAxes;
            internal Chart(Brush accent, double maximum = 100, string unit = "%")
            {
                this.accent = accent;
                this.maximum = maximum;
                this.unit = unit;
            }
            internal void Update(List<Sample> samples, Func<Sample, double?> selector)
            {
                DateTime cutoff = samples.Count > 0 ? samples[samples.Count - 1].Time.AddMinutes(-10) : DateTime.MinValue;
                var visible = samples.Where(s => s.Time >= cutoff).ToArray();
                points = visible.Select(selector).ToArray();
                if (visible.Length > 0)
                {
                    var end = visible[visible.Length - 1].Time;
                    double span = Math.Max(30, (end - visible[0].Time).TotalSeconds);
                    positions = visible.Select(s => 1 - (end - s.Time).TotalSeconds / span).ToArray();
                    maximumGap = 12.0 / span;
                    until = end;
                    from = end.AddSeconds(-span);
                }
                InvalidateVisual();
            }
            private double maximumGap = .15;
            internal void UpdateRange(IEnumerable<Sample> samples, Func<Sample, double?> selector, DateTime utc, TimeSpan period)
            {
                var end = utc.ToUniversalTime();
                from = end - period;
                until = end;
                var visible = samples.ToArray();
                points = visible.Select(selector).ToArray();
                positions = visible.Select(row => Math.Max(0, Math.Min(1, 1 - (end - row.Time.ToUniversalTime()).TotalSeconds / period.TotalSeconds))).ToArray();
                maximumGap = Math.Max(60 / period.TotalSeconds, 1.0 / 720) * 1.5;
                InvalidateVisual();
            }

            protected override void OnRender(DrawingContext dc)
            {
                double width = ActualWidth - (ShowAxes ? 71 : 2), height = ActualHeight - (ShowAxes ? 24 : 5);
                if (width < 15 || height < 10) return;
                var pen = new Pen(accent, 1.7);
                var guide = new Pen(BorderColor, 1);
                double scale = maximum > 0 ? maximum : Math.Max(1, points.Where(p => p.HasValue).Select(p => p.Value).DefaultIfEmpty().Max());
                double top = 4;
                for (int i = 0; i <= 2; i++)
                {
                    double y = top + height * i / 2;
                    dc.DrawLine(guide, new Point(0, y), new Point(width, y));
                    if (ShowAxes)
                    {
                        double mark = scale * (2 - i) / 2;
                        Text(dc, maximum == 0 ? Speed(mark) : mark.ToString("0") + unit, width + 5, y - 6);
                    }
                }
                if (ShowAxes && from != default(DateTime))
                {
                    bool days = until - from > TimeSpan.FromDays(1);
                    string format = days ? "dd MMM" : "HH:mm";
                    Text(dc, from.ToLocalTime().ToString(format), 0, top + height + 4);
                    Text(dc, until.ToLocalTime().ToString(format), Math.Max(0, width - 46), top + height + 4);
                }

                var fill = new SolidColorBrush(((SolidColorBrush)accent).Color) { Opacity = .14 };
                Point? previous = null;
                for (int i = 0; i < points.Length; i++)
                {
                    if (!points[i].HasValue) { previous = null; continue; }
                    var point = new Point(width * positions[i], top + height * (1 - Math.Min(scale, points[i].Value) / scale));
                    if (!previous.HasValue || positions[i] - positions[i - 1] > maximumGap)
                        dc.DrawEllipse(accent, null, point, 2, 2);
                    else
                    {
                        Point start = previous.Value;
                        var area = new StreamGeometry();
                        using (var path = area.Open())
                        {
                            path.BeginFigure(new Point(start.X, top + height), true, true);
                            path.LineTo(start, true, false);
                            path.LineTo(point, true, false);
                            path.LineTo(new Point(point.X, top + height), true, false);
                        }
                        dc.DrawGeometry(fill, null, area);
                        dc.DrawLine(pen, start, point);
                    }
                    previous = point;
                }
                if (ShowAxes && !previous.HasValue && !points.Any(point => point.HasValue))
                    Text(dc, "No readings available", Math.Max(0, width / 2 - 52), height / 2 - 4);
            }

            private static void Text(DrawingContext dc, string content, double x, double y)
            {
                var text = new FormattedText(content, System.Globalization.CultureInfo.CurrentCulture,
                    FlowDirection.LeftToRight, new Typeface("Segoe UI"), 10, Muted, 1);
                dc.DrawText(text, new Point(x, y));
            }
        }
    }
}
