using System;
using cAlgo.API;

namespace cAlgo
{
    public enum DealingRangeMode
    {
        SwingStructure,
        RollingLookback
    }

    [Indicator(IsOverlay = true, TimeZone = TimeZones.UTC, AccessRights = AccessRights.None)]
    public class PremiumDiscountMatrixPro : Indicator
    {
        [Parameter("Dealing Range Mode", DefaultValue = DealingRangeMode.SwingStructure, Group = "Dealing Range")]
        public DealingRangeMode RangeMode { get; set; }

        [Parameter("Swing Length (Left & Right)", DefaultValue = 10, MinValue = 2, MaxValue = 100, Group = "Dealing Range")]
        public int SwingLength { get; set; }

        [Parameter("Rolling Lookback Bars", DefaultValue = 60, MinValue = 10, MaxValue = 500, Group = "Dealing Range")]
        public int LookbackBars { get; set; }

        [Parameter("Right Extension (Bars)", DefaultValue = 12, MinValue = 1, MaxValue = 100, Group = "Dealing Range")]
        public int ExtendBars { get; set; }

        [Parameter("Show OTE Zones (62-79% / 21-38%)", DefaultValue = true, Group = "Visuals")]
        public bool ShowOte { get; set; }

        [Parameter("Show Level Labels", DefaultValue = true, Group = "Visuals")]
        public bool ShowLabels { get; set; }

        [Parameter("Show Status HUD", DefaultValue = true, Group = "Visuals")]
        public bool ShowHud { get; set; }

        [Parameter("Premium Zone Color", DefaultValue = "#24EF5350", Group = "Visuals")]
        public Color PremiumColor { get; set; }

        [Parameter("Discount Zone Color", DefaultValue = "#2426A69A", Group = "Visuals")]
        public Color DiscountColor { get; set; }

        [Parameter("Bearish OTE Color", DefaultValue = "#3CEf5350", Group = "Visuals")]
        public Color BearOteColor { get; set; }

        [Parameter("Bullish OTE Color", DefaultValue = "#3C26A69A", Group = "Visuals")]
        public Color BullOteColor { get; set; }

        [Parameter("Boundary Line Color", DefaultValue = "#B2B5BE", Group = "Visuals")]
        public Color BoundaryColor { get; set; }

        [Parameter("Equilibrium Line Color", DefaultValue = "#CCFFFFFF", Group = "Visuals")]
        public Color EqColor { get; set; }

        [Parameter("OTE 70.5% / 29.5% Color", DefaultValue = "#CCFFEB3B", Group = "Visuals")]
        public Color OteLineColor { get; set; }

        // Exposed data series for cBots
        [Output("Dealing Range High (100%)", LineColor = "Transparent")]
        public IndicatorDataSeries RangeHighSeries { get; set; }

        [Output("Equilibrium (50% EQ)", LineColor = "Transparent")]
        public IndicatorDataSeries EquilibriumSeries { get; set; }

        [Output("Dealing Range Low (0%)", LineColor = "Transparent")]
        public IndicatorDataSeries RangeLowSeries { get; set; }

        [Output("Price Position (%)", LineColor = "Transparent")]
        public IndicatorDataSeries PositionPctSeries { get; set; }

        private double _swingHi = double.NaN;
        private int _swingHiIdx = -1;
        private double _swingLo = double.NaN;
        private int _swingLoIdx = -1;

        private double _curHigh = double.NaN;
        private double _curLow = double.NaN;
        private int _curLeftIdx = -1;
        private double _curPosPct = 50.0;

        private int _lastProcessedClosedBar = -1;
        private const string Prefix = "PDMAT_CT_";

        public override void Calculate(int index)
        {
            int minIdx = Math.Max(SwingLength * 2 + 1, LookbackBars + 1);
            if (index < minIdx)
                return;

            int closedIdx = index - 1;

            // Process each closed candle strictly once (zero repainting)
            if (closedIdx > _lastProcessedClosedBar)
            {
                _lastProcessedClosedBar = closedIdx;

                int pivotIdx = closedIdx - SwingLength;
                if (IsSwingHigh(pivotIdx))
                {
                    _swingHi = Bars.HighPrices[pivotIdx];
                    _swingHiIdx = pivotIdx;
                }
                if (IsSwingLow(pivotIdx))
                {
                    _swingLo = Bars.LowPrices[pivotIdx];
                    _swingLoIdx = pivotIdx;
                }

                double rHigh, rLow;
                int leftIdx;

                if (RangeMode == DealingRangeMode.SwingStructure &&
                    !double.IsNaN(_swingHi) && !double.IsNaN(_swingLo) && _swingHi > _swingLo)
                {
                    rHigh = _swingHi;
                    rLow = _swingLo;
                    leftIdx = Math.Min(_swingHiIdx, _swingLoIdx);
                }
                else
                {
                    int fromIdx = Math.Max(0, closedIdx - LookbackBars + 1);
                    rHigh = Bars.HighPrices[fromIdx];
                    rLow = Bars.LowPrices[fromIdx];
                    for (int k = fromIdx + 1; k <= closedIdx; k++)
                    {
                        if (Bars.HighPrices[k] > rHigh) rHigh = Bars.HighPrices[k];
                        if (Bars.LowPrices[k]  < rLow)  rLow  = Bars.LowPrices[k];
                    }
                    leftIdx = fromIdx;
                }

                double rng = rHigh - rLow;
                if (rng > 0.0)
                {
                    double eq = rLow + rng * 0.5;
                    double pct = ((Bars.ClosePrices[closedIdx] - rLow) / rng) * 100.0;

                    RangeHighSeries[closedIdx]   = rHigh;
                    EquilibriumSeries[closedIdx] = eq;
                    RangeLowSeries[closedIdx]    = rLow;
                    PositionPctSeries[closedIdx] = pct;

                    _curHigh = rHigh;
                    _curLow = rLow;
                    _curLeftIdx = leftIdx;
                    _curPosPct = pct;
                }
            }

            if (IsLastBar && !double.IsNaN(_curHigh) && !double.IsNaN(_curLow) && _curHigh > _curLow)
                RenderMatrix(index + ExtendBars);
        }

        private bool IsSwingHigh(int pivotIdx)
        {
            double val = Bars.HighPrices[pivotIdx];
            for (int k = 1; k <= SwingLength; k++)
            {
                if (val < Bars.HighPrices[pivotIdx - k])  return false;
                if (val <= Bars.HighPrices[pivotIdx + k]) return false;
            }
            return true;
        }

        private bool IsSwingLow(int pivotIdx)
        {
            double val = Bars.LowPrices[pivotIdx];
            for (int k = 1; k <= SwingLength; k++)
            {
                if (val > Bars.LowPrices[pivotIdx - k])  return false;
                if (val >= Bars.LowPrices[pivotIdx + k]) return false;
            }
            return true;
        }

        private void RenderMatrix(int rightIdx)
        {
            double rng        = _curHigh - _curLow;
            double eq         = _curLow + rng * 0.500;
            double bearOteHi  = _curLow + rng * 0.790;
            double bearOteMid = _curLow + rng * 0.705;
            double bearOteLo  = _curLow + rng * 0.620;
            double bullOteHi  = _curLow + rng * 0.380;
            double bullOteMid = _curLow + rng * 0.295;
            double bullOteLo  = _curLow + rng * 0.210;

            var prem = Chart.DrawRectangle(Prefix + "PREM", _curLeftIdx, _curHigh, rightIdx, eq, PremiumColor);
            prem.IsFilled = true;

            var disc = Chart.DrawRectangle(Prefix + "DISC", _curLeftIdx, eq, rightIdx, _curLow, DiscountColor);
            disc.IsFilled = true;

            Chart.DrawTrendLine(Prefix + "LN_HI", _curLeftIdx, _curHigh, rightIdx, _curHigh, BoundaryColor, 1, LineStyle.Solid);
            Chart.DrawTrendLine(Prefix + "LN_EQ", _curLeftIdx, eq,       rightIdx, eq,       EqColor,       1, LineStyle.Lines);
            Chart.DrawTrendLine(Prefix + "LN_LO", _curLeftIdx, _curLow,  rightIdx, _curLow,  BoundaryColor, 1, LineStyle.Solid);

            if (ShowOte)
            {
                var oteBear = Chart.DrawRectangle(Prefix + "OTE_BEAR", _curLeftIdx, bearOteHi, rightIdx, bearOteLo, BearOteColor);
                oteBear.IsFilled = true;

                var oteBull = Chart.DrawRectangle(Prefix + "OTE_BULL", _curLeftIdx, bullOteHi, rightIdx, bullOteLo, BullOteColor);
                oteBull.IsFilled = true;

                Chart.DrawTrendLine(Prefix + "LN_OTE_BEAR", _curLeftIdx, bearOteMid, rightIdx, bearOteMid, OteLineColor, 1, LineStyle.Dots);
                Chart.DrawTrendLine(Prefix + "LN_OTE_BULL", _curLeftIdx, bullOteMid, rightIdx, bullOteMid, OteLineColor, 1, LineStyle.Dots);
            }
            else
            {
                Chart.RemoveObject(Prefix + "OTE_BEAR");
                Chart.RemoveObject(Prefix + "OTE_BULL");
                Chart.RemoveObject(Prefix + "LN_OTE_BEAR");
                Chart.RemoveObject(Prefix + "LN_OTE_BULL");
            }

            if (ShowLabels)
            {
                DrawTag("TAG_HI", rightIdx, _curHigh, "100% High (" + _curHigh.ToString("F" + Symbol.Digits) + ")", BoundaryColor);
                DrawTag("TAG_EQ", rightIdx, eq,       "50% EQ ("    + eq.ToString("F" + Symbol.Digits)       + ")", EqColor);
                DrawTag("TAG_LO", rightIdx, _curLow,  "0% Low ("    + _curLow.ToString("F" + Symbol.Digits)  + ")", BoundaryColor);

                if (ShowOte)
                {
                    DrawTag("TAG_OTE_BEAR", rightIdx, bearOteMid, "70.5% OTE", OteLineColor);
                    DrawTag("TAG_OTE_BULL", rightIdx, bullOteMid, "29.5% OTE", OteLineColor);
                }
            }

            if (ShowHud)
            {
                string zoneStr = _curPosPct >= 62.0 ? "BEAR OTE / DEEP PREMIUM" :
                                 _curPosPct >  52.0 ? "PREMIUM" :
                                 _curPosPct >= 48.0 ? "EQUILIBRIUM" :
                                 _curPosPct >  38.0 ? "DISCOUNT" : "BULL OTE / DEEP DISCOUNT";

                Color hudCol = _curPosPct > 52.0 ? Color.Tomato : (_curPosPct < 48.0 ? Color.MediumSpringGreen : Color.Silver);
                Chart.DrawStaticText(Prefix + "HUD", string.Format("PD Matrix: {0} ({1:F1}%)", zoneStr, _curPosPct), VerticalAlignment.Top, HorizontalAlignment.Right, hudCol);
            }
        }

        private void DrawTag(string suffix, int xIdx, double price, string text, Color col)
        {
            var txt = Chart.DrawText(Prefix + suffix, " " + text, xIdx, price, col);
            txt.HorizontalAlignment = HorizontalAlignment.Left;
            txt.VerticalAlignment = VerticalAlignment.Center;
            txt.FontSize = 9;
        }
    }
}
