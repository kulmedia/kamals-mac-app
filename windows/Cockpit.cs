using System;
using System.Windows;
using System.Windows.Automation;
using System.Windows.Controls;
using System.Windows.Controls.Primitives;
using System.Windows.Media;

namespace Kulmedia.WindowsMonitor
{
    internal sealed partial class MonitorWindow
    {
        private Border BuildCockpitDials()
        {
            var panel = new UniformGrid { Columns = 3, Margin = new Thickness(12) };
            AddDial(panel, "CPU load", "CPU", Purple, s => s.Cpu, "%");
            AddDial(panel, "CPU temperature", "Sensors", ColorOf("#FFB45F"), s => null, "°C");
            AddDial(panel, "RAM in use", "Memory", Cyan, s => s.Ram, "%");
            return new Border { Background = Panel, CornerRadius = new CornerRadius(17),
                BorderBrush = BorderColor, BorderThickness = new Thickness(1), Margin = new Thickness(4, 0, 4, 8), Child = panel };
        }

        private void AddDial(UniformGrid panel, string title, string detail, Brush accent, Func<Sample, double?> read, string unit)
        {
            var dial = new CockpitDial(title, accent, read, unit);
            dials.Add(dial);
            var button = ActionButton(dial.Element);
            button.Background = Panel;
            button.BorderBrush = Panel;
            button.Padding = new Thickness(8);
            AutomationProperties.SetName(button, "Expand " + title);
            button.Click += delegate { OpenDetail(detail); };
            panel.Children.Add(button);
        }

        private sealed class CockpitDial
        {
            private readonly Func<Sample, double?> read;
            private readonly string unit;
            private readonly DialGraphic graphic;
            private readonly TextBlock value, caption;
            internal StackPanel Element { get; private set; }

            internal CockpitDial(string title, Brush accent, Func<Sample, double?> read, string unit)
            {
                this.read = read;
                this.unit = unit;
                Element = new StackPanel { HorizontalAlignment = HorizontalAlignment.Center };
                var face = new Grid { Width = 158, Height = 158 };
                graphic = new DialGraphic(accent);
                face.Children.Add(graphic);
                var center = new StackPanel { HorizontalAlignment = HorizontalAlignment.Center, VerticalAlignment = VerticalAlignment.Center };
                value = Label("—", 45, accent, true);
                value.TextAlignment = TextAlignment.Center;
                caption = Label("Unavailable", 11, Muted);
                caption.TextAlignment = TextAlignment.Center;
                center.Children.Add(value);
                center.Children.Add(caption);
                face.Children.Add(center);
                Element.Children.Add(new Viewbox { Child = face, MaxWidth = 158, StretchDirection = StretchDirection.DownOnly });
                var label = Label(title.ToUpperInvariant(), 12, Muted, true);
                label.TextAlignment = TextAlignment.Center;
                label.Margin = new Thickness(0, 4, 0, 0);
                Element.Children.Add(label);
            }

            internal void Update(Sample sample)
            {
                double? reading = read(sample);
                value.Text = reading.HasValue ? reading.Value.ToString("0") : "—";
                caption.Text = reading.HasValue ? unit : "Unavailable";
                graphic.Percent = reading;
                graphic.InvalidateVisual();
            }
        }

        private sealed class DialGraphic : FrameworkElement
        {
            private readonly Brush accent;
            internal double? Percent;

            internal DialGraphic(Brush accent) { this.accent = accent; }

            protected override void OnRender(DrawingContext drawing)
            {
                var center = new Point(ActualWidth / 2, ActualHeight / 2);
                double radius = Math.Min(center.X, center.Y) - 6;
                if (radius <= 0) return;
                drawing.DrawEllipse(Canvas, new Pen(BorderColor, 1), center, radius, radius);
                for (int tick = 0; tick <= 30; tick++)
                {
                    bool major = tick % 5 == 0;
                    double angle = 135 + tick * 9.0;
                    drawing.DrawLine(new Pen(major ? Muted : BorderColor, major ? 1.5 : 1),
                        At(center, radius - 4, angle), At(center, radius - (major ? 12 : 8), angle));
                }
                Track(drawing, center, radius - 19, 270, BorderColor);
                if (Percent.HasValue && Percent.Value > 0)
                    Track(drawing, center, radius - 19, Math.Min(100, Percent.Value) * 2.7, accent);
            }

            private static Point At(Point center, double radius, double angle)
            {
                double radians = Math.PI * angle / 180;
                return new Point(center.X + radius * Math.Cos(radians), center.Y + radius * Math.Sin(radians));
            }

            private static void Track(DrawingContext drawing, Point center, double radius, double sweep, Brush brush)
            {
                if (radius <= 0) return;
                var curve = new StreamGeometry();
                using (var context = curve.Open())
                {
                    context.BeginFigure(At(center, radius, 135), false, false);
                    context.ArcTo(At(center, radius, 135 + sweep), new Size(radius, radius), 0,
                        sweep > 180, SweepDirection.Clockwise, true, false);
                }
                var pen = new Pen(brush, 4) { StartLineCap = PenLineCap.Round, EndLineCap = PenLineCap.Round };
                drawing.DrawGeometry(null, pen, curve);
            }
        }
    }
}
