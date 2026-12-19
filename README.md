# Premium / Discount Matrix & OTE Pro — Multi-Platform Indicator

A clean, **zero-repainting** Dealing Range & **Premium / Discount Matrix** indicator with **50% Equilibrium (EQ)**, **Optimal Trade Entry (OTE)** bands, and an on-chart zone HUD implemented with identical logic across **TradingView (Pine Script v6)**, **MetaTrader 5 (MQL5)**, **MetaTrader 4 (MQL4)**, and **cTrader (C#)**.

Designed to prevent buying in expensive Premium or selling in cheap Discount on Forex majors (EURUSD, GBPUSD), Metals (XAUUSD, XAGUSD), and Indices.

![Premium Discount Matrix Pro Preview](screenshots/pd_matrix_overview.png)

> **Dealing Range Presets, BOS + FVG + PD Confluence & Support:**
> For EURUSD / XAUUSD range mode benchmarks, combining Premium/Discount with BOS & Fair Value Gaps, EA filter templates, and community Q&A, join the **[Forex Scalping Premium Discount Matrix discussion](https://forex-scalping.com/viewtopic.php?t=20117)**.

---

## Core Logic & Features

- **Zero Repainting:** Dealing Range boundaries and buffer outputs are calculated strictly on confirmed closed candles.
- **2 Dealing Range Modes:**
  1. `Swing Structure` *(Default)* — anchors the matrix to the latest confirmed fractal Swing High and Swing Low (`SwingLength` bars left & right), with automatic lookback fallback if swings invert.
  2. `Rolling Lookback` — tracks the highest high and lowest low across the last `N` closed bars (ideal for session or intraday range scalping).
- **Complete Institutional Matrix Levels:**
  - **Premium Zone (`50% – 100%`)** — shaded upper half (favorable for short setups).
  - **Bearish OTE Band (`62% – 79%`)** with exact **`70.5%`** sweet-spot line.
  - **Equilibrium (`50% EQ`)** — fair value midpoint.
  - **Bullish OTE Band (`21% – 38%`)** with exact **`29.5%`** sweet-spot line.
  - **Discount Zone (`0% – 50%`)** — shaded lower half (favorable for long setups).
- **Live Zone Status HUD:** Compact corner readout displaying the active zone (`DEEP PREMIUM`, `PREMIUM`, `EQUILIBRIUM`, `DISCOUNT`, `DEEP DISCOUNT`) and exact percentage position (`0% – 100%`).
- **EA / cBot Ready:** MT4, MT5, and cTrader versions expose 4 data buffers (`RangeHigh`, `Equilibrium`, `RangeLow`, `PositionPct`) so any Expert Advisor can filter trades by price location in one line of code.

---

## Platform Matrix

| Platform | File | Version / API | Data Buffers (`iCustom` / cBot) | Alerts |
| :--- | :--- | :--- | :---: | :---: |
| **TradingView** | `tradingview/PremiumDiscountMatrix_Pro.pine` | Pine Script v6 | N/A | Built-in |
| **MetaTrader 5** | `mt5/PremiumDiscountMatrix_Pro.mq5` | MQL5 | 4 buffers (`DRAW_NONE`) | Optional |
| **MetaTrader 4** | `mt4/PremiumDiscountMatrix_Pro.mq4` | MQL4 (`#property strict`) | 4 buffers (`DRAW_NONE`) | Optional |
| **cTrader** | `ctrader/PremiumDiscountMatrixPro.cs` | cAlgo / .NET 6 | 4 `IndicatorDataSeries` | N/A |

---

## Installation

### TradingView (Pine Script v6)
1. Open [TradingView](https://www.tradingview.com/) and launch **Pine Editor**.
2. Copy the code from `tradingview/PremiumDiscountMatrix_Pro.pine` and click **Add to chart**.

### MetaTrader 5 / MetaTrader 4
1. Open `File → Open Data Folder` in your terminal.
2. Copy `PremiumDiscountMatrix_Pro.mq5` into `MQL5/Indicators/` (or `PremiumDiscountMatrix_Pro.mq4` into `MQL4/Indicators/`).
3. Compile in MetaEditor (`F7`) and attach to any chart.

### cTrader
1. Open **Automate → Indicators → New**.
2. Paste `ctrader/PremiumDiscountMatrixPro.cs`, click **Build** (`Ctrl+B`), and add to your chart.

---

## Key Parameters

| Parameter | Default | Description |
| :--- | :--- | :--- |
| `Range Mode` | `Swing Structure` | Switches between confirmed fractal swings and a rolling `N`-bar range. |
| `Swing Length` | `10` | Left & right bars required to confirm Dealing Range swing pivots. |
| `Lookback Bars` | `60` | Window size used in `Rolling Lookback` mode (and as fallback). |
| `Show OTE Zones` | `true` | Displays `62%–79%` (70.5%) and `21%–38%` (29.5%) Optimal Trade Entry zones. |
| `Show Labels` | `true` | Plots level tags (`100%`, `70.5%`, `50% EQ`, `29.5%`, `0%`) on the right edge. |
| `Show Status HUD` | `true` | Displays current zone and exact `%` position in the top-right corner. |

---

## Related Open-Source Tools (Complete SMC Suite)
- [Break of Structure (BOS) & CHoCH Pro — MT4 / MT5 / cTrader / Pine Script](https://github.com/tucekpav-cloud/break-of-structure-bos-choch-indicator-mt4-mt5-ctrader-pinescript)
- [Fair Value Gap (FVG) Pro — MT4 / MT5 / cTrader / Pine Script](https://github.com/tucekpav-cloud/fair-value-gap-fvg-indicator-mt4-mt5-ctrader-pinescript)
- [EURUSD Frankfurt Fix Strategy](https://github.com/tucekpav-cloud/eurusd-frankfurt-fix-strategy)
- [XAUUSD / XAGUSD Correlation SMT (Pine Script)](https://github.com/tucekpav-cloud/xauusd-xagusd-correlation-smt-pinescript)

---

## License
MIT License — free for personal and commercial use.
