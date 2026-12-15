#property strict
#property copyright "stayTRU"
#property link      ""
#property version   "2.11"
#property description "stayTRU Swing Trend EA v2.11: Daily trend + H4 pullback continuation, risk-% sizing, ATR chandelier trailing, portfolio exposure limits. Majors + JPY crosses."

input bool   UseSessionFilter           = false;  // swing: off so live entries match the backtests (MaxSpreadPips still guards rollover)
input bool   TesterIgnoreSessionFilter  = true;
input int    StartHour                  = 9;      // SAST (South Africa, UTC+2). 09:00 = London open (UK summer; 10:00 in UK winter)
input int    EndHour                    = 22;     // SAST. 22:00 = mid New York session, stops before the 23:00-01:00 rollover spread spike
input bool   AutoDetectSASTOffset       = true;   // live: SAST = GMT+2 from the PC clock, so broker DST changes need no manual edits
input int    ServerToSASTOffsetHours    = 0;      // used only when AutoDetectSASTOffset = false (and in the tester)
input int    SwingLookback              = 3;
input int    TrendSwingCount            = 2;
input bool   UseStrictDailyTrendSequence = false;
input bool   UseRecentDailyBreakBias    = true;
input int    DailyBreakLookbackBars     = 8;
input bool   UseDailyCandleBiasFallback = true;
input int    DailyCandleBiasLookbackBars = 6;
input int    DailyCandleBiasMinDirectionalCloses = 3;
input double DailyCandleBiasMinBreakPips = 5.0;
input bool   H4RequireConfirmedPullbackSwing = false;
input bool   TesterRelaxH4PullbackConfirmation = true;
input bool   H4RequireTrendRejectionCandle = true;
input bool   H4RejectionMustBreakPreviousCandle = false;
input int    H4RejectionLookbackBars   = 5;
input double H4RejectionBreakBufferPips = 1.0;
input bool   UseH4ContinuationPressureFallback = true;
input int    H4ContinuationLookbackBars = 3;
input double H4ContinuationMinBodyRatio = 0.45;
input double H4MinPullbackPips          = 8.0;
input bool   UseH1StructureFilterForFastSymbols = false;
input bool   UseM15EntryForSlowSymbols  = false;
input int    EntrySwingLookback         = 2;
input int    EntryMaxBarsAfterPullbackSwing = 18;
input double EntryMinSwingImprovementPips = 1.0;
input double EntryBreakBufferPips       = 0.5;
input double EntryMaxCloseBeyondTriggerPips = 6.0;
input bool   EntryRequireBreakCandleDirection = true;
input bool   EntryRequireRetestAfterBreak = true;
input bool   EntryAllowStrongBreakWithoutRetest = true;
input double EntryStrongBreakBodyRatio = 0.60;
input int    EntryRetestExpiryBars      = 12;
input double EntryRetestTolerancePips   = 2.0;
input bool   UseEntryContinuationFallback = true;
input int    EntryContinuationLookbackBars = 4;
input int    EntryContinuationMinAlignedCandles = 2;
input double EntryContinuationMinProgressPips = 3.0;
input double EntryContinuationMaxPullbackPips = 18.0;
input bool   UseEntryRejectionFallback  = true;
input int    EntryRejectionLookbackBars = 3;
input double EntryRejectionMinWickRatio = 0.35;
input double EntryRejectionMinBodyRatio = 0.20;
input double EntryRejectionCloseStrength = 0.65;
input bool   EntryRejectionRequireSweep = true;
input double MaxSpreadPips              = 3.0;    // USD pairs (USDJPY, USDCHF, USDCAD, AUDUSD)
input double MaxSpreadPipsCrosses       = 5.0;    // JPY crosses (EURJPY, GBPJPY, AUDJPY, NZDJPY, CHFJPY) quote wider
input bool   TesterUseSpreadOverride    = true;
input double TesterMaxSpreadPips        = 5.0;
input double StopBufferPips             = 5.0;
input bool   UseH4PullbackStopReference = true;
input bool   PreferEntrySwingStop        = true;
input bool   UseMaxRiskDistanceFilter   = true;
input double MaxRiskPips                = 0.0;
input double MinRewardRisk              = 2.5;
input bool   UseStructuralTakeProfit    = true;
input double StructuralTargetBufferPips = 2.0;
input bool   RequireH4PremiumDiscountEntry = true;
input double BuyMaxH4RangePosition      = 0.45;
input double SellMinH4RangePosition     = 0.55;
input bool   AvoidRepeatH4PullbackTrades = true;
input bool   EnableTradeExecution       = true;   // places real orders on the account the EA is attached to
input bool   TesterEnableTradeExecution = true;
input double FixedLotSize               = 0.10;
input double SlippagePips               = 2.0;
input int    MagicNumber                = 27052026;
input bool   AllowOnlyOneOpenTradePerSymbol = true;
input string TradeComment               = "stayTRU SWING";
input bool   UseBreakEvenStopManagement = true;
input double BreakEvenAfterR            = 1.0;
input double BreakEvenBufferPips        = 0.5;
input bool   UseProfitLockStopManagement = false;  // swing: chandelier trail replaces fixed profit lock
input double ProfitLockAfterR           = 1.6;
input double ProfitLockR                = 0.35;
input bool   UseTimeBasedExit           = true;   // swing: closes trades still below TimeExitMinProfitR after MaxDaysInTrade
input double TimeExitMinProfitR         = 0.20;
input bool   EnablePopupAlert           = true;
input bool   EnablePushNotification     = true;
input bool   EnableEmailAlert           = false;
input bool   EnableSoundAlert           = true;
input string SoundFile                  = "alert.wav";
input bool   ScanOnlyCurrentChartSymbol = true;
input bool   TesterScanOnlyCurrentSymbol = true;
input string SymbolsToScan              = "USDJPY,USDCHF,USDCAD,AUDUSD,EURJPY,GBPJPY,AUDJPY,NZDJPY,CHFJPY";  // the 9 tested pairs (EURUSD/GBPUSD excluded)
input bool   ApplyCleanChartTheme       = true;
input color  BullishCandleColor         = clrLime;
input color  BearishCandleColor         = clrRed;
input color  ChartBackgroundColor       = clrBlack;
input color  ChartForegroundColor       = clrWhite;

input string _swing0                     = "===== v2.00 Swing settings =====";
input ENUM_TIMEFRAMES SwingEntryTimeframe = PERIOD_H4;  // PERIOD_CURRENT = legacy (M15 fast / H1 slow symbols)
input bool   UseDailyEMARegime          = true;   // D1 close beyond fast EMA, fast beyond slow, fast EMA sloping with trend
input int    RegimeFastEMA              = 50;
input int    RegimeSlowEMA              = 200;
input int    RegimeSlopeBars            = 5;
input bool   UseMomentumFilter          = false;  // OFF: hurt results on 8 of 11 pairs (2019-2026 test). time-series momentum: D1 return over lookback must point with the trade
input int    MomentumLookbackDays       = 126;    // ~6 months of Daily bars
input int    MomentumATRPeriod          = 20;
input double MomentumMinScore           = 0.5;    // return / (ATR(D1) * sqrt(lookback)); 0 = sign only
input double RiskPercent                = 0.75;   // % balance risked per trade; 0 = use FixedLotSize
input int    StopATRPeriod              = 14;
input double MinStopATRMult             = 1.0;    // stop is widened to at least x * ATR(H4)
input double MaxStopATRMult             = 3.0;    // setup rejected if structural stop is wider than x * ATR(H4)
input bool   PlaceTakeProfit            = false;  // false = no fixed TP; exits via trailing stop (let winners run)
input bool   UseChandelierTrail         = true;
input ENUM_TIMEFRAMES TrailTimeframe    = PERIOD_H4;
input double TrailStartR                = 1.0;    // trailing activates once trade reaches this R
input double ChandelierATRMult          = 3.0;    // stop = highest high since entry - x * ATR (sells mirrored)
input double TrailStepPips              = 5.0;    // minimum stop improvement per modify
input bool   UsePartialClose            = false;
input double PartialCloseR              = 2.0;
input double PartialClosePercent        = 33.0;
input int    MaxDaysInTrade             = 15;
input int    MaxOpenTradesTotal         = 4;      // across all symbols (live multi-symbol scanning)
input int    MaxSameCurrencyExposure    = 2;      // e.g. max 2 positions that are short USD
input bool   VerboseScannerLog          = false;  // true = print every scanner stage (slow in tester)
input bool   PrintFilterDiagnostics     = true;   // rejection counts printed when the EA stops / test ends

string EA_NAME = "stayTRU Swing Trend EA";

struct TrendInfo
{
   int direction;
   string description;
   double latestHigh;
   double previousHigh;
   double latestLow;
   double previousLow;
   int latestHighShift;
   int latestLowShift;
};

struct PullbackInfo
{
   bool valid;
   string reason;
   double swingHigh;
   double swingLow;
   double protectedLevel;
   int swingHighShift;
   int swingLowShift;
};

struct LevelInfo
{
   bool valid;
   string reason;
   double triggerLevel;
   double marketPrice;
   double entry;
   double stopLoss;
   double takeProfit;
   double risk;
   double reward;
   double rewardRisk;
};

string   g_symbols[];
datetime g_lastBuyAlertTimes[];
datetime g_lastSellAlertTimes[];
datetime g_lastScannedCandleTimes[];
bool     g_pendingBuyRetest[];
bool     g_pendingSellRetest[];
double   g_pendingBuyTriggerLevels[];
double   g_pendingSellTriggerLevels[];
double   g_pendingBuyStopReferences[];
double   g_pendingSellStopReferences[];
datetime g_pendingBuyBreakTimes[];
datetime g_pendingSellBreakTimes[];
string   g_lastBuySetupKeys[];
string   g_lastSellSetupKeys[];
string   g_diagKeys[];
int      g_diagCounts[];

// Initializes the symbol list and alert state.
int OnInit()
{
   if(IsTesting())
      GlobalVariablesDeleteAll(GvPrefix());   // tester reuses ticket numbers between runs
   LoadSymbolsToScan();
   ApplyChartTheme();
   Print(EA_NAME, " v2.11 (swing) initialized. Scanner mode. Symbols loaded: ", ArraySize(g_symbols), " | Trade execution: ", ShouldExecuteTrades() ? "enabled" : "disabled");
   if(IsTesting() && UseSessionFilter && TesterIgnoreSessionFilter)
      Print(EA_NAME, " | Strategy Tester mode: session filter bypassed because TesterIgnoreSessionFilter=true.");
   return(INIT_SUCCEEDED);
}

// Cleans up only EA-owned chart objects.
void OnDeinit(const int reason)
{
   if(PrintFilterDiagnostics)
      PrintDiagnostics();
   Print(EA_NAME, " deinitialized. Reason: ", reason);
}

// Applies a clean candlestick chart theme for live charts and visual tester.
void ApplyChartTheme()
{
   if(!ApplyCleanChartTheme)
      return;

   ChartSetInteger(0, CHART_MODE, CHART_CANDLES);
   ChartSetInteger(0, CHART_SHOW_GRID, false);
   ChartSetInteger(0, CHART_COLOR_BACKGROUND, ChartBackgroundColor);
   ChartSetInteger(0, CHART_COLOR_FOREGROUND, ChartForegroundColor);
   ChartSetInteger(0, CHART_COLOR_GRID, ChartBackgroundColor);
   ChartSetInteger(0, CHART_COLOR_CHART_UP, BullishCandleColor);
   ChartSetInteger(0, CHART_COLOR_CHART_DOWN, BearishCandleColor);
   ChartSetInteger(0, CHART_COLOR_CANDLE_BULL, BullishCandleColor);
   ChartSetInteger(0, CHART_COLOR_CANDLE_BEAR, BearishCandleColor);
   ChartSetInteger(0, CHART_COLOR_CHART_LINE, BullishCandleColor);
   ChartSetInteger(0, CHART_COLOR_BID, ChartForegroundColor);
   ChartSetInteger(0, CHART_COLOR_ASK, clrTomato);
   ChartRedraw(0);
}

// Scans the active chart symbol or configured symbol list on each tick.
void OnTick()
{
   ManageOpenTrades();

   if(ShouldUseSessionFilter() && !IsWithinTradingSession())
      return;

   if(ShouldScanOnlyCurrentSymbol())
      ScanSymbol(Symbol());
   else
   {
      for(int i = 0; i < ArraySize(g_symbols); i++)
         ScanSymbol(g_symbols[i]);
   }
}

// Keeps the live session filter intact while allowing easier Strategy Tester diagnostics.
bool ShouldUseSessionFilter()
{
   if(!UseSessionFilter)
      return(false);
   if(IsTesting() && TesterIgnoreSessionFilter)
      return(false);
   return(true);
}

// Lets Strategy Tester evaluate active pullbacks instead of requiring delayed H4 swing confirmation.
bool ShouldRequireH4ConfirmedPullbackSwing()
{
   if(IsTesting() && TesterRelaxH4PullbackConfirmation)
      return(false);
   return(H4RequireConfirmedPullbackSwing);
}

// Loads and normalizes symbols from inputs.
void LoadSymbolsToScan()
{
   if(ShouldScanOnlyCurrentSymbol())
   {
      ArrayResize(g_symbols, 1);
      g_symbols[0] = Symbol();
   }
   else
   {
      string parts[];
      ushort comma = StringGetCharacter(",", 0);
      int count = StringSplit(SymbolsToScan, comma, parts);
      ArrayResize(g_symbols, 0);

      for(int i = 0; i < count; i++)
      {
         string item = TrimString(parts[i]);
         if(item == "")
         continue;

         int size = ArraySize(g_symbols);
         ArrayResize(g_symbols, size + 1);
         g_symbols[size] = ResolveBrokerSymbol(item);
      }
   }

   ArrayResize(g_lastBuyAlertTimes, ArraySize(g_symbols));
   ArrayResize(g_lastSellAlertTimes, ArraySize(g_symbols));
   ArrayResize(g_lastScannedCandleTimes, ArraySize(g_symbols));
   ArrayResize(g_pendingBuyRetest, ArraySize(g_symbols));
   ArrayResize(g_pendingSellRetest, ArraySize(g_symbols));
   ArrayResize(g_pendingBuyTriggerLevels, ArraySize(g_symbols));
   ArrayResize(g_pendingSellTriggerLevels, ArraySize(g_symbols));
   ArrayResize(g_pendingBuyStopReferences, ArraySize(g_symbols));
   ArrayResize(g_pendingSellStopReferences, ArraySize(g_symbols));
   ArrayResize(g_pendingBuyBreakTimes, ArraySize(g_symbols));
   ArrayResize(g_pendingSellBreakTimes, ArraySize(g_symbols));
   ArrayResize(g_lastBuySetupKeys, ArraySize(g_symbols));
   ArrayResize(g_lastSellSetupKeys, ArraySize(g_symbols));
   for(int j = 0; j < ArraySize(g_symbols); j++)
   {
      g_lastBuyAlertTimes[j] = 0;
      g_lastSellAlertTimes[j] = 0;
      g_lastScannedCandleTimes[j] = 0;
      g_pendingBuyRetest[j] = false;
      g_pendingSellRetest[j] = false;
      g_pendingBuyTriggerLevels[j] = 0.0;
      g_pendingSellTriggerLevels[j] = 0.0;
      g_pendingBuyStopReferences[j] = 0.0;
      g_pendingSellStopReferences[j] = 0.0;
      g_pendingBuyBreakTimes[j] = 0;
      g_pendingSellBreakTimes[j] = 0;
      g_lastBuySetupKeys[j] = "";
      g_lastSellSetupKeys[j] = "";
   }
}

// Main per-symbol scanner.
void ScanSymbol(string symbol)
{
   symbol = TrimString(symbol);
   if(symbol == "")
      return;

   if(!CanUseSymbol(symbol))
   {
      string resolvedSymbol = ResolveBrokerSymbol(symbol);
      if(resolvedSymbol == "" || !CanUseSymbol(resolvedSymbol))
      {
         LogSetupStatus(symbol, "INIT", "REJECTED", "Symbol could not be selected in Market Watch.");
         return;
      }
      symbol = resolvedSymbol;
   }

   int entryTf = GetEntryTimeframe(symbol);
   datetime entryCandleTime = iTime(symbol, entryTf, 0);
   if(entryCandleTime <= 0)
   {
      LogSetupStatus(symbol, "INIT", "REJECTED", "No entry timeframe data available.");
      return;
   }

   if(!ShouldScanNewCandle(symbol, entryCandleTime))
      return;

   if(!IsSupportedMajorSymbol(symbol))
   {
      LogSetupStatus(symbol, "INIT", "REJECTED", "EA only supports the 7 USD majors plus EURJPY, GBPJPY, AUDJPY, NZDJPY and CHFJPY.");
      return;
   }

   double spread = GetSpreadPips(symbol);
   double allowedSpread = GetAllowedSpreadPips(symbol);
   if(spread > allowedSpread)
   {
      LogSetupStatus(symbol, "SPREAD", "REJECTED", "Spread " + DoubleToString(spread, 1) + " pips exceeds allowed " + DoubleToString(allowedSpread, 1));
      return;
   }

   TrendInfo trend;
   GetDailyTrend(symbol, trend);
   LogSetupStatus(symbol, "DAILY", trend.description, "Entry timeframe: " + TimeframeToString(entryTf) + " | Spread: " + DoubleToString(spread, 1));

   if(trend.direction == 0)
   {
      LogSetupStatus(symbol, "TREND", "REJECTED", "Daily structure is unclear.");
      return;
   }

   string regimeReason = "";
   if(!ValidateDailyEMARegime(symbol, trend.direction, regimeReason))
   {
      LogSetupStatus(symbol, "REGIME", "REJECTED", regimeReason);
      return;
   }

   string momentumReason = "";
   if(!ValidateMomentum(symbol, trend.direction, momentumReason))
   {
      LogSetupStatus(symbol, "MOMENTUM", "REJECTED", momentumReason);
      return;
   }

   if(!ValidateIntermediateStructure(symbol, trend.direction))
      return;

   PullbackInfo pullback;
   ValidateH4Pullback(symbol, trend, pullback);
   LogSetupStatus(symbol, "H4", pullback.valid ? "VALID" : "REJECTED", pullback.reason);

   if(!pullback.valid)
      return;

   if(trend.direction > 0)
      ProcessBuySetup(symbol, entryTf, entryCandleTime, trend, pullback);
   else
      ProcessSellSetup(symbol, entryTf, entryCandleTime, trend, pullback);
}

// Processes a bullish continuation setup.
void ProcessBuySetup(string symbol, int entryTf, datetime candleTime, TrendInfo &trend, PullbackInfo &pullback)
{
   double breakLevel = 0.0;
   double entryStopReference = 0.0;
   string reason = "";

   if(!DetectBullishStructureBreak(symbol, entryTf, breakLevel, entryStopReference, reason))
   {
      LogSetupStatus(symbol, "ENTRY BUY", "REJECTED", reason);
      return;
   }

   LevelInfo levels;
   double marketPrice = GetAlertMarketPrice(symbol, OP_BUY);
   if(!ValidateH4EntryLocation(symbol, OP_BUY, entryStopReference, pullback, reason))
   {
      LogSetupStatus(symbol, "LOCATION BUY", "REJECTED", reason);
      return;
   }
   LogSetupStatus(symbol, "LOCATION BUY", "VALID", reason);

   double stopReference = GetSetupStopReference(symbol, OP_BUY, entryStopReference, pullback);
   LogSetupStatus(symbol, "STOP BUY", "INFO", "Entry swing stop ref: " + DoubleToString(entryStopReference, DigitsForSymbol(symbol)) + " | Final stop ref: " + DoubleToString(stopReference, DigitsForSymbol(symbol)));

   CalculateSuggestedLevels(symbol, OP_BUY, breakLevel, marketPrice, stopReference, pullback.swingHigh, levels);
   if(!levels.valid)
   {
      LogSetupStatus(symbol, "LEVELS BUY", "REJECTED", levels.reason);
      return;
   }

   string setupKey = BuildH4PullbackSetupKey(symbol, OP_BUY, entryTf, pullback);
   if(!CanUseH4PullbackSetup(symbol, OP_BUY, setupKey))
   {
      LogSetupStatus(symbol, "SETUP BUY", "SKIPPED", "This H4 pullback context was already traded. Key: " + setupKey);
      return;
   }

   if(!CanSendAlert(symbol, OP_BUY, candleTime))
   {
      LogSetupStatus(symbol, "ALERT BUY", "SKIPPED", "Current entry timeframe candle already alerted.");
      return;
   }

   SendSetupAlert(symbol, "BUY", "Bullish", TimeframeToString(entryTf), levels);
   DrawSetupObjects(symbol, entryTf, "BUY", candleTime, levels);
   ExecuteSetupTrade(symbol, OP_BUY, levels);
   SetLastAlertTime(symbol, OP_BUY, candleTime);
   SetLastH4PullbackSetup(symbol, OP_BUY, setupKey);
   LogSetupStatus(symbol, "ALERT BUY", "SENT", "Structure break above " + DoubleToString(breakLevel, DigitsForSymbol(symbol)));
}

// Processes a bearish continuation setup.
void ProcessSellSetup(string symbol, int entryTf, datetime candleTime, TrendInfo &trend, PullbackInfo &pullback)
{
   double breakLevel = 0.0;
   double entryStopReference = 0.0;
   string reason = "";

   if(!DetectBearishStructureBreak(symbol, entryTf, breakLevel, entryStopReference, reason))
   {
      LogSetupStatus(symbol, "ENTRY SELL", "REJECTED", reason);
      return;
   }

   LevelInfo levels;
   double marketPrice = GetAlertMarketPrice(symbol, OP_SELL);
   if(!ValidateH4EntryLocation(symbol, OP_SELL, entryStopReference, pullback, reason))
   {
      LogSetupStatus(symbol, "LOCATION SELL", "REJECTED", reason);
      return;
   }
   LogSetupStatus(symbol, "LOCATION SELL", "VALID", reason);

   double stopReference = GetSetupStopReference(symbol, OP_SELL, entryStopReference, pullback);
   LogSetupStatus(symbol, "STOP SELL", "INFO", "Entry swing stop ref: " + DoubleToString(entryStopReference, DigitsForSymbol(symbol)) + " | Final stop ref: " + DoubleToString(stopReference, DigitsForSymbol(symbol)));

   CalculateSuggestedLevels(symbol, OP_SELL, breakLevel, marketPrice, stopReference, pullback.swingLow, levels);
   if(!levels.valid)
   {
      LogSetupStatus(symbol, "LEVELS SELL", "REJECTED", levels.reason);
      return;
   }

   string setupKey = BuildH4PullbackSetupKey(symbol, OP_SELL, entryTf, pullback);
   if(!CanUseH4PullbackSetup(symbol, OP_SELL, setupKey))
   {
      LogSetupStatus(symbol, "SETUP SELL", "SKIPPED", "This H4 pullback context was already traded. Key: " + setupKey);
      return;
   }

   if(!CanSendAlert(symbol, OP_SELL, candleTime))
   {
      LogSetupStatus(symbol, "ALERT SELL", "SKIPPED", "Current entry timeframe candle already alerted.");
      return;
   }

   SendSetupAlert(symbol, "SELL", "Bearish", TimeframeToString(entryTf), levels);
   DrawSetupObjects(symbol, entryTf, "SELL", candleTime, levels);
   ExecuteSetupTrade(symbol, OP_SELL, levels);
   SetLastAlertTime(symbol, OP_SELL, candleTime);
   SetLastH4PullbackSetup(symbol, OP_SELL, setupKey);
   LogSetupStatus(symbol, "ALERT SELL", "SENT", "Structure break below " + DoubleToString(breakLevel, DigitsForSymbol(symbol)));
}

// South Africa Standard Time (UTC+2, no daylight saving).
datetime GetSASTTime()
{
   if(AutoDetectSASTOffset && !IsTesting())
      return(TimeGMT() + 2 * 3600);
   return(TimeCurrent() + (ServerToSASTOffsetHours * 3600));
}

// Checks the configured SAST trading session.
bool IsWithinTradingSession()
{
   datetime sastTime = GetSASTTime();
   int hour = TimeHour(sastTime);

   if(StartHour == EndHour)
      return(true);

   if(StartHour < EndHour)
      return(hour >= StartHour && hour < EndHour);

   return(hour >= StartHour || hour < EndHour);
}

// Fast symbols confirm on M15; slow symbols confirm on H1 unless an override is enabled.
bool IsFastSymbol(string symbol)
{
   string base = StripSymbolSuffix(symbol);
   return(base == "EURUSD" || base == "USDJPY" || base == "USDCHF" || base == "AUDUSD");
}

// Keeps this EA focused on supported major pairs and liquid JPY crosses.
bool IsSupportedMajorSymbol(string symbol)
{
   string base = StripSymbolSuffix(symbol);
   return(base == "EURUSD" || base == "GBPUSD" || base == "USDJPY" || base == "USDCHF" || base == "AUDUSD" || base == "NZDUSD" || base == "USDCAD" ||
          base == "EURJPY" || base == "GBPJPY" || base == "AUDJPY" || base == "NZDJPY" || base == "CHFJPY");
}

// Returns the entry confirmation timeframe for the symbol.
int GetEntryTimeframe(string symbol)
{
   if(SwingEntryTimeframe != PERIOD_CURRENT)
      return((int)SwingEntryTimeframe);

   if(IsFastSymbol(symbol))
      return(PERIOD_M15);

   if(UseM15EntryForSlowSymbols)
      return(PERIOD_M15);

   return(PERIOD_H1);
}

// Returns current spread in pip units.
double GetSpreadPips(string symbol)
{
   double point = MarketInfo(symbol, MODE_POINT);
   double pip = PipSize(symbol);
   double spreadPoints = MarketInfo(symbol, MODE_SPREAD);
   return((spreadPoints * point) / pip);
}

// Uses wider tester spread limits without weakening live/demo chart spread limits.
double GetAllowedSpreadPips(string symbol)
{
   if(IsTesting() && TesterUseSpreadOverride)
      return(TesterMaxSpreadPips);

   string base = StripSymbolSuffix(symbol);
   if(StringFind(base, "USD", 0) < 0)
      return(MaxSpreadPipsCrosses);
   return(MaxSpreadPips);
}

// Detects confirmed swing highs.
bool IsSwingHigh(string symbol, int timeframe, int shift)
{
   if(shift < SwingLookback + 1)
      return(false);

   double center = iHigh(symbol, timeframe, shift);
   if(center <= 0.0)
      return(false);

   for(int i = 1; i <= SwingLookback; i++)
   {
      if(iHigh(symbol, timeframe, shift - i) >= center)
         return(false);
      if(iHigh(symbol, timeframe, shift + i) >= center)
         return(false);
   }
   return(true);
}

// Detects confirmed swing lows.
bool IsSwingLow(string symbol, int timeframe, int shift)
{
   if(shift < SwingLookback + 1)
      return(false);

   double center = iLow(symbol, timeframe, shift);
   if(center <= 0.0)
      return(false);

   for(int i = 1; i <= SwingLookback; i++)
   {
      if(iLow(symbol, timeframe, shift - i) <= center)
         return(false);
      if(iLow(symbol, timeframe, shift + i) <= center)
         return(false);
   }
   return(true);
}

// Gets recent confirmed swing highs, newest first.
int GetRecentSwingHighs(string symbol, int timeframe, int needed, double &values[], int &shifts[])
{
   ArrayResize(values, needed);
   ArrayResize(shifts, needed);

   int found = 0;
   int bars = iBars(symbol, timeframe);
   int maxShift = MathMin(bars - SwingLookback - 1, 500);

   for(int shift = SwingLookback + 1; shift <= maxShift && found < needed; shift++)
   {
      if(IsSwingHigh(symbol, timeframe, shift))
      {
         values[found] = iHigh(symbol, timeframe, shift);
         shifts[found] = shift;
         found++;
      }
   }
   return(found);
}

// Gets recent confirmed swing lows, newest first.
int GetRecentSwingLows(string symbol, int timeframe, int needed, double &values[], int &shifts[])
{
   ArrayResize(values, needed);
   ArrayResize(shifts, needed);

   int found = 0;
   int bars = iBars(symbol, timeframe);
   int maxShift = MathMin(bars - SwingLookback - 1, 500);

   for(int shift = SwingLookback + 1; shift <= maxShift && found < needed; shift++)
   {
      if(IsSwingLow(symbol, timeframe, shift))
      {
         values[found] = iLow(symbol, timeframe, shift);
         shifts[found] = shift;
         found++;
      }
   }
   return(found);
}

// Detects entry-timeframe swing highs with a faster lookback than Daily/H4 structure.
bool IsEntrySwingHigh(string symbol, int timeframe, int shift)
{
   int lookback = EntrySwingLookback;
   if(lookback < 1)
      lookback = 1;

   int bars = iBars(symbol, timeframe);
   if(shift < lookback + 1 || shift + lookback >= bars)
      return(false);

   double center = iHigh(symbol, timeframe, shift);
   if(center <= 0.0)
      return(false);

   for(int i = 1; i <= lookback; i++)
   {
      if(iHigh(symbol, timeframe, shift - i) >= center)
         return(false);
      if(iHigh(symbol, timeframe, shift + i) >= center)
         return(false);
   }
   return(true);
}

// Detects entry-timeframe swing lows with a faster lookback than Daily/H4 structure.
bool IsEntrySwingLow(string symbol, int timeframe, int shift)
{
   int lookback = EntrySwingLookback;
   if(lookback < 1)
      lookback = 1;

   int bars = iBars(symbol, timeframe);
   if(shift < lookback + 1 || shift + lookback >= bars)
      return(false);

   double center = iLow(symbol, timeframe, shift);
   if(center <= 0.0)
      return(false);

   for(int i = 1; i <= lookback; i++)
   {
      if(iLow(symbol, timeframe, shift - i) <= center)
         return(false);
      if(iLow(symbol, timeframe, shift + i) <= center)
         return(false);
   }
   return(true);
}

// Gets recent entry-timeframe swing highs, newest first.
int GetRecentEntrySwingHighs(string symbol, int timeframe, int needed, double &values[], int &shifts[])
{
   ArrayResize(values, needed);
   ArrayResize(shifts, needed);

   int lookback = EntrySwingLookback;
   if(lookback < 1)
      lookback = 1;

   int found = 0;
   int bars = iBars(symbol, timeframe);
   int maxShift = bars - lookback - 1;
   if(maxShift > 220)
      maxShift = 220;

   for(int shift = lookback + 1; shift <= maxShift && found < needed; shift++)
   {
      if(IsEntrySwingHigh(symbol, timeframe, shift))
      {
         values[found] = iHigh(symbol, timeframe, shift);
         shifts[found] = shift;
         found++;
      }
   }
   return(found);
}

// Gets recent entry-timeframe swing lows, newest first.
int GetRecentEntrySwingLows(string symbol, int timeframe, int needed, double &values[], int &shifts[])
{
   ArrayResize(values, needed);
   ArrayResize(shifts, needed);

   int lookback = EntrySwingLookback;
   if(lookback < 1)
      lookback = 1;

   int found = 0;
   int bars = iBars(symbol, timeframe);
   int maxShift = bars - lookback - 1;
   if(maxShift > 220)
      maxShift = 220;

   for(int shift = lookback + 1; shift <= maxShift && found < needed; shift++)
   {
      if(IsEntrySwingLow(symbol, timeframe, shift))
      {
         values[found] = iLow(symbol, timeframe, shift);
         shifts[found] = shift;
         found++;
      }
   }
   return(found);
}

// Gets the highest high between two completed-bar shift indexes.
double GetHighestHighInShiftRange(string symbol, int timeframe, int startShift, int endShift)
{
   if(endShift < startShift)
      return(0.0);

   double highest = 0.0;
   for(int shift = startShift; shift <= endShift; shift++)
   {
      double value = iHigh(symbol, timeframe, shift);
      if(value <= 0.0)
         continue;
      if(highest == 0.0 || value > highest)
         highest = value;
   }
   return(highest);
}

// Gets the lowest low between two completed-bar shift indexes.
double GetLowestLowInShiftRange(string symbol, int timeframe, int startShift, int endShift)
{
   if(endShift < startShift)
      return(0.0);

   double lowest = 0.0;
   for(int shift = startShift; shift <= endShift; shift++)
   {
      double value = iLow(symbol, timeframe, shift);
      if(value <= 0.0)
         continue;
      if(lowest == 0.0 || value < lowest)
         lowest = value;
   }
   return(lowest);
}

// Determines Daily market-structure trend.
void GetDailyTrend(string symbol, TrendInfo &trend)
{
   trend.direction = 0;
   trend.description = "Unclear";
   trend.latestHigh = 0.0;
   trend.previousHigh = 0.0;
   trend.latestLow = 0.0;
   trend.previousLow = 0.0;
   trend.latestHighShift = 0;
   trend.latestLowShift = 0;

   int needed = MathMax(TrendSwingCount, 2);
   double highs[];
   double lows[];
   int highShifts[];
   int lowShifts[];

   int highCount = GetRecentSwingHighs(symbol, PERIOD_D1, needed, highs, highShifts);
   int lowCount = GetRecentSwingLows(symbol, PERIOD_D1, needed, lows, lowShifts);

   if(highCount < needed || lowCount < needed)
   {
      if(!UseStrictDailyTrendSequence && UseDailyCandleBiasFallback && ApplyDailyCandleBiasFallback(symbol, trend))
         return;

      trend.description = "Unclear - not enough confirmed Daily swings.";
      return;
   }

   bool bullish = true;
   bool bearish = true;
   for(int i = 0; i < needed - 1; i++)
   {
      if(!(highs[i] > highs[i + 1] && lows[i] > lows[i + 1]))
         bullish = false;
      if(!(highs[i] < highs[i + 1] && lows[i] < lows[i + 1]))
         bearish = false;
   }

   trend.latestHigh = highs[0];
   trend.previousHigh = highs[1];
   trend.latestLow = lows[0];
   trend.previousLow = lows[1];
   trend.latestHighShift = highShifts[0];
   trend.latestLowShift = lowShifts[0];

   if(UseStrictDailyTrendSequence)
   {
      if(bullish)
      {
         trend.direction = 1;
         trend.description = "Bullish - Daily higher highs and higher lows.";
      }
      else if(bearish)
      {
         trend.direction = -1;
         trend.description = "Bearish - Daily lower lows and lower highs.";
      }
      else
         trend.description = "Unclear - Daily swing sequence is mixed.";
      return;
   }

   double dailyClose = iClose(symbol, PERIOD_D1, 1);
   bool latestBullishBreak = (highs[0] > highs[1]);
   bool latestBearishBreak = (lows[0] < lows[1]);

   if(bullish || (latestBullishBreak && !latestBearishBreak && dailyClose > lows[0]))
   {
      trend.direction = 1;
      if(bullish)
         trend.description = "Bullish - Daily higher highs and higher lows.";
      else
         trend.description = "Bullish bias - latest Daily swing high broke upward; protected Daily low intact.";
      return;
   }

   if(bearish || (latestBearishBreak && !latestBullishBreak && dailyClose < highs[0]))
   {
      trend.direction = -1;
      if(bearish)
         trend.description = "Bearish - Daily lower lows and lower highs.";
      else
         trend.description = "Bearish bias - latest Daily swing low broke downward; protected Daily high intact.";
      return;
   }

   if(latestBullishBreak && latestBearishBreak)
   {
      if(highShifts[0] < lowShifts[0] && dailyClose > lows[0])
      {
         trend.direction = 1;
         trend.description = "Bullish bias - mixed Daily swings, but latest confirmed break is upward and protected low is intact.";
         return;
      }

      if(lowShifts[0] < highShifts[0] && dailyClose < highs[0])
      {
         trend.direction = -1;
         trend.description = "Bearish bias - mixed Daily swings, but latest confirmed break is downward and protected high is intact.";
         return;
      }
   }

   if(UseRecentDailyBreakBias)
   {
      int breakLookback = MathMax(DailyBreakLookbackBars, 2);
      int recentBullishBreakShift = FindRecentDailyBreakShift(symbol, true, highs[1], breakLookback);
      int recentBearishBreakShift = FindRecentDailyBreakShift(symbol, false, lows[1], breakLookback);
      bool bullishProtectedLowIntact = (dailyClose > lows[0]);
      bool bearishProtectedHighIntact = (dailyClose < highs[0]);

      if(recentBullishBreakShift > 0 && bullishProtectedLowIntact && (recentBearishBreakShift <= 0 || recentBullishBreakShift < recentBearishBreakShift))
      {
         trend.direction = 1;
         trend.description = "Bullish bias - recent Daily break above previous swing high; protected low intact.";
         return;
      }

      if(recentBearishBreakShift > 0 && bearishProtectedHighIntact && (recentBullishBreakShift <= 0 || recentBearishBreakShift < recentBullishBreakShift))
      {
         trend.direction = -1;
         trend.description = "Bearish bias - recent Daily break below previous swing low; protected high intact.";
         return;
      }
   }

   if(UseDailyCandleBiasFallback && ApplyDailyCandleBiasFallback(symbol, trend))
      return;

   trend.description = "Unclear - Daily swing sequence is mixed and no dominant latest break is confirmed.";
}

// Uses recent Daily candles as a controlled bias fallback when swing confirmation is too delayed.
bool ApplyDailyCandleBiasFallback(string symbol, TrendInfo &trend)
{
   int bars = iBars(symbol, PERIOD_D1);
   int lookbackBars = (int)MathMax(3, DailyCandleBiasLookbackBars);
   if(bars <= lookbackBars + 2)
      return(false);

   int requiredCloses = (int)MathMax(1, MathMin(DailyCandleBiasMinDirectionalCloses, lookbackBars));
   double pip = PipSize(symbol);
   double recentHigh = iHigh(symbol, PERIOD_D1, 1);
   double recentLow = iLow(symbol, PERIOD_D1, 1);
   double lastClose = iClose(symbol, PERIOD_D1, 1);
   double startClose = iClose(symbol, PERIOD_D1, lookbackBars + 1);
   double previousHigh = GetHighestHighInShiftRange(symbol, PERIOD_D1, 2, lookbackBars + 1);
   double previousLow = GetLowestLowInShiftRange(symbol, PERIOD_D1, 2, lookbackBars + 1);

   if(previousHigh <= 0.0 || previousLow <= 0.0 || startClose <= 0.0 || lastClose <= 0.0 || pip <= 0.0)
      return(false);

   int bullishCloses = 0;
   int bearishCloses = 0;
   for(int biasShift = 1; biasShift <= lookbackBars; biasShift++)
   {
      if(iClose(symbol, PERIOD_D1, biasShift) > iOpen(symbol, PERIOD_D1, biasShift))
         bullishCloses++;
      if(iClose(symbol, PERIOD_D1, biasShift) < iOpen(symbol, PERIOD_D1, biasShift))
         bearishCloses++;
   }

   double minBreak = DailyCandleBiasMinBreakPips * pip;
   bool bullishBias = (recentHigh > previousHigh + minBreak && lastClose > startClose && bullishCloses >= requiredCloses);
   bool bearishBias = (recentLow < previousLow - minBreak && lastClose < startClose && bearishCloses >= requiredCloses);

   if(bullishBias && !bearishBias)
   {
      trend.direction = 1;
      trend.latestHigh = recentHigh;
      trend.previousHigh = previousHigh;
      trend.latestLow = previousLow;
      trend.previousLow = previousLow;
      trend.latestHighShift = 1;
      trend.latestLowShift = lookbackBars + 1;
      trend.description = "Bullish bias - Daily range broke upward with directional closes; protected range low intact.";
      return(true);
   }

   if(bearishBias && !bullishBias)
   {
      trend.direction = -1;
      trend.latestLow = recentLow;
      trend.previousLow = previousLow;
      trend.latestHigh = previousHigh;
      trend.previousHigh = previousHigh;
      trend.latestLowShift = 1;
      trend.latestHighShift = lookbackBars + 1;
      trend.description = "Bearish bias - Daily range broke downward with directional closes; protected range high intact.";
      return(true);
   }

   return(false);
}

// Finds the most recent Daily break of a reference swing level.
int FindRecentDailyBreakShift(string symbol, bool bullishBreak, double level, int lookbackBars)
{
   if(level <= 0.0)
      return(-1);

   int bars = iBars(symbol, PERIOD_D1);
   int maxShift = MathMin(MathMax(lookbackBars, 1), bars - 2);
   for(int shift = 1; shift <= maxShift; shift++)
   {
      double highBar = iHigh(symbol, PERIOD_D1, shift);
      double lowBar = iLow(symbol, PERIOD_D1, shift);
      double closeBar = iClose(symbol, PERIOD_D1, shift);

      if(bullishBreak && (highBar > level || closeBar > level))
         return(shift);
      if(!bullishBreak && (lowBar < level || closeBar < level))
         return(shift);
   }

   return(-1);
}

// Requires H1 structure agreement for fast-symbol M15 entries.
bool ValidateIntermediateStructure(string symbol, int trendDirection)
{
   if(!UseH1StructureFilterForFastSymbols)
   {
      LogSetupStatus(symbol, "H1 FILTER", "SKIPPED", "H1 agreement filter disabled; H4 pullback and entry timeframe will confirm continuation.");
      return(true);
   }

   if(!IsFastSymbol(symbol))
      return(true);

   string reason = "";
   int h1Trend = GetStructureTrend(symbol, PERIOD_H1, 2, reason);
   if(h1Trend == trendDirection)
   {
      LogSetupStatus(symbol, "H1 FILTER", "VALID", reason);
      return(true);
   }

   LogSetupStatus(symbol, "H1 FILTER", "REJECTED", "H1 structure does not agree with Daily trend. " + reason);
   return(false);
}

// Returns basic swing-structure direction for any timeframe.
int GetStructureTrend(string symbol, int timeframe, int swingCount, string &reason)
{
   int needed = MathMax(swingCount, 2);
   double highs[];
   double lows[];
   int highShifts[];
   int lowShifts[];

   int highCount = GetRecentSwingHighs(symbol, timeframe, needed, highs, highShifts);
   int lowCount = GetRecentSwingLows(symbol, timeframe, needed, lows, lowShifts);
   if(highCount < needed || lowCount < needed)
   {
      reason = TimeframeToString(timeframe) + " has insufficient confirmed swings.";
      return(0);
   }

   bool bullish = true;
   bool bearish = true;
   for(int i = 0; i < needed - 1; i++)
   {
      if(!(highs[i] > highs[i + 1] && lows[i] > lows[i + 1]))
         bullish = false;
      if(!(highs[i] < highs[i + 1] && lows[i] < lows[i + 1]))
         bearish = false;
   }

   if(bullish)
   {
      reason = TimeframeToString(timeframe) + " higher highs and higher lows.";
      return(1);
   }
   if(bearish)
   {
      reason = TimeframeToString(timeframe) + " lower highs and lower lows.";
      return(-1);
   }

   reason = TimeframeToString(timeframe) + " structure is mixed.";
   return(0);
}

// Validates H4 pullback without allowing major structure break.
void ValidateH4Pullback(string symbol, TrendInfo &trend, PullbackInfo &pullback)
{
   pullback.valid = false;
   pullback.reason = "";
   pullback.swingHigh = 0.0;
   pullback.swingLow = 0.0;
   pullback.protectedLevel = 0.0;
   pullback.swingHighShift = -1;
   pullback.swingLowShift = -1;

   double highs[];
   double lows[];
   int highShifts[];
   int lowShifts[];

   int highCount = GetRecentSwingHighs(symbol, PERIOD_H4, 3, highs, highShifts);
   int lowCount = GetRecentSwingLows(symbol, PERIOD_H4, 3, lows, lowShifts);

   if(highCount < 1 || lowCount < 1)
   {
      pullback.reason = "Not enough confirmed H4 swings.";
      return;
   }

   double closeNow = iClose(symbol, PERIOD_H4, 1);
   double lowNow = iLow(symbol, PERIOD_H4, 1);
   double highNow = iHigh(symbol, PERIOD_H4, 1);

   pullback.swingHigh = highs[0];
   pullback.swingLow = lows[0];
   pullback.swingHighShift = highShifts[0];
   pullback.swingLowShift = lowShifts[0];

   if(trend.direction > 0)
   {
      pullback.protectedLevel = trend.latestLow;
      bool bullishRetracedFromHigh = (closeNow < highs[0]);
      bool bullishConfirmedSwing = (!ShouldRequireH4ConfirmedPullbackSwing() || lowShifts[0] < highShifts[0]);
      double bullishPullbackPips = (highs[0] - lows[0]) / PipSize(symbol);
      double minPullbackPips = H4MinPullbackPips;
      bool bullishBrokeStructure = (lowNow <= pullback.protectedLevel || iClose(symbol, PERIOD_H4, 1) <= pullback.protectedLevel);
      string bullishConfirmation = "";

      if(!bullishRetracedFromHigh)
      {
         pullback.reason = "Bullish trend, but H4 has not retraced from latest swing high.";
         return;
      }
      if(!bullishConfirmedSwing)
      {
         pullback.reason = "Bullish trend, but strict H4 confirmation requires a confirmed pullback swing low after the swing high.";
         return;
      }
      if(bullishPullbackPips < minPullbackPips)
      {
         pullback.reason = "Bullish H4 pullback is too shallow: " + DoubleToString(bullishPullbackPips, 1) + " pips.";
         return;
      }
      if(!ConfirmH4PullbackContinuation(symbol, OP_BUY, bullishConfirmation))
      {
         pullback.reason = bullishConfirmation;
         return;
      }
      if(bullishBrokeStructure)
      {
         pullback.reason = "Bullish setup invalidated - protected Daily swing low broken.";
         return;
      }

      pullback.valid = true;
      pullback.reason = "Bullish H4 pullback valid. " + bullishConfirmation + " Protected Daily low: " + DoubleToString(pullback.protectedLevel, DigitsForSymbol(symbol));
      return;
   }

   if(trend.direction < 0)
   {
      pullback.protectedLevel = trend.latestHigh;
      bool bearishRetracedFromLow = (closeNow > lows[0]);
      bool bearishConfirmedSwing = (!ShouldRequireH4ConfirmedPullbackSwing() || highShifts[0] < lowShifts[0]);
      double bearishPullbackPips = (highs[0] - lows[0]) / PipSize(symbol);
      double minBearishPullbackPips = H4MinPullbackPips;
      bool bearishBrokeStructure = (highNow >= pullback.protectedLevel || iClose(symbol, PERIOD_H4, 1) >= pullback.protectedLevel);
      string bearishConfirmation = "";

      if(!bearishRetracedFromLow)
      {
         pullback.reason = "Bearish trend, but H4 has not retraced from latest swing low.";
         return;
      }
      if(!bearishConfirmedSwing)
      {
         pullback.reason = "Bearish trend, but strict H4 confirmation requires a confirmed pullback swing high after the swing low.";
         return;
      }
      if(bearishPullbackPips < minBearishPullbackPips)
      {
         pullback.reason = "Bearish H4 pullback is too shallow: " + DoubleToString(bearishPullbackPips, 1) + " pips.";
         return;
      }
      if(!ConfirmH4PullbackContinuation(symbol, OP_SELL, bearishConfirmation))
      {
         pullback.reason = bearishConfirmation;
         return;
      }
      if(bearishBrokeStructure)
      {
         pullback.reason = "Bearish setup invalidated - protected Daily swing high broken.";
         return;
      }

      pullback.valid = true;
      pullback.reason = "Bearish H4 pullback valid. " + bearishConfirmation + " Protected Daily high: " + DoubleToString(pullback.protectedLevel, DigitsForSymbol(symbol));
   }
}

// Accepts either textbook H4 rejection or broader trend-pressure continuation.
bool ConfirmH4PullbackContinuation(string symbol, int orderType, string &reason)
{
   string rejectionReason = "";
   if(ValidateH4TrendRejection(symbol, orderType, rejectionReason))
   {
      reason = rejectionReason;
      return(true);
   }

   string pressureReason = "";
   if(ValidateH4ContinuationPressure(symbol, orderType, pressureReason))
   {
      reason = "No textbook rejection; " + pressureReason;
      return(true);
   }

   reason = rejectionReason;
   if(pressureReason != "")
      reason = reason + " " + pressureReason;
   return(false);
}

// Requires a recent closed H4 candle to reject the pullback back in trend direction.
bool ValidateH4TrendRejection(string symbol, int orderType, string &reason)
{
   if(!H4RequireTrendRejectionCandle)
   {
      reason = "H4 rejection candle requirement disabled.";
      return(true);
   }

   int lookbackBars = MathMax(H4RejectionLookbackBars, 1);
   double buffer = H4RejectionBreakBufferPips * PipSize(symbol);

   for(int shift = 1; shift <= lookbackBars; shift++)
   {
      double closeBar = iClose(symbol, PERIOD_H4, shift);
      double openBar = iOpen(symbol, PERIOD_H4, shift);
      double highBar = iHigh(symbol, PERIOD_H4, shift);
      double lowBar = iLow(symbol, PERIOD_H4, shift);
      double prevHigh = iHigh(symbol, PERIOD_H4, shift + 1);
      double prevLow = iLow(symbol, PERIOD_H4, shift + 1);
      double candleRange = highBar - lowBar;

      if(candleRange <= 0.0)
         continue;

      if(orderType == OP_BUY)
      {
         bool bullishCandle = (closeBar > openBar);
         bool bullishClosesStrong = (closeBar >= lowBar + (candleRange * 0.60));
         bool bullishBreaksPrevious = (closeBar > prevHigh + buffer);

         if(bullishCandle && (bullishClosesStrong || bullishBreaksPrevious))
         {
            if(H4RejectionMustBreakPreviousCandle && !bullishBreaksPrevious)
               continue;

            reason = "Recent H4 bullish rejection confirmed within " + IntegerToString(lookbackBars) + " closed H4 candles.";
            return(true);
         }
      }

      if(orderType == OP_SELL)
      {
         bool bearishCandle = (closeBar < openBar);
         bool bearishClosesStrong = (closeBar <= highBar - (candleRange * 0.60));
         bool bearishBreaksPrevious = (closeBar < prevLow - buffer);

         if(bearishCandle && (bearishClosesStrong || bearishBreaksPrevious))
         {
            if(H4RejectionMustBreakPreviousCandle && !bearishBreaksPrevious)
               continue;

            reason = "Recent H4 bearish rejection confirmed within " + IntegerToString(lookbackBars) + " closed H4 candles.";
            return(true);
         }
      }
   }

   if(orderType == OP_BUY)
      reason = "H4 pullback valid, but no recent bullish H4 rejection found within " + IntegerToString(lookbackBars) + " closed H4 candles.";
   else if(orderType == OP_SELL)
      reason = "H4 pullback valid, but no recent bearish H4 rejection found within " + IntegerToString(lookbackBars) + " closed H4 candles.";
   else
      reason = "Unsupported H4 rejection direction.";

   return(false);
}

// Allows H4 pullback confirmation when recent H4 candles resume in trend direction.
bool ValidateH4ContinuationPressure(string symbol, int orderType, string &reason)
{
   if(!UseH4ContinuationPressureFallback)
   {
      reason = "H4 continuation-pressure fallback disabled.";
      return(false);
   }

   int lookbackBars = MathMax(H4ContinuationLookbackBars, 1);
   int bars = iBars(symbol, PERIOD_H4);
   if(bars <= lookbackBars + 2)
   {
      reason = "Not enough H4 bars for continuation-pressure check.";
      return(false);
   }

   int alignedCandles = 0;
   bool hasStrongBody = false;
   double startClose = iClose(symbol, PERIOD_H4, lookbackBars + 1);
   double endClose = iClose(symbol, PERIOD_H4, 1);

   for(int shift = 1; shift <= lookbackBars; shift++)
   {
      double openBar = iOpen(symbol, PERIOD_H4, shift);
      double closeBar = iClose(symbol, PERIOD_H4, shift);
      double highBar = iHigh(symbol, PERIOD_H4, shift);
      double lowBar = iLow(symbol, PERIOD_H4, shift);
      double candleRange = highBar - lowBar;
      double candleBody = MathAbs(closeBar - openBar);

      if(candleRange <= 0.0)
         continue;

      double bodyRatio = candleBody / candleRange;
      if(bodyRatio >= H4ContinuationMinBodyRatio)
         hasStrongBody = true;

      if(orderType == OP_BUY && closeBar > openBar)
         alignedCandles++;
      else if(orderType == OP_SELL && closeBar < openBar)
         alignedCandles++;
   }

   int requiredAligned = MathMax(1, (lookbackBars + 1) / 2);
   bool directionalProgress = false;
   if(orderType == OP_BUY)
      directionalProgress = (endClose > startClose);
   else if(orderType == OP_SELL)
      directionalProgress = (endClose < startClose);
   else
   {
      reason = "Unsupported H4 continuation-pressure direction.";
      return(false);
   }

   if(alignedCandles >= requiredAligned && hasStrongBody && directionalProgress)
   {
      string directionText = (orderType == OP_BUY) ? "bullish" : "bearish";
      reason = "H4 " + directionText + " continuation pressure confirmed over last " + IntegerToString(lookbackBars) + " closed candles.";
      return(true);
   }

   reason = "H4 continuation pressure not strong enough after pullback.";
   return(false);
}

// Finds an entry-timeframe higher low and a break above the post-pullback high.
bool DetectBullishStructureBreak(string symbol, int timeframe, double &breakLevel, double &stopReference, string &reason)
{
   if(CheckPendingRetestEntry(symbol, timeframe, OP_BUY, breakLevel, stopReference, reason))
      return(true);

   double lows[];
   int lowShifts[];
   int found = GetRecentEntrySwingLows(symbol, timeframe, 2, lows, lowShifts);
   if(found < 2)
   {
      reason = "Not enough entry timeframe swing lows for higher-low pullback structure.";
      return(TryBullishContinuationFallback(symbol, timeframe, breakLevel, stopReference, reason));
   }

   if(!(lows[0] > lows[1]))
   {
      reason = "Entry pullback has not formed a higher low.";
      return(TryBullishContinuationFallback(symbol, timeframe, breakLevel, stopReference, reason));
   }

   int barsAfterHigherLow = lowShifts[0] - 1;
   if(barsAfterHigherLow > EntryMaxBarsAfterPullbackSwing)
   {
      reason = "Higher-low trigger is stale; too many bars after pullback swing.";
      return(TryBullishContinuationFallback(symbol, timeframe, breakLevel, stopReference, reason));
   }

   double minSwingImprovement = GetEntryMinSwingImprovementPips(symbol) * PipSize(symbol);
   if((lows[0] - lows[1]) < minSwingImprovement)
   {
      reason = "Higher low is too marginal versus previous swing low.";
      return(TryBullishContinuationFallback(symbol, timeframe, breakLevel, stopReference, reason));
   }

   if(lowShifts[0] <= 3)
   {
      reason = "Higher low is too recent; waiting for post-pullback break structure.";
      return(TryBullishContinuationFallback(symbol, timeframe, breakLevel, stopReference, reason));
   }

   breakLevel = GetHighestHighInShiftRange(symbol, timeframe, 2, lowShifts[0] - 1);
   stopReference = lows[0];
   if(breakLevel <= 0.0 || stopReference <= 0.0)
   {
      reason = "Could not calculate bullish post-pullback trigger or stop reference.";
      return(TryBullishContinuationFallback(symbol, timeframe, breakLevel, stopReference, reason));
   }

   double closeLast = iClose(symbol, timeframe, 1);
   double closePrev = iClose(symbol, timeframe, 2);
   double openLast = iOpen(symbol, timeframe, 1);
   double breakBuffer = GetEntryBreakBufferPips(symbol) * PipSize(symbol);
   double maxCloseBeyondTrigger = GetEntryMaxCloseBeyondTriggerPips(symbol) * PipSize(symbol);

   if(EntryRequireBreakCandleDirection && closeLast <= openLast)
   {
      reason = "Bullish break candle did not close bullish.";
      return(TryBullishContinuationFallback(symbol, timeframe, breakLevel, stopReference, reason));
   }

   if(closeLast > breakLevel + breakBuffer && closePrev <= breakLevel)
   {
      if((closeLast - breakLevel) > maxCloseBeyondTrigger)
      {
         reason = "Bullish break closed too far beyond trigger; entry is late.";
         return(TryBullishContinuationFallback(symbol, timeframe, breakLevel, stopReference, reason));
      }
      if(EntryRequireRetestAfterBreak)
      {
         if(EntryAllowStrongBreakWithoutRetest && IsStrongEntryBreakCandle(symbol, timeframe, OP_BUY))
         {
            reason = "Higher-low pullback confirmed; strong break accepted without retest.";
            return(true);
         }
         StorePendingRetest(symbol, OP_BUY, breakLevel, stopReference, iTime(symbol, timeframe, 1));
         reason = "Bullish break confirmed; waiting for retest of broken trigger.";
         return(false);
      }
      reason = "Higher-low pullback confirmed; break above post-pullback high.";
      return(true);
   }

   reason = "No fresh break above post-higher-low trigger.";
   return(TryBullishContinuationFallback(symbol, timeframe, breakLevel, stopReference, reason));
}

// Finds an entry-timeframe lower high and a break below the post-pullback low.
bool DetectBearishStructureBreak(string symbol, int timeframe, double &breakLevel, double &stopReference, string &reason)
{
   if(CheckPendingRetestEntry(symbol, timeframe, OP_SELL, breakLevel, stopReference, reason))
      return(true);

   double highs[];
   int highShifts[];
   int found = GetRecentEntrySwingHighs(symbol, timeframe, 2, highs, highShifts);
   if(found < 2)
   {
      reason = "Not enough entry timeframe swing highs for lower-high pullback structure.";
      return(TryBearishContinuationFallback(symbol, timeframe, breakLevel, stopReference, reason));
   }

   if(!(highs[0] < highs[1]))
   {
      reason = "Entry pullback has not formed a lower high.";
      return(TryBearishContinuationFallback(symbol, timeframe, breakLevel, stopReference, reason));
   }

   int barsAfterLowerHigh = highShifts[0] - 1;
   if(barsAfterLowerHigh > EntryMaxBarsAfterPullbackSwing)
   {
      reason = "Lower-high trigger is stale; too many bars after pullback swing.";
      return(TryBearishContinuationFallback(symbol, timeframe, breakLevel, stopReference, reason));
   }

   double minSwingImprovement = GetEntryMinSwingImprovementPips(symbol) * PipSize(symbol);
   if((highs[1] - highs[0]) < minSwingImprovement)
   {
      reason = "Lower high is too marginal versus previous swing high.";
      return(TryBearishContinuationFallback(symbol, timeframe, breakLevel, stopReference, reason));
   }

   if(highShifts[0] <= 3)
   {
      reason = "Lower high is too recent; waiting for post-pullback break structure.";
      return(TryBearishContinuationFallback(symbol, timeframe, breakLevel, stopReference, reason));
   }

   breakLevel = GetLowestLowInShiftRange(symbol, timeframe, 2, highShifts[0] - 1);
   stopReference = highs[0];
   if(breakLevel <= 0.0 || stopReference <= 0.0)
   {
      reason = "Could not calculate bearish post-pullback trigger or stop reference.";
      return(TryBearishContinuationFallback(symbol, timeframe, breakLevel, stopReference, reason));
   }

   double closeLast = iClose(symbol, timeframe, 1);
   double closePrev = iClose(symbol, timeframe, 2);
   double openLast = iOpen(symbol, timeframe, 1);
   double breakBuffer = GetEntryBreakBufferPips(symbol) * PipSize(symbol);
   double maxCloseBeyondTrigger = GetEntryMaxCloseBeyondTriggerPips(symbol) * PipSize(symbol);

   if(EntryRequireBreakCandleDirection && closeLast >= openLast)
   {
      reason = "Bearish break candle did not close bearish.";
      return(TryBearishContinuationFallback(symbol, timeframe, breakLevel, stopReference, reason));
   }

   if(closeLast < breakLevel - breakBuffer && closePrev >= breakLevel)
   {
      if((breakLevel - closeLast) > maxCloseBeyondTrigger)
      {
         reason = "Bearish break closed too far beyond trigger; entry is late.";
         return(TryBearishContinuationFallback(symbol, timeframe, breakLevel, stopReference, reason));
      }
      if(EntryRequireRetestAfterBreak)
      {
         if(EntryAllowStrongBreakWithoutRetest && IsStrongEntryBreakCandle(symbol, timeframe, OP_SELL))
         {
            reason = "Lower-high pullback confirmed; strong break accepted without retest.";
            return(true);
         }
         StorePendingRetest(symbol, OP_SELL, breakLevel, stopReference, iTime(symbol, timeframe, 1));
         reason = "Bearish break confirmed; waiting for retest of broken trigger.";
         return(false);
      }
      reason = "Lower-high pullback confirmed; break below post-pullback low.";
      return(true);
   }

   reason = "No fresh break below post-lower-high trigger.";
   return(TryBearishContinuationFallback(symbol, timeframe, breakLevel, stopReference, reason));
}

// Tries controlled bullish fallback paths when formal higher-low swing structure is too slow.
bool TryBullishContinuationFallback(string symbol, int timeframe, double &breakLevel, double &stopReference, string &reason)
{
   string strictReason = reason;
   string fallbackReason = "";
   if(DetectBullishContinuationEntry(symbol, timeframe, breakLevel, stopReference, fallbackReason))
   {
      reason = strictReason + " Continuation fallback accepted: " + fallbackReason;
      return(true);
   }

   string rejectionReason = "";
   if(DetectBullishRejectionEntry(symbol, timeframe, breakLevel, stopReference, rejectionReason))
   {
      reason = strictReason + " Rejection fallback accepted: " + rejectionReason;
      return(true);
   }

   reason = strictReason + " Continuation fallback rejected: " + fallbackReason + " Rejection fallback rejected: " + rejectionReason;
   return(false);
}

// Tries controlled bearish fallback paths when formal lower-high swing structure is too slow.
bool TryBearishContinuationFallback(string symbol, int timeframe, double &breakLevel, double &stopReference, string &reason)
{
   string strictReason = reason;
   string fallbackReason = "";
   if(DetectBearishContinuationEntry(symbol, timeframe, breakLevel, stopReference, fallbackReason))
   {
      reason = strictReason + " Continuation fallback accepted: " + fallbackReason;
      return(true);
   }

   string rejectionReason = "";
   if(DetectBearishRejectionEntry(symbol, timeframe, breakLevel, stopReference, rejectionReason))
   {
      reason = strictReason + " Rejection fallback accepted: " + rejectionReason;
      return(true);
   }

   reason = strictReason + " Continuation fallback rejected: " + fallbackReason + " Rejection fallback rejected: " + rejectionReason;
   return(false);
}

// Confirms a bullish M15/H1 continuation break when pullback swings are too compressed to confirm cleanly.
bool DetectBullishContinuationEntry(string symbol, int timeframe, double &breakLevel, double &stopReference, string &reason)
{
   if(!UseEntryContinuationFallback)
   {
      reason = "Entry continuation fallback disabled.";
      return(false);
   }

   int lookbackBars = MathMax(3, EntryContinuationLookbackBars);
   int bars = iBars(symbol, timeframe);
   if(bars <= lookbackBars + 3)
   {
      reason = "Not enough bars for bullish continuation fallback.";
      return(false);
   }

   double trigger = GetHighestHighInShiftRange(symbol, timeframe, 2, lookbackBars + 1);
   double localStop = GetLowestLowInShiftRange(symbol, timeframe, 2, lookbackBars + 1);
   if(trigger <= 0.0 || localStop <= 0.0)
   {
      reason = "Could not calculate bullish continuation fallback trigger or stop.";
      return(false);
   }

   double closeLast = iClose(symbol, timeframe, 1);
   double closePrev = iClose(symbol, timeframe, 2);
   double openLast = iOpen(symbol, timeframe, 1);
   double pip = PipSize(symbol);
   double breakBuffer = GetEntryBreakBufferPips(symbol) * pip;

   if(closeLast <= trigger + breakBuffer || closePrev > trigger)
   {
      reason = "No fresh bullish continuation break above recent entry highs.";
      return(false);
   }

   if(EntryRequireBreakCandleDirection && closeLast <= openLast)
   {
      reason = "Bullish continuation break candle did not close bullish.";
      return(false);
   }

   double maxCloseBeyondTrigger = GetEntryMaxCloseBeyondTriggerPips(symbol) * pip;
   if((closeLast - trigger) > maxCloseBeyondTrigger)
   {
      reason = "Bullish continuation break closed too far beyond trigger; entry is late.";
      return(false);
   }

   int alignedCandles = 0;
   for(int shift = 1; shift <= lookbackBars; shift++)
   {
      if(iClose(symbol, timeframe, shift) > iOpen(symbol, timeframe, shift))
         alignedCandles++;
   }

   int requiredAligned = MathMax(1, MathMin(EntryContinuationMinAlignedCandles, lookbackBars));
   if(alignedCandles < requiredAligned)
   {
      reason = "Bullish continuation did not show enough aligned entry candles.";
      return(false);
   }

   double progress = closeLast - iClose(symbol, timeframe, lookbackBars + 1);
   if(progress < EntryContinuationMinProgressPips * pip)
   {
      reason = "Bullish continuation progress is too weak after pullback.";
      return(false);
   }

   double pullbackWidth = trigger - localStop;
   if(EntryContinuationMaxPullbackPips > 0.0 && pullbackWidth > EntryContinuationMaxPullbackPips * pip)
   {
      reason = "Bullish continuation pullback is too wide for fallback entry.";
      return(false);
   }

   breakLevel = trigger;
   stopReference = localStop;

   if(EntryRequireRetestAfterBreak)
   {
      if(EntryAllowStrongBreakWithoutRetest && IsStrongEntryBreakCandle(symbol, timeframe, OP_BUY))
      {
         reason = "Bullish continuation break accepted without retest.";
         return(true);
      }

      StorePendingRetest(symbol, OP_BUY, breakLevel, stopReference, iTime(symbol, timeframe, 1));
      reason = "Bullish continuation break confirmed; waiting for retest.";
      return(false);
   }

   reason = "Bullish continuation break confirmed.";
   return(true);
}

// Confirms a bearish M15/H1 continuation break when pullback swings are too compressed to confirm cleanly.
bool DetectBearishContinuationEntry(string symbol, int timeframe, double &breakLevel, double &stopReference, string &reason)
{
   if(!UseEntryContinuationFallback)
   {
      reason = "Entry continuation fallback disabled.";
      return(false);
   }

   int lookbackBars = MathMax(3, EntryContinuationLookbackBars);
   int bars = iBars(symbol, timeframe);
   if(bars <= lookbackBars + 3)
   {
      reason = "Not enough bars for bearish continuation fallback.";
      return(false);
   }

   double trigger = GetLowestLowInShiftRange(symbol, timeframe, 2, lookbackBars + 1);
   double localStop = GetHighestHighInShiftRange(symbol, timeframe, 2, lookbackBars + 1);
   if(trigger <= 0.0 || localStop <= 0.0)
   {
      reason = "Could not calculate bearish continuation fallback trigger or stop.";
      return(false);
   }

   double closeLast = iClose(symbol, timeframe, 1);
   double closePrev = iClose(symbol, timeframe, 2);
   double openLast = iOpen(symbol, timeframe, 1);
   double pip = PipSize(symbol);
   double breakBuffer = GetEntryBreakBufferPips(symbol) * pip;

   if(closeLast >= trigger - breakBuffer || closePrev < trigger)
   {
      reason = "No fresh bearish continuation break below recent entry lows.";
      return(false);
   }

   if(EntryRequireBreakCandleDirection && closeLast >= openLast)
   {
      reason = "Bearish continuation break candle did not close bearish.";
      return(false);
   }

   double maxCloseBeyondTrigger = GetEntryMaxCloseBeyondTriggerPips(symbol) * pip;
   if((trigger - closeLast) > maxCloseBeyondTrigger)
   {
      reason = "Bearish continuation break closed too far beyond trigger; entry is late.";
      return(false);
   }

   int alignedCandles = 0;
   for(int shift = 1; shift <= lookbackBars; shift++)
   {
      if(iClose(symbol, timeframe, shift) < iOpen(symbol, timeframe, shift))
         alignedCandles++;
   }

   int requiredAligned = MathMax(1, MathMin(EntryContinuationMinAlignedCandles, lookbackBars));
   if(alignedCandles < requiredAligned)
   {
      reason = "Bearish continuation did not show enough aligned entry candles.";
      return(false);
   }

   double progress = iClose(symbol, timeframe, lookbackBars + 1) - closeLast;
   if(progress < EntryContinuationMinProgressPips * pip)
   {
      reason = "Bearish continuation progress is too weak after pullback.";
      return(false);
   }

   double pullbackWidth = localStop - trigger;
   if(EntryContinuationMaxPullbackPips > 0.0 && pullbackWidth > EntryContinuationMaxPullbackPips * pip)
   {
      reason = "Bearish continuation pullback is too wide for fallback entry.";
      return(false);
   }

   breakLevel = trigger;
   stopReference = localStop;

   if(EntryRequireRetestAfterBreak)
   {
      if(EntryAllowStrongBreakWithoutRetest && IsStrongEntryBreakCandle(symbol, timeframe, OP_SELL))
      {
         reason = "Bearish continuation break accepted without retest.";
         return(true);
      }

      StorePendingRetest(symbol, OP_SELL, breakLevel, stopReference, iTime(symbol, timeframe, 1));
      reason = "Bearish continuation break confirmed; waiting for retest.";
      return(false);
   }

   reason = "Bearish continuation break confirmed.";
   return(true);
}

// Accepts a bullish rejection candle from a pullback when swing confirmation is too delayed.
bool DetectBullishRejectionEntry(string symbol, int timeframe, double &breakLevel, double &stopReference, string &reason)
{
   if(!UseEntryRejectionFallback)
   {
      reason = "Entry rejection fallback disabled.";
      return(false);
   }

   int lookbackBars = (int)MathMax(1, EntryRejectionLookbackBars);
   int bars = iBars(symbol, timeframe);
   if(bars <= lookbackBars + 3)
   {
      reason = "Not enough bars for bullish rejection fallback.";
      return(false);
   }

   double pip = PipSize(symbol);
   double sweepBuffer = 0.1 * pip;

   for(int scanShift = 1; scanShift <= lookbackBars; scanShift++)
   {
      double openBar = iOpen(symbol, timeframe, scanShift);
      double closeBar = iClose(symbol, timeframe, scanShift);
      double highBar = iHigh(symbol, timeframe, scanShift);
      double lowBar = iLow(symbol, timeframe, scanShift);
      double range = highBar - lowBar;
      if(range <= 0.0)
         continue;

      double body = MathAbs(closeBar - openBar);
      double bodyLow = (openBar < closeBar) ? openBar : closeBar;
      double lowerWick = bodyLow - lowBar;
      double closeStrength = (closeBar - lowBar) / range;

      if(closeBar <= openBar)
         continue;
      if(body / range < EntryRejectionMinBodyRatio)
         continue;
      if(lowerWick / range < EntryRejectionMinWickRatio)
         continue;
      if(closeStrength < EntryRejectionCloseStrength)
         continue;

      if(EntryRejectionRequireSweep)
      {
         double previousLow = GetLowestLowInShiftRange(symbol, timeframe, scanShift + 1, scanShift + lookbackBars + 1);
         if(previousLow <= 0.0 || lowBar > previousLow - sweepBuffer)
            continue;
      }

      breakLevel = highBar;
      stopReference = lowBar;
      reason = "Bullish rejection candle accepted from pullback low.";
      return(true);
   }

   reason = "No bullish rejection candle found at pullback low.";
   return(false);
}

// Accepts a bearish rejection candle from a pullback when swing confirmation is too delayed.
bool DetectBearishRejectionEntry(string symbol, int timeframe, double &breakLevel, double &stopReference, string &reason)
{
   if(!UseEntryRejectionFallback)
   {
      reason = "Entry rejection fallback disabled.";
      return(false);
   }

   int lookbackBars = (int)MathMax(1, EntryRejectionLookbackBars);
   int bars = iBars(symbol, timeframe);
   if(bars <= lookbackBars + 3)
   {
      reason = "Not enough bars for bearish rejection fallback.";
      return(false);
   }

   double pip = PipSize(symbol);
   double sweepBuffer = 0.1 * pip;

   for(int scanShift = 1; scanShift <= lookbackBars; scanShift++)
   {
      double openBar = iOpen(symbol, timeframe, scanShift);
      double closeBar = iClose(symbol, timeframe, scanShift);
      double highBar = iHigh(symbol, timeframe, scanShift);
      double lowBar = iLow(symbol, timeframe, scanShift);
      double range = highBar - lowBar;
      if(range <= 0.0)
         continue;

      double body = MathAbs(closeBar - openBar);
      double bodyHigh = (openBar > closeBar) ? openBar : closeBar;
      double upperWick = highBar - bodyHigh;
      double closeStrength = (highBar - closeBar) / range;

      if(closeBar >= openBar)
         continue;
      if(body / range < EntryRejectionMinBodyRatio)
         continue;
      if(upperWick / range < EntryRejectionMinWickRatio)
         continue;
      if(closeStrength < EntryRejectionCloseStrength)
         continue;

      if(EntryRejectionRequireSweep)
      {
         double previousHigh = GetHighestHighInShiftRange(symbol, timeframe, scanShift + 1, scanShift + lookbackBars + 1);
         if(previousHigh <= 0.0 || highBar < previousHigh + sweepBuffer)
            continue;
      }

      breakLevel = lowBar;
      stopReference = highBar;
      reason = "Bearish rejection candle accepted from pullback high.";
      return(true);
   }

   reason = "No bearish rejection candle found at pullback high.";
   return(false);
}

// Confirms that the trigger break candle has enough body and close strength.
bool IsStrongEntryBreakCandle(string symbol, int timeframe, int orderType)
{
   double openLast = iOpen(symbol, timeframe, 1);
   double closeLast = iClose(symbol, timeframe, 1);
   double highLast = iHigh(symbol, timeframe, 1);
   double lowLast = iLow(symbol, timeframe, 1);
   double candleRange = highLast - lowLast;
   if(candleRange <= 0.0)
      return(false);

   double bodyRatio = MathAbs(closeLast - openLast) / candleRange;
   if(bodyRatio < EntryStrongBreakBodyRatio)
      return(false);

   if(orderType == OP_BUY)
      return(closeLast > openLast && closeLast >= lowLast + (candleRange * 0.70));

   if(orderType == OP_SELL)
      return(closeLast < openLast && closeLast <= highLast - (candleRange * 0.70));

   return(false);
}

// Returns minimum improvement required between entry timeframe swings.
double GetEntryMinSwingImprovementPips(string symbol)
{
   return(EntryMinSwingImprovementPips);
}

// Returns the close-confirmation buffer beyond the trigger.
double GetEntryBreakBufferPips(string symbol)
{
   return(EntryBreakBufferPips);
}

// Limits late entries that close too far from the trigger level.
double GetEntryMaxCloseBeyondTriggerPips(string symbol)
{
   return(EntryMaxCloseBeyondTriggerPips);
}

// Saves a valid structure break and waits for a retest before entry.
void StorePendingRetest(string symbol, int orderType, double triggerLevel, double stopReference, datetime breakTime)
{
   int index = GetSymbolIndex(symbol);
   if(index < 0)
      return;

   if(orderType == OP_BUY)
   {
      g_pendingBuyRetest[index] = true;
      g_pendingBuyTriggerLevels[index] = triggerLevel;
      g_pendingBuyStopReferences[index] = stopReference;
      g_pendingBuyBreakTimes[index] = breakTime;
   }
   else if(orderType == OP_SELL)
   {
      g_pendingSellRetest[index] = true;
      g_pendingSellTriggerLevels[index] = triggerLevel;
      g_pendingSellStopReferences[index] = stopReference;
      g_pendingSellBreakTimes[index] = breakTime;
   }
}

// Confirms entry only after price retests the broken trigger and rejects in trend direction.
bool CheckPendingRetestEntry(string symbol, int timeframe, int orderType, double &breakLevel, double &stopReference, string &reason)
{
   int index = GetSymbolIndex(symbol);
   if(index < 0 || !EntryRequireRetestAfterBreak)
      return(false);

   bool active = (orderType == OP_BUY) ? g_pendingBuyRetest[index] : g_pendingSellRetest[index];
   if(!active)
      return(false);

   datetime breakTime = (orderType == OP_BUY) ? g_pendingBuyBreakTimes[index] : g_pendingSellBreakTimes[index];
   int barsSinceBreak = iBarShift(symbol, timeframe, breakTime, false);
   if(barsSinceBreak < 0 || barsSinceBreak > EntryRetestExpiryBars)
   {
      ClearPendingRetest(index, orderType);
      reason = "Pending retest expired.";
      return(false);
   }

   breakLevel = (orderType == OP_BUY) ? g_pendingBuyTriggerLevels[index] : g_pendingSellTriggerLevels[index];
   stopReference = (orderType == OP_BUY) ? g_pendingBuyStopReferences[index] : g_pendingSellStopReferences[index];

   double tolerance = GetEntryRetestTolerancePips(symbol) * PipSize(symbol);
   double breakBuffer = GetEntryBreakBufferPips(symbol) * PipSize(symbol);
   double openLast = iOpen(symbol, timeframe, 1);
   double closeLast = iClose(symbol, timeframe, 1);
   double highLast = iHigh(symbol, timeframe, 1);
   double lowLast = iLow(symbol, timeframe, 1);

   if(orderType == OP_BUY)
   {
      bool retested = (lowLast <= breakLevel + tolerance);
      bool rejected = (closeLast > openLast && closeLast > breakLevel + breakBuffer);
      if(retested && rejected)
      {
         ClearPendingRetest(index, orderType);
         reason = "Bullish retest held and rejected from trigger.";
         return(true);
      }

      reason = "Waiting for bullish retest/rejection of trigger.";
      return(false);
   }

   if(orderType == OP_SELL)
   {
      bool retested = (highLast >= breakLevel - tolerance);
      bool rejected = (closeLast < openLast && closeLast < breakLevel - breakBuffer);
      if(retested && rejected)
      {
         ClearPendingRetest(index, orderType);
         reason = "Bearish retest held and rejected from trigger.";
         return(true);
      }

      reason = "Waiting for bearish retest/rejection of trigger.";
      return(false);
   }

   return(false);
}

// Clears a pending retest setup.
void ClearPendingRetest(int index, int orderType)
{
   if(index < 0)
      return;

   if(orderType == OP_BUY)
   {
      g_pendingBuyRetest[index] = false;
      g_pendingBuyTriggerLevels[index] = 0.0;
      g_pendingBuyStopReferences[index] = 0.0;
      g_pendingBuyBreakTimes[index] = 0;
   }
   else if(orderType == OP_SELL)
   {
      g_pendingSellRetest[index] = false;
      g_pendingSellTriggerLevels[index] = 0.0;
      g_pendingSellStopReferences[index] = 0.0;
      g_pendingSellBreakTimes[index] = 0;
   }
}

// Returns tolerance around a broken trigger for retest entries.
double GetEntryRetestTolerancePips(string symbol)
{
   return(EntryRetestTolerancePips);
}

// Requires the entry confirmation swing to form in the correct H4 value area.
bool ValidateH4EntryLocation(string symbol, int orderType, double setupSwingPrice, PullbackInfo &pullback, string &reason)
{
   if(!RequireH4PremiumDiscountEntry)
      return(true);

   double range = pullback.swingHigh - pullback.swingLow;
   if(range <= 0.0)
   {
      reason = "Invalid H4 pullback range for entry location.";
      return(false);
   }

   double position = (setupSwingPrice - pullback.swingLow) / range;
   if(position < 0.0 || position > 1.0)
   {
      reason = "Entry swing is outside the H4 pullback range; rejecting stale or invalid continuation context. Position: " + DoubleToString(position, 2);
      return(false);
   }

   if(orderType == OP_BUY)
   {
      if(position <= BuyMaxH4RangePosition)
      {
         reason = "BUY higher-low formed in H4 discount/value zone. Position: " + DoubleToString(position, 2);
         return(true);
      }

      reason = "BUY higher-low formed too high in the H4 range; poor continuation location. Position: " + DoubleToString(position, 2);
      return(false);
   }

   if(orderType == OP_SELL)
   {
      if(position >= SellMinH4RangePosition)
      {
         reason = "SELL lower-high formed in H4 premium/value zone. Position: " + DoubleToString(position, 2);
         return(true);
      }

      reason = "SELL lower-high formed too low in the H4 range; selling into support/exhaustion. Position: " + DoubleToString(position, 2);
      return(false);
   }

   reason = "Unsupported H4 entry location direction.";
   return(false);
}

// Builds a stable key for one completed H4 pullback context.
string BuildH4PullbackSetupKey(string symbol, int orderType, int entryTf, PullbackInfo &pullback)
{
   if(pullback.swingHighShift < 0 || pullback.swingLowShift < 0)
      return("");

   datetime h4HighTime = iTime(symbol, PERIOD_H4, pullback.swingHighShift);
   datetime h4LowTime = iTime(symbol, PERIOD_H4, pullback.swingLowShift);
   if(h4HighTime <= 0 || h4LowTime <= 0)
      return("");

   string direction = orderType == OP_BUY ? "BUY" : "SELL";
   return(symbol + "|" + direction + "|" + TimeframeToString(entryTf)
      + "|" + TimeToString(h4HighTime, TIME_DATE | TIME_MINUTES)
      + "|" + TimeToString(h4LowTime, TIME_DATE | TIME_MINUTES));
}

// Prevents repeated trades from the same H4 pullback context.
bool CanUseH4PullbackSetup(string symbol, int orderType, string setupKey)
{
   if(!AvoidRepeatH4PullbackTrades || setupKey == "")
      return(true);

   int index = GetSymbolIndex(symbol);
   if(index < 0)
      return(true);

   if(orderType == OP_BUY)
      return(g_lastBuySetupKeys[index] != setupKey);
   if(orderType == OP_SELL)
      return(g_lastSellSetupKeys[index] != setupKey);

   return(true);
}

// Records the H4 setup key after an alert/trade attempt.
void SetLastH4PullbackSetup(string symbol, int orderType, string setupKey)
{
   if(!AvoidRepeatH4PullbackTrades || setupKey == "")
      return;

   int index = GetSymbolIndex(symbol);
   if(index < 0)
      return;

   if(orderType == OP_BUY)
      g_lastBuySetupKeys[index] = setupKey;
   else if(orderType == OP_SELL)
      g_lastSellSetupKeys[index] = setupKey;
}

// Uses entry structure first when available, with optional H4 invalidation as fallback.
double GetSetupStopReference(string symbol, int orderType, double entryStopReference, PullbackInfo &pullback)
{
   if(PreferEntrySwingStop && entryStopReference > 0.0)
      return(entryStopReference);

   if(!UseH4PullbackStopReference)
      return(entryStopReference);

   if(orderType == OP_BUY)
   {
      if(pullback.swingLow > 0.0)
         return(MathMin(entryStopReference, pullback.swingLow));
      return(entryStopReference);
   }

   if(orderType == OP_SELL)
   {
      if(pullback.swingHigh > 0.0)
         return(MathMax(entryStopReference, pullback.swingHigh));
      return(entryStopReference);
   }

   return(entryStopReference);
}

// Keeps structural TP slightly ahead of the next swing target.
double GetStructuralTargetBufferPips(string symbol)
{
   return(StructuralTargetBufferPips);
}

// Calculates trigger, market entry, stop loss, take profit, and reward:risk levels.
void CalculateSuggestedLevels(string symbol, int orderType, double triggerLevel, double marketPrice, double stopReference, double targetReference, LevelInfo &levels)
{
   int digits = DigitsForSymbol(symbol);
   double buffer = StopBufferPips * PipSize(symbol);
   double targetBuffer = GetStructuralTargetBufferPips(symbol) * PipSize(symbol);

   levels.valid = false;
   levels.reason = "";
   levels.triggerLevel = NormalizeDouble(triggerLevel, digits);
   levels.marketPrice = NormalizeDouble(marketPrice, digits);
   levels.entry = NormalizeDouble(marketPrice, digits);
   levels.stopLoss = 0.0;
   levels.takeProfit = 0.0;
   levels.risk = 0.0;
   levels.reward = 0.0;
   levels.rewardRisk = 0.0;

   if(stopReference <= 0.0 || triggerLevel <= 0.0 || marketPrice <= 0.0)
   {
      levels.reason = "Stop loss, trigger, or market price reference could not be calculated.";
      return;
   }

   double stopAtr = iATR(symbol, PERIOD_H4, StopATRPeriod, 1);

   if(orderType == OP_BUY)
   {
      levels.stopLoss = NormalizeDouble(stopReference - buffer, digits);
      levels.risk = levels.entry - levels.stopLoss;
      if(levels.risk <= 0.0)
      {
         levels.reason = "Invalid BUY risk distance.";
         return;
      }
      if(stopAtr > 0.0 && levels.risk < MinStopATRMult * stopAtr)
      {
         levels.risk = MinStopATRMult * stopAtr;
         levels.stopLoss = NormalizeDouble(levels.entry - levels.risk, digits);
      }

      if(UseStructuralTakeProfit)
      {
         levels.takeProfit = NormalizeDouble(targetReference - targetBuffer, digits);
         if(levels.takeProfit <= levels.entry)
         {
            levels.reason = "BUY structural target is not above entry.";
            return;
         }
      }
      else
         levels.takeProfit = NormalizeDouble(levels.entry + (levels.risk * MinRewardRisk), digits);

      levels.reward = levels.takeProfit - levels.entry;
   }
   else if(orderType == OP_SELL)
   {
      levels.stopLoss = NormalizeDouble(stopReference + buffer, digits);
      levels.risk = levels.stopLoss - levels.entry;
      if(levels.risk <= 0.0)
      {
         levels.reason = "Invalid SELL risk distance.";
         return;
      }
      if(stopAtr > 0.0 && levels.risk < MinStopATRMult * stopAtr)
      {
         levels.risk = MinStopATRMult * stopAtr;
         levels.stopLoss = NormalizeDouble(levels.entry + levels.risk, digits);
      }

      if(UseStructuralTakeProfit)
      {
         levels.takeProfit = NormalizeDouble(targetReference + targetBuffer, digits);
         if(levels.takeProfit >= levels.entry)
         {
            levels.reason = "SELL structural target is not below entry.";
            return;
         }
      }
      else
         levels.takeProfit = NormalizeDouble(levels.entry - (levels.risk * MinRewardRisk), digits);

      levels.reward = levels.entry - levels.takeProfit;
   }
   else
   {
      levels.reason = "Unsupported setup type.";
      return;
   }

   levels.rewardRisk = levels.reward / levels.risk;

   if(stopAtr > 0.0 && MaxStopATRMult > 0.0 && levels.risk > MaxStopATRMult * stopAtr)
   {
      levels.reason = "Structural stop wider than MaxStopATRMult x ATR(H4).";
      return;
   }

   if(!PlaceTakeProfit)
   {
      // Swing mode: no fixed target. Room-to-target R:R is not required; exits come from the trailing stop.
      levels.takeProfit = 0.0;
      double riskPipsNoTp = levels.risk / PipSize(symbol);
      if(UseMaxRiskDistanceFilter && MaxRiskPips > 0.0 && riskPipsNoTp > MaxRiskPips)
      {
         levels.reason = "Risk distance " + DoubleToString(riskPipsNoTp, 1) + " pips exceeds allowed " + DoubleToString(MaxRiskPips, 1) + ".";
         return;
      }
      levels.valid = true;
      levels.reason = "Levels calculated (no fixed TP, trailing exit).";
      return;
   }

   double riskPips = levels.risk / PipSize(symbol);
   double maxRiskPips = MaxRiskPips;
   if(UseMaxRiskDistanceFilter && maxRiskPips > 0.0 && riskPips > maxRiskPips)
   {
      levels.reason = "Risk distance " + DoubleToString(riskPips, 1) + " pips exceeds allowed " + DoubleToString(maxRiskPips, 1) + ".";
      return;
   }

   if(levels.rewardRisk < MinRewardRisk)
   {
      levels.reason = "Reward-to-risk below minimum.";
      return;
   }

   levels.valid = true;
   levels.reason = "Levels calculated.";
}

// Prevents repeated alerts on the same symbol, direction, and entry candle.
bool CanSendAlert(string symbol, int orderType, datetime candleTime)
{
   int index = GetSymbolIndex(symbol);
   if(index < 0)
      return(false);

   if(orderType == OP_BUY)
      return(g_lastBuyAlertTimes[index] != candleTime);
   if(orderType == OP_SELL)
      return(g_lastSellAlertTimes[index] != candleTime);

   return(false);
}

// Stores the latest alerted candle time.
void SetLastAlertTime(string symbol, int orderType, datetime candleTime)
{
   int index = GetSymbolIndex(symbol);
   if(index < 0)
      return;

   if(orderType == OP_BUY)
      g_lastBuyAlertTimes[index] = candleTime;
   else if(orderType == OP_SELL)
      g_lastSellAlertTimes[index] = candleTime;
}

// Allows scanner work and logging only once per new entry timeframe candle.
bool ShouldScanNewCandle(string symbol, datetime candleTime)
{
   int index = GetSymbolIndex(symbol);
   if(index < 0)
      return(false);

   if(g_lastScannedCandleTimes[index] == 0)
   {
      g_lastScannedCandleTimes[index] = candleTime;
      return(true);
   }

   if(g_lastScannedCandleTimes[index] == candleTime)
      return(false);

   g_lastScannedCandleTimes[index] = candleTime;
   return(true);
}

// Returns the actual alert-time market price for the direction.
double GetAlertMarketPrice(string symbol, int orderType)
{
   if(orderType == OP_BUY)
      return(MarketInfo(symbol, MODE_ASK));
   if(orderType == OP_SELL)
      return(MarketInfo(symbol, MODE_BID));
   return(0.0);
}

// Enables real execution only when explicitly allowed, with tester execution separately controlled.
bool ShouldExecuteTrades()
{
   if(IsTesting())
      return(TesterEnableTradeExecution);
   return(EnableTradeExecution);
}

// Places a market order for Strategy Tester/demo evaluation after a valid setup.
bool ExecuteSetupTrade(string symbol, int orderType, LevelInfo &levels)
{
   if(!ShouldExecuteTrades())
   {
      LogSetupStatus(symbol, "TRADE", "SKIPPED", "Trade execution disabled.");
      return(false);
   }

   if(AllowOnlyOneOpenTradePerSymbol && HasOpenTrade(symbol))
   {
      LogSetupStatus(symbol, "TRADE", "SKIPPED", "Existing open trade found for symbol and magic number.");
      return(false);
   }

   string exposureReason = "";
   if(!PortfolioAllowsTrade(symbol, orderType, exposureReason))
   {
      LogSetupStatus(symbol, "PORTFOLIO", "REJECTED", exposureReason);
      return(false);
   }

   if(!ValidateTradeStops(symbol, orderType, levels))
      return(false);

   RefreshRates();

   int digits = DigitsForSymbol(symbol);
   double lots = CalculateTradeLots(symbol, levels.risk);
   if(lots <= 0.0)
   {
      LogSetupStatus(symbol, "TRADE", "REJECTED", "Risk-based lot size is below broker minimum.");
      return(false);
   }
   double price = 0.0;
   color arrowColor = clrNONE;

   if(orderType == OP_BUY)
   {
      price = NormalizeDouble(MarketInfo(symbol, MODE_ASK), digits);
      arrowColor = clrLime;
   }
   else if(orderType == OP_SELL)
   {
      price = NormalizeDouble(MarketInfo(symbol, MODE_BID), digits);
      arrowColor = clrRed;
   }
   else
      return(false);

   int ticket = OrderSend(symbol, orderType, lots, price, SlippagePoints(symbol), levels.stopLoss, levels.takeProfit, TradeComment, MagicNumber, 0, arrowColor);
   if(ticket < 0)
   {
      int errorCode = GetLastError();
      LogSetupStatus(symbol, "TRADE", "FAILED", "OrderSend failed. Error: " + IntegerToString(errorCode));
      ResetLastError();
      return(false);
   }

   if(OrderSelect(ticket, SELECT_BY_TICKET))
      GlobalVariableSet(TradeKey("R_", ticket, OrderOpenTime()), MathAbs(OrderOpenPrice() - levels.stopLoss));

   LogSetupStatus(symbol, "TRADE", "OPENED", "Ticket " + IntegerToString(ticket) + " | Lots " + DoubleToString(lots, 2) + " | Price " + DoubleToString(price, digits)
      + " | SL " + DoubleToString(levels.stopLoss, digits) + " | TP " + (levels.takeProfit > 0.0 ? DoubleToString(levels.takeProfit, digits) : "none (trailing)"));
   return(true);
}

// Keeps tester/demo orders from stacking when the user wants one position per symbol.
bool HasOpenTrade(string symbol)
{
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;

      if(OrderSymbol() == symbol && OrderMagicNumber() == MagicNumber)
         return(true);
   }
   return(false);
}

// Converts slippage pips to broker points.
int SlippagePoints(string symbol)
{
   double point = MarketInfo(symbol, MODE_POINT);
   if(point <= 0.0)
      return(0);
   return((int)MathRound((SlippagePips * PipSize(symbol)) / point));
}

// Normalizes fixed lots to broker min/max/step.
double NormalizeTradeVolume(string symbol, double requestedLots)
{
   double minLot = MarketInfo(symbol, MODE_MINLOT);
   double maxLot = MarketInfo(symbol, MODE_MAXLOT);
   double lotStep = MarketInfo(symbol, MODE_LOTSTEP);

   if(lotStep <= 0.0)
      lotStep = 0.01;

   double lots = requestedLots;
   if(lots < minLot)
      lots = minLot;
   if(lots > maxLot)
      lots = maxLot;

   lots = MathFloor(lots / lotStep) * lotStep;
   if(lots < minLot)
      lots = minLot;

   return(NormalizeDouble(lots, 2));
}

// Returns the broker minimum stop distance in price units.
double BrokerStopDistance(string symbol)
{
   double point = MarketInfo(symbol, MODE_POINT);
   if(point <= 0.0)
      return(0.0);

   return(MarketInfo(symbol, MODE_STOPLEVEL) * point);
}

// Protects tester/demo positions after price moves in favor of the setup.
void ManageOpenTrades()
{
   if(!ShouldExecuteTrades())
      return;

   for(int orderIndex = OrdersTotal() - 1; orderIndex >= 0; orderIndex--)
   {
      if(!OrderSelect(orderIndex, SELECT_BY_POS, MODE_TRADES))
         continue;

      int orderType = OrderType();
      if(orderType != OP_BUY && orderType != OP_SELL)
         continue;

      if(OrderMagicNumber() != MagicNumber)
         continue;

      string orderSymbol = OrderSymbol();
      int symbolDigits = DigitsForSymbol(orderSymbol);
      double pip = PipSize(orderSymbol);
      double openPrice = OrderOpenPrice();
      double currentStop = OrderStopLoss();
      double takeProfit = OrderTakeProfit();

      if(currentStop <= 0.0 || pip <= 0.0)
         continue;

      RefreshRates();
      double bid = MarketInfo(orderSymbol, MODE_BID);
      double ask = MarketInfo(orderSymbol, MODE_ASK);
      if(bid <= 0.0 || ask <= 0.0)
         continue;

      double currentRiskDistance = 0.0;
      double profitDistance = 0.0;
      if(orderType == OP_BUY)
      {
         currentRiskDistance = openPrice - currentStop;
         profitDistance = bid - openPrice;
      }
      else
      {
         currentRiskDistance = currentStop - openPrice;
         profitDistance = openPrice - ask;
      }

      int ticket = OrderTicket();
      datetime openTime = OrderOpenTime();
      string comment = OrderComment();
      double originalRiskDistance = GetInitialRisk(ticket, openTime, comment, currentRiskDistance);
      if(originalRiskDistance <= 0.0)
         continue;   // no reliable initial risk (e.g. EA restarted after stop passed break-even without stored R)

      double profitR = profitDistance / originalRiskDistance;

      if(UseTimeBasedExit && MaxDaysInTrade > 0)
      {
         double daysOpen = (double)(TimeCurrent() - openTime) / 86400.0;
         if(daysOpen >= MaxDaysInTrade && profitR < TimeExitMinProfitR)
         {
            double closePrice = (orderType == OP_BUY) ? bid : ask;
            bool closed = OrderClose(OrderTicket(), OrderLots(), NormalizeDouble(closePrice, symbolDigits), SlippagePoints(orderSymbol), clrRed);
            if(closed)
               LogSetupStatus(orderSymbol, "MANAGE", "CLOSED", "Time exit closed stale trade after " + IntegerToString(MaxDaysInTrade) + " days at " + DoubleToString(profitR, 2) + "R.");
            else
            {
               int closeError = GetLastError();
               LogSetupStatus(orderSymbol, "MANAGE", "FAILED", "Time exit failed. Error " + IntegerToString(closeError));
               ResetLastError();
            }
            continue;
         }
      }

      // Optional partial close (remainder keeps running on the trailing stop).
      if(UsePartialClose && profitR >= PartialCloseR && !IsPartialDone(ticket, openTime, comment))
      {
         double minLot = MarketInfo(orderSymbol, MODE_MINLOT);
         double lotStep = MarketInfo(orderSymbol, MODE_LOTSTEP);
         double closeLots = OrderLots() * PartialClosePercent / 100.0;
         if(lotStep > 0.0)
            closeLots = MathFloor(closeLots / lotStep) * lotStep;
         closeLots = NormalizeDouble(closeLots, 2);
         GlobalVariableSet(TradeKey("P_", ticket, openTime), 1.0);
         if(closeLots >= minLot && OrderLots() - closeLots >= minLot)
         {
            double partialPrice = (orderType == OP_BUY) ? bid : ask;
            if(OrderClose(ticket, closeLots, NormalizeDouble(partialPrice, symbolDigits), SlippagePoints(orderSymbol), clrYellow))
            {
               LogSetupStatus(orderSymbol, "MANAGE", "PARTIAL", "Closed " + DoubleToString(closeLots, 2) + " lots at " + DoubleToString(profitR, 2) + "R.");
               continue;
            }
         }
      }

      double newStop = currentStop;
      bool shouldMoveStop = false;

      if(UseProfitLockStopManagement && profitR >= ProfitLockAfterR)
      {
         if(orderType == OP_BUY)
            newStop = openPrice + (ProfitLockR * originalRiskDistance);
         else
            newStop = openPrice - (ProfitLockR * originalRiskDistance);
         shouldMoveStop = true;
      }
      else if(UseBreakEvenStopManagement && profitR >= BreakEvenAfterR)
      {
         if(orderType == OP_BUY)
            newStop = openPrice + (BreakEvenBufferPips * pip);
         else
            newStop = openPrice - (BreakEvenBufferPips * pip);
         shouldMoveStop = true;
      }

      // Chandelier trail: highest high (lowest low) since entry minus/plus ATR multiple.
      if(UseChandelierTrail && profitR >= TrailStartR)
      {
         double trailStop = ChandelierStop(orderSymbol, orderType, openTime);
         if(trailStop > 0.0)
         {
            bool better = (orderType == OP_BUY) ? (trailStop > newStop) : (trailStop < newStop);
            if(better)
            {
               newStop = trailStop;
               shouldMoveStop = true;
            }
         }
      }

      if(!shouldMoveStop)
         continue;

      // Once protected at/after break-even, only move in TrailStepPips increments (avoids modify spam).
      bool protectedAlready = (orderType == OP_BUY) ? (currentStop >= openPrice) : (currentStop <= openPrice);
      double minImprove = protectedAlready ? MathMax(TrailStepPips, 0.1) * pip : 0.1 * pip;

      double stopDistance = BrokerStopDistance(orderSymbol);
      if(orderType == OP_BUY)
      {
         if(newStop <= currentStop + minImprove)
            continue;
         if(stopDistance > 0.0 && newStop >= bid - stopDistance)
            continue;
      }
      else
      {
         if(newStop >= currentStop - minImprove)
            continue;
         if(stopDistance > 0.0 && newStop <= ask + stopDistance)
            continue;
      }

      bool modified = OrderModify(OrderTicket(), openPrice, NormalizeDouble(newStop, symbolDigits), takeProfit, 0, clrNONE);
      if(modified)
         LogSetupStatus(orderSymbol, "MANAGE", "MODIFIED", "Stop moved to " + DoubleToString(newStop, symbolDigits) + " at " + DoubleToString(profitR, 2) + "R.");
      else
      {
         int modifyError = GetLastError();
         LogSetupStatus(orderSymbol, "MANAGE", "FAILED", "Stop management modify failed. Error " + IntegerToString(modifyError));
         ResetLastError();
      }
   }
}

// Rejects orders when SL/TP would violate the broker's minimum stop distance.
bool ValidateTradeStops(string symbol, int orderType, LevelInfo &levels)
{
   double point = MarketInfo(symbol, MODE_POINT);
   double stopDistance = BrokerStopDistance(symbol);
   double ask = MarketInfo(symbol, MODE_ASK);
   double bid = MarketInfo(symbol, MODE_BID);

   if(point <= 0.0)
   {
      LogSetupStatus(symbol, "TRADE", "REJECTED", "Invalid broker point size.");
      return(false);
   }

   if(orderType == OP_BUY)
   {
      if(levels.stopLoss >= bid || (levels.takeProfit > 0.0 && levels.takeProfit <= ask))
      {
         LogSetupStatus(symbol, "TRADE", "REJECTED", "BUY SL/TP are on the wrong side of market price.");
         return(false);
      }
      if(stopDistance > 0.0 && (ask - levels.stopLoss < stopDistance || (levels.takeProfit > 0.0 && levels.takeProfit - ask < stopDistance)))
      {
         LogSetupStatus(symbol, "TRADE", "REJECTED", "BUY SL/TP violate broker stop level.");
         return(false);
      }
   }
   else if(orderType == OP_SELL)
   {
      if(levels.stopLoss <= ask || (levels.takeProfit > 0.0 && levels.takeProfit >= bid))
      {
         LogSetupStatus(symbol, "TRADE", "REJECTED", "SELL SL/TP are on the wrong side of market price.");
         return(false);
      }
      if(stopDistance > 0.0 && (levels.stopLoss - bid < stopDistance || (levels.takeProfit > 0.0 && bid - levels.takeProfit < stopDistance)))
      {
         LogSetupStatus(symbol, "TRADE", "REJECTED", "SELL SL/TP violate broker stop level.");
         return(false);
      }
   }

   return(true);
}

// Sends configured alert channels.
void SendSetupAlert(string symbol, string direction, string trendDirection, string entryTf, LevelInfo &levels)
{
   int digits = DigitsForSymbol(symbol);
   datetime sastTime = GetSASTTime();
   string message = EA_NAME + " v2.11 SETUP\n"
      + "Symbol: " + symbol + "\n"
      + "Setup type: " + direction + "\n"
      + "Daily trend direction: " + trendDirection + "\n"
      + "H4 pullback valid: Yes\n"
      + "Entry timeframe used: " + entryTf + "\n"
      + "Break/trigger level: " + DoubleToString(levels.triggerLevel, digits) + "\n"
      + "Current market price: " + DoubleToString(levels.marketPrice, digits) + "\n"
      + "Suggested entry price: " + DoubleToString(levels.entry, digits) + "\n"
      + "Suggested stop loss: " + DoubleToString(levels.stopLoss, digits) + "\n"
      + "Suggested take profit: " + DoubleToString(levels.takeProfit, digits) + "\n"
      + "Risk-to-reward: 1:" + DoubleToString(levels.rewardRisk, 2) + "\n"
      + "Server time: " + TimeToString(TimeCurrent(), TIME_DATE | TIME_SECONDS) + "\n"
      + "SAST-adjusted time: " + TimeToString(sastTime, TIME_DATE | TIME_SECONDS);

   Print(message);

   if(EnablePopupAlert)
      Alert(message);
   if(EnablePushNotification)
      SendNotification(message);
   if(EnableEmailAlert)
      SendMail(EA_NAME + " " + symbol + " " + direction, message);
   if(EnableSoundAlert)
      PlaySound(SoundFile);
}

// Draws arrows, levels, and summary label on the attached chart.
void DrawSetupObjects(string symbol, int timeframe, string direction, datetime candleTime, LevelInfo &levels)
{
   if(symbol != Symbol())
      return;

   int digits = DigitsForSymbol(symbol);
   string prefix = "stayTRU_TCF_" + symbol + "_" + TimeframeToString(timeframe) + "_" + direction + "_" + IntegerToString((int)candleTime);
   color signalColor = direction == "BUY" ? clrLime : clrRed;
   int arrowCode = direction == "BUY" ? 233 : 234;
   DeleteObjectsByPrefix(prefix);

   string arrowName = prefix + "_Arrow";
   double arrowPrice = direction == "BUY" ? levels.entry - (10 * Point) : levels.entry + (10 * Point);
   ObjectCreate(0, arrowName, OBJ_ARROW, 0, candleTime, arrowPrice);
   ObjectSetInteger(0, arrowName, OBJPROP_ARROWCODE, arrowCode);
   ObjectSetInteger(0, arrowName, OBJPROP_COLOR, signalColor);
   ObjectSetInteger(0, arrowName, OBJPROP_WIDTH, 2);

   DrawHorizontalLine(prefix + "_Trigger", levels.triggerLevel, clrDodgerBlue, STYLE_SOLID);
   DrawHorizontalLine(prefix + "_Entry", levels.entry, clrDeepSkyBlue, STYLE_DOT);
   DrawHorizontalLine(prefix + "_StopLoss", levels.stopLoss, clrTomato, STYLE_DASH);
   DrawHorizontalLine(prefix + "_TakeProfit", levels.takeProfit, clrLimeGreen, STYLE_DASH);

   string labelName = prefix + "_Label";
   ObjectCreate(0, labelName, OBJ_TEXT, 0, candleTime, levels.entry);
   ObjectSetText(labelName,
      direction + " | " + TimeframeToString(timeframe)
      + " | Trigger " + DoubleToString(levels.triggerLevel, digits)
      + " | Market " + DoubleToString(levels.marketPrice, digits)
      + " | SL " + DoubleToString(levels.stopLoss, digits)
      + " | TP " + DoubleToString(levels.takeProfit, digits)
      + " | RR 1:" + DoubleToString(levels.rewardRisk, 2),
      8, "Arial", signalColor);
}

// Draws a single horizontal level.
void DrawHorizontalLine(string name, double price, color lineColor, int style)
{
   ObjectCreate(0, name, OBJ_HLINE, 0, 0, price);
   ObjectSetInteger(0, name, OBJPROP_COLOR, lineColor);
   ObjectSetInteger(0, name, OBJPROP_STYLE, style);
   ObjectSetInteger(0, name, OBJPROP_WIDTH, 1);
   ObjectSetDouble(0, name, OBJPROP_PRICE1, price);
}

// Removes existing objects for the same symbol, timeframe, direction, and candle.
void DeleteObjectsByPrefix(string prefix)
{
   int total = ObjectsTotal(0, -1, -1);
   for(int i = total - 1; i >= 0; i--)
   {
      string name = ObjectName(0, i);
      if(StringFind(name, prefix, 0) == 0)
         ObjectDelete(0, name);
   }
}

// Prints structured scanner status.
void LogSetupStatus(string symbol, string stage, string status, string detail)
{
   bool important = (status == "OPENED" || status == "CLOSED" || status == "MODIFIED" || status == "FAILED"
                     || status == "SENT" || status == "PARTIAL");
   if(status == "REJECTED" || status == "SKIPPED" || status == "FAILED" || status == "SENT" || status == "OPENED")
      CountDiagnostic(stage + " " + status + ": " + DiagnosticReason(detail));
   if(VerboseScannerLog || important || !IsTesting())
      Print(EA_NAME, " | Symbol scanned: ", symbol, " | Stage: ", stage, " | Status: ", status, " | ", detail);
}

// In Strategy Tester, MT4 normally exposes only the tested chart symbol.
bool ShouldScanOnlyCurrentSymbol()
{
   if(IsTesting() && TesterScanOnlyCurrentSymbol)
      return(true);
   return(ScanOnlyCurrentChartSymbol);
}

// Accepts the active Strategy Tester symbol even when SymbolSelect is unavailable there.
bool CanUseSymbol(string symbol)
{
   if(symbol == "")
      return(false);

   if(IsTesting() && symbol == Symbol())
      return(true);

   return(SymbolSelect(symbol, true));
}

// Returns the configured symbol index, adding chart symbol when needed.
int GetSymbolIndex(string symbol)
{
   for(int i = 0; i < ArraySize(g_symbols); i++)
   {
      if(g_symbols[i] == symbol)
         return(i);
   }

   if(ScanOnlyCurrentChartSymbol && symbol == Symbol())
      return(0);

   return(-1);
}

// Resolves configured base symbols such as EURUSD to broker symbols such as EURUSDm.
string ResolveBrokerSymbol(string requestedSymbol)
{
   string requested = TrimString(requestedSymbol);
   if(requested == "")
      return(requested);

   string requestedBase = StripSymbolSuffix(requested);
   string currentSymbol = Symbol();
   if(StripSymbolSuffix(currentSymbol) == requestedBase)
      return(currentSymbol);

   if(SymbolSelect(requested, true))
      return(requested);

   int selectedTotal = SymbolsTotal(true);
   for(int i = 0; i < selectedTotal; i++)
   {
      string selectedSymbol = SymbolName(i, true);
      if(StripSymbolSuffix(selectedSymbol) == requestedBase)
         return(selectedSymbol);
   }

   int allTotal = SymbolsTotal(false);
   for(int j = 0; j < allTotal; j++)
   {
      string availableSymbol = SymbolName(j, false);
      if(StripSymbolSuffix(availableSymbol) == requestedBase)
      {
         SymbolSelect(availableSymbol, true);
         return(availableSymbol);
      }
   }

   return(requested);
}

// Converts broker precision into a pip size.
double PipSize(string symbol)
{
   int digits = DigitsForSymbol(symbol);
   double point = MarketInfo(symbol, MODE_POINT);
   if(digits == 3 || digits == 5)
      return(point * 10.0);
   return(point);
}

// Returns broker digits for a symbol.
int DigitsForSymbol(string symbol)
{
   return((int)MarketInfo(symbol, MODE_DIGITS));
}

// Removes common suffixes by matching known supported major symbols.
string StripSymbolSuffix(string symbol)
{
   string upper = symbol;
   StringToUpper(upper);
   string bases[12] = {"EURUSD", "GBPUSD", "USDJPY", "USDCHF", "AUDUSD", "NZDUSD", "USDCAD",
                       "EURJPY", "GBPJPY", "AUDJPY", "NZDJPY", "CHFJPY"};

   for(int i = 0; i < 12; i++)
   {
      if(StringFind(upper, bases[i], 0) == 0)
         return(bases[i]);
   }
   return(upper);
}

// Converts MT4 timeframe constants to readable text.
string TimeframeToString(int timeframe)
{
   if(timeframe == PERIOD_M1)  return("M1");
   if(timeframe == PERIOD_M5)  return("M5");
   if(timeframe == PERIOD_M15) return("M15");
   if(timeframe == PERIOD_M30) return("M30");
   if(timeframe == PERIOD_H1)  return("H1");
   if(timeframe == PERIOD_H4)  return("H4");
   if(timeframe == PERIOD_D1)  return("D1");
   if(timeframe == PERIOD_W1)  return("W1");
   if(timeframe == PERIOD_MN1) return("MN1");
   return(IntegerToString(timeframe));
}

// Trims spaces and tabs for CSV symbol parsing.
string TrimString(string value)
{
   string result = value;
   while(StringLen(result) > 0)
   {
      string leftChar = StringSubstr(result, 0, 1);
      if(leftChar != " " && leftChar != "\t")
         break;
      result = StringSubstr(result, 1);
   }

   while(StringLen(result) > 0)
   {
      int last = StringLen(result) - 1;
      string rightChar = StringSubstr(result, last, 1);
      if(rightChar != " " && rightChar != "\t")
         break;
      result = StringSubstr(result, 0, last);
   }
   return(result);
}

//==================================================================
// v2.00 SWING HELPERS
//==================================================================

// Daily EMA regime: only trade when the Daily trend agrees on structure AND moving averages.
bool ValidateDailyEMARegime(string symbol, int direction, string &reason)
{
   if(!UseDailyEMARegime)
      return(true);

   double fast    = iMA(symbol, PERIOD_D1, RegimeFastEMA, 0, MODE_EMA, PRICE_CLOSE, 1);
   double fastOld = iMA(symbol, PERIOD_D1, RegimeFastEMA, 0, MODE_EMA, PRICE_CLOSE, 1 + RegimeSlopeBars);
   double slow    = iMA(symbol, PERIOD_D1, RegimeSlowEMA, 0, MODE_EMA, PRICE_CLOSE, 1);
   double close1  = iClose(symbol, PERIOD_D1, 1);
   if(iBars(symbol, PERIOD_D1) < RegimeSlowEMA + RegimeSlopeBars || fast <= 0.0 || slow <= 0.0)
   {
      reason = "Not enough Daily history for EMA regime.";
      return(false);
   }

   if(direction > 0 && close1 > fast && fast > slow && fast > fastOld)
   {
      reason = "Daily EMA regime bullish.";
      return(true);
   }
   if(direction < 0 && close1 < fast && fast < slow && fast < fastOld)
   {
      reason = "Daily EMA regime bearish.";
      return(true);
   }

   reason = "Daily EMA regime does not confirm the structure trend.";
   return(false);
}

// Time-series momentum (Moskowitz/Ooi/Pedersen): the past ~6-month return must agree with the
// trade direction and be large relative to Daily volatility, so choppy, trendless markets are skipped.
bool ValidateMomentum(string symbol, int direction, string &reason)
{
   if(!UseMomentumFilter)
      return(true);

   int lookback = MathMax(MomentumLookbackDays, 5);
   if(iBars(symbol, PERIOD_D1) < lookback + MomentumATRPeriod + 2)
   {
      reason = "Not enough Daily history for momentum filter.";
      return(false);
   }

   double closeNow  = iClose(symbol, PERIOD_D1, 1);
   double closeThen = iClose(symbol, PERIOD_D1, 1 + lookback);
   double atr       = iATR(symbol, PERIOD_D1, MomentumATRPeriod, 1);
   if(closeNow <= 0.0 || closeThen <= 0.0 || atr <= 0.0)
   {
      reason = "Momentum data unavailable.";
      return(false);
   }

   double score = (closeNow - closeThen) / (atr * MathSqrt((double)lookback));
   if(direction * score > 0.0 && MathAbs(score) >= MomentumMinScore)
   {
      reason = "Momentum confirms trend, score " + DoubleToString(score, 2) + ".";
      return(true);
   }

   if(direction * score <= 0.0)
      reason = "Momentum opposes the trade direction.";
   else
      reason = "Momentum too weak for a trend trade.";
   return(false);
}

double CalculateTradeLots(string symbol, double riskDistance)
{
   if(RiskPercent <= 0.0)
      return(NormalizeTradeVolume(symbol, FixedLotSize));

   double tickValue = MarketInfo(symbol, MODE_TICKVALUE);
   double tickSize  = MarketInfo(symbol, MODE_TICKSIZE);
   double minLot    = MarketInfo(symbol, MODE_MINLOT);
   double maxLot    = MarketInfo(symbol, MODE_MAXLOT);
   double lotStep   = MarketInfo(symbol, MODE_LOTSTEP);
   if(tickValue <= 0.0 || tickSize <= 0.0 || riskDistance <= 0.0)
      return(0.0);

   double riskMoney = AccountBalance() * RiskPercent / 100.0;
   double lots = riskMoney / (riskDistance / tickSize * tickValue);
   if(lotStep > 0.0)
      lots = MathFloor(lots / lotStep) * lotStep;
   if(lots < minLot)
      return(0.0);
   if(lots > maxLot)
      lots = maxLot;
   return(NormalizeDouble(lots, 2));
}

// Highest high (buy) / lowest low (sell) since entry, offset by ATR multiple.
double ChandelierStop(string symbol, int orderType, datetime openTime)
{
   int tf = (int)TrailTimeframe;
   int shift = iBarShift(symbol, tf, openTime, false);
   if(shift < 0)
      return(0.0);
   double atr = iATR(symbol, tf, StopATRPeriod, 1);
   if(atr <= 0.0)
      return(0.0);

   int digits = DigitsForSymbol(symbol);
   if(orderType == OP_BUY)
   {
      int hi = iHighest(symbol, tf, MODE_HIGH, shift + 1, 0);
      if(hi < 0) return(0.0);
      return(NormalizeDouble(iHigh(symbol, tf, hi) - ChandelierATRMult * atr, digits));
   }
   int lo = iLowest(symbol, tf, MODE_LOW, shift + 1, 0);
   if(lo < 0) return(0.0);
   return(NormalizeDouble(iLow(symbol, tf, lo) + ChandelierATRMult * atr, digits));
}

// Limits total open trades and stacking of the same currency in the same direction.
bool PortfolioAllowsTrade(string symbol, int orderType, string &reason)
{
   string base  = StringSubstr(StripSymbolSuffix(symbol), 0, 3);
   string quote = StringSubstr(StripSymbolSuffix(symbol), 3, 3);
   int sign = (orderType == OP_BUY) ? 1 : -1;
   int baseExposure = sign, quoteExposure = -sign;
   int openCount = 0;

   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderMagicNumber() != MagicNumber || (OrderType() != OP_BUY && OrderType() != OP_SELL))
         continue;
      openCount++;
      string s = StripSymbolSuffix(OrderSymbol());
      int d = (OrderType() == OP_BUY) ? 1 : -1;
      string b = StringSubstr(s, 0, 3), q = StringSubstr(s, 3, 3);
      if(b == base)  baseExposure  += d;
      if(q == base)  baseExposure  -= d;
      if(b == quote) quoteExposure += d;
      if(q == quote) quoteExposure -= d;
   }

   if(MaxOpenTradesTotal > 0 && openCount >= MaxOpenTradesTotal)
   {
      reason = "Max open trades reached (" + IntegerToString(openCount) + ").";
      return(false);
   }
   if(MaxSameCurrencyExposure > 0 && (MathAbs(baseExposure) > MaxSameCurrencyExposure || MathAbs(quoteExposure) > MaxSameCurrencyExposure))
   {
      reason = "Currency exposure limit: " + base + " " + IntegerToString(baseExposure) + ", " + quote + " " + IntegerToString(quoteExposure) + ".";
      return(false);
   }
   return(true);
}

string GvPrefix()
{
   return("STCF_" + IntegerToString(MagicNumber) + "_");
}

string TradeKey(string kind, int ticket, datetime openTime)
{
   return(GvPrefix() + kind + IntegerToString(ticket) + "_" + IntegerToString((long)openTime));
}

int OriginalTicketFromComment(string comment)
{
   int pos = StringFind(comment, "from #");
   if(pos < 0)
      return(0);
   return((int)StringToInteger(StringSubstr(comment, pos + 6)));
}

// Initial risk (entry to original stop) so R-multiples stay correct after the stop is moved.
double GetInitialRisk(int ticket, datetime openTime, string comment, double fallback)
{
   string name = TradeKey("R_", ticket, openTime);
   if(GlobalVariableCheck(name))
      return(GlobalVariableGet(name));

   int original = OriginalTicketFromComment(comment);
   if(original > 0)
   {
      string origName = TradeKey("R_", original, openTime);
      if(GlobalVariableCheck(origName))
      {
         double r = GlobalVariableGet(origName);
         GlobalVariableSet(name, r);
         return(r);
      }
   }

   if(fallback > 0.0)
      GlobalVariableSet(name, fallback);
   return(fallback);
}

bool IsPartialDone(int ticket, datetime openTime, string comment)
{
   if(OriginalTicketFromComment(comment) > 0)
      return(true);
   return(GlobalVariableCheck(TradeKey("P_", ticket, openTime)));
}

// Strips numbers from a log detail so similar rejections group under one diagnostic key.
string DiagnosticReason(string detail)
{
   string out = "";
   int n = StringLen(detail);
   for(int i = 0; i < n && StringLen(out) < 70; i++)
   {
      ushort c = StringGetCharacter(detail, i);
      if((c >= '0' && c <= '9') || c == '.' || c == '-')
         continue;
      if(c == '|' || c == ':')
         break;
      out += ShortToString(c);
   }
   return(StringTrimLeft(StringTrimRight(out)));
}

void CountDiagnostic(string key)
{
   int n = ArraySize(g_diagKeys);
   for(int i = 0; i < n; i++)
   {
      if(g_diagKeys[i] == key)
      {
         g_diagCounts[i]++;
         return;
      }
   }
   ArrayResize(g_diagKeys, n + 1);
   ArrayResize(g_diagCounts, n + 1);
   g_diagKeys[n] = key;
   g_diagCounts[n] = 1;
}

void PrintDiagnostics()
{
   int n = ArraySize(g_diagKeys);
   if(n == 0)
      return;
   for(int i = 0; i < n - 1; i++)
      for(int j = i + 1; j < n; j++)
         if(StringCompare(g_diagKeys[j], g_diagKeys[i]) < 0)
         {
            string k = g_diagKeys[i]; g_diagKeys[i] = g_diagKeys[j]; g_diagKeys[j] = k;
            int c = g_diagCounts[i]; g_diagCounts[i] = g_diagCounts[j]; g_diagCounts[j] = c;
         }
   Print("===== ", EA_NAME, " filter diagnostics END =====");
   for(int m = n - 1; m >= 0; m--)
      Print("  ", g_diagKeys[m], " : ", g_diagCounts[m]);
   Print("===== ", EA_NAME, " filter diagnostics =====");
}
