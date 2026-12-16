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

        private Button OverviewButton(string name, ListBox navigation)
        {
            var button = ActionButton(name);
            button.Margin = new Thickness(6, 0, 0, 0);
            button.VerticalAlignment = VerticalAlignment.Center;
            button.Click += delegate { navigation.SelectedItem = name; };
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
