//+------------------------------------------------------------------+
//|                                   PremiumDiscountMatrix_Pro.mq5  |
//|              Zero-Repainting Dealing Range, EQ & OTE Matrix      |
//|                                   https://forex-scalping.com     |
//+------------------------------------------------------------------+
#property copyright "Forex-Scalping.com"
#property link      "https://forex-scalping.com"
#property version   "1.00"
#property indicator_chart_window
#property indicator_buffers 4
#property indicator_plots   4

#property indicator_label1  "Dealing Range High (100%)"
#property indicator_type1   DRAW_NONE
#property indicator_label2  "Equilibrium (50% EQ)"
#property indicator_type2   DRAW_NONE
#property indicator_label3  "Dealing Range Low (0%)"
#property indicator_type3   DRAW_NONE
#property indicator_label4  "Price Position (%)"
#property indicator_type4   DRAW_NONE

enum ENUM_RANGE_MODE
{
   RANGE_SWING    = 0, // Swing Structure (Fractal Pivots)
   RANGE_LOOKBACK = 1  // Rolling Lookback Bars
};

//--- Inputs
input ENUM_RANGE_MODE InpRangeMode     = RANGE_SWING;    // Dealing Range Mode
input int             InpSwingLen      = 10;             // Swing Length (Left & Right Bars)
input int             InpLookbackBars  = 60;             // Rolling Lookback Bars (also fallback)
input int             InpMaxScanBars   = 600;            // Max Bars to Process
input int             InpExtendBars    = 12;             // Right Extension (Bars)
input bool            InpShowOte       = true;           // Show OTE Zones (62-79% / 21-38%)
input bool            InpShowLabels    = true;           // Show Right-Edge Price Labels
input bool            InpShowHud       = true;           // Show Top-Right Status HUD
input color           InpPremColor     = C'54,26,28';    // Premium Zone Fill
input color           InpDiscColor     = C'20,52,46';    // Discount Zone Fill
input color           InpOteBearColor  = C'84,32,36';    // Bearish OTE Fill (62-79%)
input color           InpOteBullColor  = C'26,78,68';    // Bullish OTE Fill (21-38%)
input color           InpBoundColor    = clrSilver;      // High / Low Boundary Color
input color           InpEqColor       = clrWhite;       // 50% Equilibrium Line Color
input color           InpOteLineColor  = clrGold;        // 70.5% / 29.5% OTE Line Color
input bool            InpEnableAlerts  = false;          // Enable OTE Entry Alerts

//--- Indicator Buffers (for EA iCustom access)
double RangeHighBuf[];
double EqBuf[];
double RangeLowBuf[];
double PosPctBuf[];

double   g_swingHi      = 0.0;
datetime g_swingHiTime  = 0;
double   g_swingLo      = 0.0;
datetime g_swingLoTime  = 0;

double   g_curHigh      = 0.0;
double   g_curLow       = 0.0;
datetime g_curLeftTime  = 0;
double   g_curPosPct    = 50.0;
double   g_prevPosPct   = 50.0;

datetime g_lastBarTime  = 0;
string   g_prefix       = "PDMAT_";

//+------------------------------------------------------------------+
int OnInit()
{
   SetIndexBuffer(0, RangeHighBuf, INDICATOR_DATA);
   SetIndexBuffer(1, EqBuf,        INDICATOR_DATA);
   SetIndexBuffer(2, RangeLowBuf,  INDICATOR_DATA);
   SetIndexBuffer(3, PosPctBuf,    INDICATOR_DATA);

   PlotIndexSetDouble(0, PLOT_EMPTY_VALUE, EMPTY_VALUE);
   PlotIndexSetDouble(1, PLOT_EMPTY_VALUE, EMPTY_VALUE);
   PlotIndexSetDouble(2, PLOT_EMPTY_VALUE, EMPTY_VALUE);
   PlotIndexSetDouble(3, PLOT_EMPTY_VALUE, EMPTY_VALUE);

   ResetState();
   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   ObjectsDeleteAll(0, g_prefix);
}

//+------------------------------------------------------------------+
void ResetState()
{
   ObjectsDeleteAll(0, g_prefix);
   g_swingHi     = 0.0;
   g_swingHiTime = 0;
   g_swingLo     = 0.0;
   g_swingLoTime = 0;
   g_curHigh     = 0.0;
   g_curLow      = 0.0;
   g_curLeftTime = 0;
   g_curPosPct   = 50.0;
   g_prevPosPct  = 50.0;
   g_lastBarTime = 0;
}

//+------------------------------------------------------------------+
bool IsSwingHigh(const double &high[], int pivotIdx, int len)
{
   double val = high[pivotIdx];
   for(int k = 1; k <= len; k++)
   {
      if(val < high[pivotIdx - k])  return(false);
      if(val <= high[pivotIdx + k]) return(false);
   }
   return(true);
}

//+------------------------------------------------------------------+
bool IsSwingLow(const double &low[], int pivotIdx, int len)
{
   double val = low[pivotIdx];
   for(int k = 1; k <= len; k++)
   {
      if(val > low[pivotIdx - k])  return(false);
      if(val >= low[pivotIdx + k]) return(false);
   }
   return(true);
}

//+------------------------------------------------------------------+
void DrawRect(string suffix, datetime t1, double p1, datetime t2, double p2, color col)
{
   string name = g_prefix + suffix;
   if(ObjectFind(0, name) < 0)
   {
      ObjectCreate(0, name, OBJ_RECTANGLE, 0, t1, p1, t2, p2);
      ObjectSetInteger(0, name, OBJPROP_FILL, true);
      ObjectSetInteger(0, name, OBJPROP_BACK, true);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
   }
   else
   {
      ObjectSetInteger(0, name, OBJPROP_TIME,  0, t1);
      ObjectSetDouble(0,  name, OBJPROP_PRICE, 0, p1);
      ObjectSetInteger(0, name, OBJPROP_TIME,  1, t2);
      ObjectSetDouble(0,  name, OBJPROP_PRICE, 1, p2);
   }
   ObjectSetInteger(0, name, OBJPROP_COLOR, col);
}

//+------------------------------------------------------------------+
void DrawHLineSeg(string suffix, datetime t1, datetime t2, double price, color col, ENUM_LINE_STYLE style)
{
   string name = g_prefix + suffix;
   if(ObjectFind(0, name) < 0)
   {
      ObjectCreate(0, name, OBJ_TREND, 0, t1, price, t2, price);
      ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT, false);
      ObjectSetInteger(0, name, OBJPROP_STYLE, style);
      ObjectSetInteger(0, name, OBJPROP_WIDTH, 1);
      ObjectSetInteger(0, name, OBJPROP_BACK, false);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
   }
   else
   {
      ObjectSetInteger(0, name, OBJPROP_TIME,  0, t1);
      ObjectSetDouble(0,  name, OBJPROP_PRICE, 0, price);
      ObjectSetInteger(0, name, OBJPROP_TIME,  1, t2);
      ObjectSetDouble(0,  name, OBJPROP_PRICE, 1, price);
   }
   ObjectSetInteger(0, name, OBJPROP_COLOR, col);
}

//+------------------------------------------------------------------+
void DrawPriceTag(string suffix, datetime t, double price, string text, color col)
{
   string name = g_prefix + suffix;
   if(!InpShowLabels)
   {
      ObjectDelete(0, name);
      return;
   }
   if(ObjectFind(0, name) < 0)
   {
      ObjectCreate(0, name, OBJ_TEXT, 0, t, price);
      ObjectSetString(0, name, OBJPROP_FONT, "Segoe UI");
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE, 8);
      ObjectSetInteger(0, name, OBJPROP_ANCHOR, ANCHOR_LEFT);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
   }
   else
   {
      ObjectSetInteger(0, name, OBJPROP_TIME,  0, t);
      ObjectSetDouble(0,  name, OBJPROP_PRICE, 0, price);
   }
   ObjectSetString(0, name, OBJPROP_TEXT, " " + text);
   ObjectSetInteger(0, name, OBJPROP_COLOR, col);
}

//+------------------------------------------------------------------+
void UpdateHud(double posPct)
{
   string name = g_prefix + "HUD";
   if(!InpShowHud)
   {
      ObjectDelete(0, name);
      return;
   }

   string zoneStr = (posPct >= 62.0) ? "BEAR OTE / DEEP PREMIUM" :
                    (posPct >  52.0) ? "PREMIUM" :
                    (posPct >= 48.0) ? "EQUILIBRIUM" :
                    (posPct >  38.0) ? "DISCOUNT" : "BULL OTE / DEEP DISCOUNT";

   color col = (posPct > 52.0) ? clrTomato : (posPct < 48.0 ? clrMediumSpringGreen : clrSilver);
   string text = StringFormat("PD Matrix: %s (%.1f%%)", zoneStr, posPct);

   if(ObjectFind(0, name) < 0)
   {
      ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_RIGHT_UPPER);
      ObjectSetInteger(0, name, OBJPROP_ANCHOR, ANCHOR_RIGHT_UPPER);
      ObjectSetInteger(0, name, OBJPROP_XDISTANCE, 16);
      ObjectSetInteger(0, name, OBJPROP_YDISTANCE, 16);
      ObjectSetString(0,  name, OBJPROP_FONT, "Segoe UI Bold");
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE, 9);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
   }
   ObjectSetString(0,  name, OBJPROP_TEXT, text);
   ObjectSetInteger(0, name, OBJPROP_COLOR, col);
}

//+------------------------------------------------------------------+
void RenderMatrix(datetime rightTime)
{
   if(g_curHigh <= g_curLow || g_curLeftTime == 0)
      return;

   double rng        = g_curHigh - g_curLow;
   double eq         = g_curLow + rng * 0.500;
   double bearOteHi  = g_curLow + rng * 0.790;
   double bearOteMid = g_curLow + rng * 0.705;
   double bearOteLo  = g_curLow + rng * 0.620;
   double bullOteHi  = g_curLow + rng * 0.380;
   double bullOteMid = g_curLow + rng * 0.295;
   double bullOteLo  = g_curLow + rng * 0.210;

   DrawRect("BOX_PREM", g_curLeftTime, g_curHigh, rightTime, eq,       InpPremColor);
   DrawRect("BOX_DISC", g_curLeftTime, eq,        rightTime, g_curLow, InpDiscColor);

   if(InpShowOte)
   {
      DrawRect("BOX_OTE_BEAR", g_curLeftTime, bearOteHi, rightTime, bearOteLo, InpOteBearColor);
      DrawRect("BOX_OTE_BULL", g_curLeftTime, bullOteHi, rightTime, bullOteLo, InpOteBullColor);
      DrawHLineSeg("LN_OTE_BEAR", g_curLeftTime, rightTime, bearOteMid, InpOteLineColor, STYLE_DOT);
      DrawHLineSeg("LN_OTE_BULL", g_curLeftTime, rightTime, bullOteMid, InpOteLineColor, STYLE_DOT);
      DrawPriceTag("TAG_OTE_BEAR", rightTime, bearOteMid, "70.5% OTE", InpOteLineColor);
      DrawPriceTag("TAG_OTE_BULL", rightTime, bullOteMid, "29.5% OTE", InpOteLineColor);
   }
   else
   {
      ObjectDelete(0, g_prefix + "BOX_OTE_BEAR");
      ObjectDelete(0, g_prefix + "BOX_OTE_BULL");
      ObjectDelete(0, g_prefix + "LN_OTE_BEAR");
      ObjectDelete(0, g_prefix + "LN_OTE_BULL");
      ObjectDelete(0, g_prefix + "TAG_OTE_BEAR");
      ObjectDelete(0, g_prefix + "TAG_OTE_BULL");
   }

   DrawHLineSeg("LN_HI", g_curLeftTime, rightTime, g_curHigh, InpBoundColor, STYLE_SOLID);
   DrawHLineSeg("LN_EQ", g_curLeftTime, rightTime, eq,        InpEqColor,    STYLE_DASH);
   DrawHLineSeg("LN_LO", g_curLeftTime, rightTime, g_curLow,  InpBoundColor, STYLE_SOLID);

   DrawPriceTag("TAG_HI", rightTime, g_curHigh, "100% High (" + DoubleToString(g_curHigh, _Digits) + ")", InpBoundColor);
   DrawPriceTag("TAG_EQ", rightTime, eq,        "50% EQ ("    + DoubleToString(eq, _Digits)        + ")", InpEqColor);
   DrawPriceTag("TAG_LO", rightTime, g_curLow,  "0% Low ("    + DoubleToString(g_curLow, _Digits)  + ")", InpBoundColor);

   UpdateHud(g_curPosPct);
}

//+------------------------------------------------------------------+
int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const long &tick_volume[],
                const long &volume[],
                const int &spread[])
{
   int minBars = MathMax(InpSwingLen * 2 + 2, InpLookbackBars + 2);
   if(rates_total < minBars)
      return(0);

   bool isFullScan = (prev_calculated == 0);
   bool isNewBar   = (time[rates_total - 1] != g_lastBarTime);

   if(!isFullScan && !isNewBar)
      return(rates_total);

   int startIdx;
   if(isFullScan)
   {
      ResetState();
      ArrayInitialize(RangeHighBuf, EMPTY_VALUE);
      ArrayInitialize(EqBuf,        EMPTY_VALUE);
      ArrayInitialize(RangeLowBuf,  EMPTY_VALUE);
      ArrayInitialize(PosPctBuf,    EMPTY_VALUE);

      startIdx = MathMax(InpSwingLen * 2, rates_total - InpMaxScanBars);
   }
   else
   {
      startIdx = MathMax(InpSwingLen * 2, prev_calculated - 1);
      RangeHighBuf[rates_total - 1] = EMPTY_VALUE;
      EqBuf[rates_total - 1]        = EMPTY_VALUE;
      RangeLowBuf[rates_total - 1]  = EMPTY_VALUE;
      PosPctBuf[rates_total - 1]    = EMPTY_VALUE;
   }

   int lastClosed = rates_total - 2;

   for(int i = startIdx; i <= lastClosed; i++)
   {
      // 1. Update confirmed fractal swings at i - InpSwingLen
      int pivotIdx = i - InpSwingLen;
      if(IsSwingHigh(high, pivotIdx, InpSwingLen))
      {
         g_swingHi     = high[pivotIdx];
         g_swingHiTime = time[pivotIdx];
      }
      if(IsSwingLow(low, pivotIdx, InpSwingLen))
      {
         g_swingLo     = low[pivotIdx];
         g_swingLoTime = time[pivotIdx];
      }

      // 2. Determine active Dealing Range
      double rHigh = 0.0, rLow = 0.0;
      datetime leftT = 0;

      if(InpRangeMode == RANGE_SWING && g_swingHiTime > 0 && g_swingLoTime > 0 && g_swingHi > g_swingLo)
      {
         rHigh = g_swingHi;
         rLow  = g_swingLo;
         leftT = MathMin(g_swingHiTime, g_swingLoTime);
      }
      else
      {
         int fromIdx = MathMax(0, i - InpLookbackBars + 1);
         rHigh = high[fromIdx];
         rLow  = low[fromIdx];
         for(int k = fromIdx + 1; k <= i; k++)
         {
            if(high[k] > rHigh) rHigh = high[k];
            if(low[k]  < rLow)  rLow  = low[k];
         }
         leftT = time[fromIdx];
      }

      double rng = rHigh - rLow;
      if(rng > 0.0)
      {
         double eq  = rLow + rng * 0.5;
         double pct = ((close[i] - rLow) / rng) * 100.0;

         RangeHighBuf[i] = rHigh;
         EqBuf[i]        = eq;
         RangeLowBuf[i]  = rLow;
         PosPctBuf[i]    = pct;

         g_prevPosPct  = g_curPosPct;
         g_curHigh     = rHigh;
         g_curLow      = rLow;
         g_curLeftTime = leftT;
         g_curPosPct   = pct;

         if(!isFullScan && InpEnableAlerts && i == lastClosed)
         {
            if(g_curPosPct >= 62.0 && g_prevPosPct < 62.0)
               Alert(_Symbol, " ", EnumToString(_Period), " — Entered Bearish OTE / Deep Premium (", DoubleToString(g_curPosPct, 1), "%)");
            else if(g_curPosPct <= 38.0 && g_prevPosPct > 38.0)
               Alert(_Symbol, " ", EnumToString(_Period), " — Entered Bullish OTE / Deep Discount (", DoubleToString(g_curPosPct, 1), "%)");
         }
      }
   }

   datetime rightTime = time[rates_total - 1] + (datetime)(PeriodSeconds(_Period) * InpExtendBars);
   RenderMatrix(rightTime);

   g_lastBarTime = time[rates_total - 1];
   return(rates_total);
}
//+------------------------------------------------------------------+
