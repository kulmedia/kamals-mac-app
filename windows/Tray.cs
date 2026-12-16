using System;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using Forms = System.Windows.Forms;

namespace Kulmedia.WindowsMonitor
{
    internal sealed partial class MonitorWindow
    {
        private Forms.NotifyIcon trayIcon;
        private Forms.ToolStripMenuItem trayPause;
        private bool continueInTray, exitRequested;
        private CheckBox pauseOption;

        private void CreateToolbar()
        {
            var segments = new StackPanel { Orientation = Orientation.Horizontal };
            dashboardSegment = OverviewButton("Dashboard", false);
            cockpitSegment = OverviewButton("Cockpit", true);
            segments.Children.Add(dashboardSegment);
            segments.Children.Add(cockpitSegment);
            layoutSwitch = new Border { Child = segments, BorderBrush = ColorOf("#5B467E"), BorderThickness = new Thickness(1),
                Background = Canvas, CornerRadius = new CornerRadius(10), Padding = new Thickness(2) };
            System.Windows.Automation.AutomationProperties.SetName(layoutSwitch, "Overview layout switch");
            overviewActions.Children.Add(layoutSwitch);
            pauseControl = ActionButton("Ⅱ  Pause");
            pauseControl.Click += async delegate { await SetPaused(!paused); };
            refreshControl = ActionButton("↻");
            refreshControl.ToolTip = "Refresh live readings";
            System.Windows.Automation.AutomationProperties.SetName(refreshControl, "Refresh live readings");
            refreshControl.Click += async delegate { await Refresh(true); };
            foreach (var button in new[] { pauseControl, refreshControl })
            {
                button.Foreground = Cyan;
                button.BorderBrush = ColorOf("#399096");
                button.Background = ColorOf("#173039");
                button.FontSize = 13;
                button.Padding = new Thickness(8, 5, 8, 5);
                button.Margin = new Thickness(5, 2, 0, 2);
                overviewActions.Children.Add(button);
            }
        }

        private void UpdateToolbar()
        {
            layoutSwitch.Visibility = view == "Overview" ? Visibility.Visible : Visibility.Collapsed;
            foreach (var button in new[] { dashboardSegment, cockpitSegment })
            {
                bool selected = object.Equals(button.Tag, cockpit);
                button.Background = selected ? ColorOf("#3A2855") : Canvas;
                button.BorderBrush = selected ? ColorOf("#9B73D4") : Canvas;
                button.Foreground = selected ? Purple : Muted;
                System.Windows.Automation.AutomationProperties.SetItemStatus(button, selected ? "Selected" : "");
            }
            pauseControl.Content = paused ? "▶  Resume" : "Ⅱ  Pause";
            pauseControl.ToolTip = paused ? "Resume automatic sampling" : "Pause automatic sampling";
            System.Windows.Automation.AutomationProperties.SetName(pauseControl, paused ? "Resume sampling" : "Pause sampling");
            refreshControl.IsEnabled = !busy;
        }

        private Button OverviewButton(string name, bool useCockpit)
        {
            var button = ActionButton(name);
            button.Margin = new Thickness(1, 0, 1, 0);
            button.Padding = new Thickness(8, 5, 8, 5);
            button.FontSize = 12;
            button.VerticalAlignment = VerticalAlignment.Center;
            button.Tag = useCockpit;
            button.Click += delegate { cockpit = useCockpit; BuildPage(); };
            return button;
        }

        private void EnableTray()
        {
            if (trayIcon != null) return;
            var menu = new Forms.ContextMenuStrip();
            menu.Items.Add("Show Kamals PC App", null, delegate { ShowFromTray(); });
            trayPause = new Forms.ToolStripMenuItem("Pause sampling");
            trayPause.Click += async delegate { await SetPaused(!paused); };
            menu.Items.Add(trayPause);
            menu.Items.Add(new Forms.ToolStripSeparator());
            menu.Items.Add("Quit", null, delegate
            {
                exitRequested = true;
                Close();
            });
            trayIcon = new Forms.NotifyIcon { Icon = System.Drawing.SystemIcons.Information, ContextMenuStrip = menu,
                Text = "Kamals PC App", Visible = true };
            trayIcon.DoubleClick += delegate { ShowFromTray(); };
            UpdateTray();
        }

        private void ShowFromTray()
        {
            Show();
            if (WindowState == WindowState.Minimized) WindowState = WindowState.Normal;
            Activate();
        }

        private void UpdateTray()
        {
            if (trayIcon == null) return;
            trayIcon.Text = paused ? "Kamals PC App · Sampling paused" :
                "Kamals PC App · CPU " + Percent(latest.Cpu) + " · RAM " + Percent(latest.Ram);
            trayPause.Text = paused ? "Resume sampling" : "Pause sampling";
        }

        private async Task SetPaused(bool value)
        {
            if (paused == value) return;
            paused = value;
            if (pauseOption != null && pauseOption.IsChecked != value) pauseOption.IsChecked = value;
            if (value)
            {
                sharing.Update(null);
                ResetAlertStreaks();
                status.Text = "Sampling paused";
            }
            UpdateTray();
            UpdateToolbar();
            if (!value) await Refresh();
        }

        private void DisposeTray()
        {
            if (trayIcon == null) return;
            var menu = trayIcon.ContextMenuStrip;
            trayIcon.Visible = false;
            trayIcon.Dispose();
            menu.Dispose();
            trayIcon = null;
            trayPause = null;
            continueInTray = false;
        }
    }
}
