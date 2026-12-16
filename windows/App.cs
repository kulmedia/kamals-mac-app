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
        private readonly Dictionary<string, Chart> charts = new Dictionary<string, Chart>();
        private Sample latest = new Sample();
        private bool busy, closed;
        private string view = "Dashboard";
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
            DockPanel.SetDock(overviewActions, Dock.Right);
            overviewActions.Children.Add(OverviewButton("Dashboard", menu));
            overviewActions.Children.Add(OverviewButton("Cockpit", menu));
            overviewHeader.Children.Add(overviewActions);
            overviewHeader.Children.Add(heading);
            main.Children.Add(overviewHeader);
            status.Margin = new Thickness(0, 0, 0, 17);
            main.Children.Add(status);
            StateChanged += async delegate { if (WindowState != WindowState.Minimized && !paused) await Refresh(); };
            main.Children.Add(page);
            menu.SelectedItem = "Dashboard";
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

        private async Task Refresh()
        {
            if (busy || closed || paused || ((WindowState == WindowState.Minimized || !IsVisible) && !backgroundSampling && !continueInTray && !sharing.Enabled)) return;
            busy = true;
            try
            {
                var sample = await Task.Run(() => collector.Collect());
                if (closed || paused) return;
                latest = sample;
                history.Add(sample);
                if (history.Count > 120) history.RemoveAt(0);
                sharing.Update(sample);
                UpdatePages(sample);
                Render();
            }
            catch (InvalidOperationException) { status.Text = "Sample unavailable · retrying"; }
            catch (System.ComponentModel.Win32Exception) { status.Text = "Windows readings unavailable · retrying"; }
            finally { busy = false; if (closed) collector.Dispose(); }
        }

        private void BuildPage()
        {
            heading.Text = view;
            overviewActions.Visibility = view == "Dashboard" || view == "Cockpit" ? Visibility.Visible : Visibility.Collapsed;
            page.Children.Clear(); values.Clear(); notes.Clear(); charts.Clear(); dials.Clear();
            pageReading = null; historyReadings = null; historyStatus = null; alertLog = null; pauseOption = null;
            if (view == "Inventories") { BuildInventory(); return; }
            if (view == "AI connection") { sharing.Build(page); return; }
            if (view != "Dashboard" && view != "Cockpit") { BuildFeaturePage(); return; }

            if (view == "Cockpit")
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
            if (metric == "CPU" || metric == "Memory" || metric == "Power")
            {
                var chart = new Chart(accent) { Height = instrument ? 66 : 31, Margin = new Thickness(0, 1, 0, 5) };
                content.Children.Add(chart);
                charts[metric] = chart;
            }
            var note = Label("", 13, Muted);
            note.MinHeight = 38;
            notes[metric] = note;
            content.Children.Add(note);
            var button = ActionButton(content);
            button.Margin = new Thickness(4);
            button.MinHeight = instrument ? 215 : view == "Cockpit" ? 134 : 175;
            AutomationProperties.SetName(button, "Expand " + metric);
            button.Click += delegate { OpenDetail(metric); };
            return button;
        }

        private void Render()
        {
            status.Text = (history.Count == 0 ? "Waiting for first sample" : "●  " + latest.Time.ToString("HH:mm:ss") + "  ·  Local readings")
                + (sharing.Enabled ? "  ·  AI sharing on" : "  ·  AI sharing off");
            Set("CPU", Percent(latest.Cpu), "Total logical processor activity");
            Set("Memory", Percent(latest.Ram), latest.Total > 0 ? Bytes(latest.Total - latest.Available) + " / " + Bytes(latest.Total) : "Physical memory unavailable");
            Set("Network", Speed(latest.Down), "Download  ·  Upload " + Speed(latest.Up));
            Set("Power", Percent(latest.Charge), latest.Battery + " · " + latest.Power);
            Set("Storage", Speed(latest.DiskRead), "Read  ·  Write " + Speed(latest.DiskWrite));
            Set("Sensors", "On demand", "Open Sensors in the sidebar to read Windows hardware providers.");
            Set("App", "Monitor usage   " + Percent(latest.AppCpu) + " CPU  ·  " + Bytes((ulong)latest.AppMemory) + " working set  ·  5 s sampling", "");
            foreach (var chart in charts)
                chart.Value.Update(history, chart.Key == "CPU" ? (Func<Sample, double?>)(s => s.Cpu) : chart.Key == "Power" ? (Func<Sample, double?>)(s => s.Charge) : s => s.Ram);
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
            surface.Children.Add(new ScrollViewer { Content = liveDetail, VerticalScrollBarVisibility = ScrollBarVisibility.Auto });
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
                default: return "Open Sensors in the sidebar to refresh Windows GPU-engine and firmware thermal-zone readings. Component temperatures and fan RPM depend on the hardware provider.";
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

        private sealed class Chart : FrameworkElement
        {
            private readonly Brush accent;
            private double?[] points = new double?[0];
            private double[] positions = new double[0];
            internal Chart(Brush accent) { this.accent = accent; }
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
                }
                InvalidateVisual();
            }
            private double maximumGap = .15;
            internal void UpdateRange(IEnumerable<Sample> samples, Func<Sample, double?> selector, DateTime utc, TimeSpan period)
            {
                var end = utc.ToUniversalTime();
                var visible = samples.ToArray();
                points = visible.Select(selector).ToArray();
                positions = visible.Select(row => Math.Max(0, Math.Min(1, 1 - (end - row.Time.ToUniversalTime()).TotalSeconds / period.TotalSeconds))).ToArray();
                maximumGap = Math.Max(60 / period.TotalSeconds, 1.0 / 720) * 1.5;
                InvalidateVisual();
            }

            protected override void OnRender(DrawingContext dc)
            {
                var pen = new Pen(accent, 1.5);
                var guide = new Pen(BorderColor, 1);
                for (int i = 1; i <= 3; i++)
                    dc.DrawLine(guide, new Point(0, ActualHeight * i / 3), new Point(ActualWidth, ActualHeight * i / 3));
                for (int i = 0; i < points.Length; i++)
                {
                    if (!points[i].HasValue) continue;
                    double x = ActualWidth * positions[i];
                    var point = new Point(x, ActualHeight * (1 - points[i].Value / 100));
                    if (i == 0 || !points[i - 1].HasValue || positions[i] - positions[i - 1] > maximumGap) dc.DrawEllipse(accent, null, point, 2, 2);
                    else dc.DrawLine(pen, new Point(ActualWidth * positions[i - 1], ActualHeight * (1 - points[i - 1].Value / 100)), point);
                }
            }
        }
    }
}
