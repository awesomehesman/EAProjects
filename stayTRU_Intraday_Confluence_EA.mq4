#property strict
#property copyright "stayTRU"
#property link      ""
#property version   "1.00"
#property description "stayTRU Intraday Confluence EA v1.00"
#property description "Two entry modules (filtered London/Asian-range breakout + H1-trend M15 pullback)"
#property description "gated by shared regime filters (H1 EMA trend, ADX, session VWAP, spread, session time)"
#property description "with ATR risk sizing, partial close, break-even, ATR trailing and end-of-day flat."

//==================================================================
// INPUTS
//==================================================================
input string _g0 = "===== General =====";
input ENUM_TIMEFRAMES EntryTF        = PERIOD_M15;
input ENUM_TIMEFRAMES TrendTF        = PERIOD_H1;
input int    MagicNumber             = 10122026;
input string TradeComment            = "stayTRU ICE";
input bool   EnableLiveTrading       = false;   // live/demo charts: false = alerts only
input bool   TesterEnableTrading     = true;    // Strategy Tester always trades when true

input string _g1 = "===== Session clock (GMT) =====";
input int    ServerGMTOffsetHours    = 2;       // broker server time minus GMT (often 2 winter / 3 summer)
input int    AsianStartHourGMT       = 0;
input int    AsianEndHourGMT         = 7;
input int    BreakoutStartHourGMT    = 7;
input int    BreakoutEndHourGMT      = 10;
input int    PullbackStartHourGMT    = 7;
input int    PullbackEndHourGMT      = 16;
input int    NoNewTradesAfterHourGMT = 17;
input int    CloseAllHourGMT         = 20;      // flat before rollover (intraday only)
input int    FridayCloseHourGMT      = 18;

input string _g2 = "===== Regime / trend filter (TrendTF) =====";
input int    TrendFastEMA            = 50;
input int    TrendSlowEMA            = 200;
input int    TrendSlopeBars          = 3;
input bool   UseADXFilter            = true;
input int    ADXPeriod               = 14;
input double MinADX                  = 20.0;
input bool   UseVWAPFilter           = true;    // buys above / sells below session VWAP

input string _g3 = "===== Module A: Asian-range London breakout =====";
input bool   EnableBreakoutModule    = true;
input bool   BreakoutRequireTrend    = true;    // only break in the H1 trend direction
input double MinRangePips            = 15.0;
input double MaxRangePips            = 60.0;
input double MaxRangeDailyATRFrac    = 0.60;    // range must be <= this fraction of D1 ATR
input double BreakoutBufferPips      = 2.0;
input double BreakoutMinBodyRatio    = 0.50;
input double MaxBreakoutExtensionATR = 1.20;    // don't chase: close beyond range <= x * ATR
input bool   BreakoutStopAtRangeMid  = true;    // false = stop beyond opposite range edge

input string _g4 = "===== Module B: Trend pullback continuation =====";
input bool   EnablePullbackModule    = true;
input int    EntryFastEMA            = 20;
input int    EntrySlowEMA            = 50;
input int    PullbackLookbackBars    = 6;
input double PullbackTouchATR        = 0.15;    // pullback must reach fast EMA +/- x * ATR
input double MaxPenetrationATR       = 0.50;    // reject if pullback dives > x * ATR through slow EMA
input int    RSIPeriod               = 14;
input double RSIPullbackBuyLevel     = 45.0;    // RSI must have dipped to/below this in a buy pullback
input double RSIPullbackSellLevel    = 55.0;    // RSI must have risen to/above this in a sell pullback
input double TriggerMinBodyRatio     = 0.50;
input double MaxExtensionATR         = 1.00;    // trigger close must be within x * ATR of fast EMA
input int    PullbackCooldownBars    = 8;

input string _g5 = "===== Risk & exits =====";
input int    ATRPeriod               = 14;
input double RiskPercent             = 0.5;     // % of balance risked per trade
input double FixedLots               = 0.0;     // > 0 overrides risk sizing
input double StopBufferATR           = 0.20;
input double MinStopATR              = 0.60;
input double MaxStopATR              = 2.50;
input double TakeProfitR             = 2.0;     // 0 = no fixed TP (trail only)
input bool   UsePartialClose         = true;
input double PartialCloseR           = 1.0;
input double PartialClosePercent     = 50.0;
input bool   UseBreakEven            = true;
input double BreakEvenR              = 1.0;
input double BreakEvenLockPips       = 1.0;
input bool   UseATRTrailing          = true;
input double TrailStartR             = 1.5;
input double TrailATRMult            = 1.5;
input double MaxSpreadPips           = 2.5;
input double SlippagePips            = 1.5;

input string _g6 = "===== Daily protection =====";
input int    MaxTradesPerDay         = 3;
input int    MaxLosingTradesPerDay   = 2;
input double DailyMaxLossPercent     = 2.0;
input bool   CloseOnDailyLossLimit   = true;

input string _g7 = "===== Alerts & display =====";
input bool   EnablePopupAlert        = true;
input bool   EnablePushNotification  = false;
input bool   ShowPanel               = true;
input bool   DrawAsianRange          = true;

//==================================================================
// STATE
//==================================================================
string   EA_NAME          = "stayTRU Intraday Confluence";
string   GV_PREFIX        = "";
datetime g_lastBarTime    = 0;
datetime g_dayStart       = 0;
double   g_dayStartBalance = 0.0;

bool     g_rangeValid     = false;
datetime g_rangeDay       = 0;
double   g_rangeHigh      = 0.0;
double   g_rangeLow       = 0.0;
string   g_rangeNote      = "";

bool     g_breakoutBuyDone  = false;
bool     g_breakoutSellDone = false;
int      g_lastPullbackBar  = -100000;
int      g_barCounter       = 0;

int      g_trend          = 0;
string   g_trendNote      = "";
string   g_status         = "";
string   g_lastSignal     = "none";

//==================================================================
// LIFECYCLE
//==================================================================
int OnInit()
{
   GV_PREFIX = "ICE_" + IntegerToString(MagicNumber) + "_";
   Print(EA_NAME, " v1.00 initialized on ", _Symbol, " | Entry TF ", TfName(EntryTF),
         " | Trend TF ", TfName(TrendTF), " | Trading: ", TradingEnabled() ? "ON" : "alerts only");
   return(INIT_SUCCEEDED);
}

void OnDeinit(const int reason)
{
   Comment("");
}

void OnTick()
{
   ResetDailyStateIfNeeded();
   ManageOpenTrades();
   EnforceSessionAndDailyExits();

   datetime barTime = iTime(_Symbol, EntryTF, 0);
   if(barTime <= 0 || barTime == g_lastBarTime)
      return;

   g_lastBarTime = barTime;
   g_barCounter++;

   UpdateAsianRange();
   g_trend = GetTrendDirection(g_trendNote);
   EvaluateSignals();
   UpdatePanel();
}

//==================================================================
// SIGNAL EVALUATION
//==================================================================
void EvaluateSignals()
{
   string block = "";
   if(!CanOpenNewTrade(block))
   {
      g_status = block;
      return;
   }

   double stopLoss = 0.0;
   string tag = "";
   int signal = 0;

   if(EnableBreakoutModule)
      signal = CheckBreakoutSignal(stopLoss, tag);

   if(signal == 0 && EnablePullbackModule)
      signal = CheckPullbackSignal(stopLoss, tag);

   if(signal == 0)
   {
      g_status = "Scanning";
      return;
   }

   if(OpenTrade(signal, stopLoss, tag))
   {
      if(tag == "LBO")
      {
         if(signal > 0) g_breakoutBuyDone = true;
         else           g_breakoutSellDone = true;
      }
      else
         g_lastPullbackBar = g_barCounter;
   }
}

// Module A: London breakout of the Asian range, filtered by width, trend, VWAP and candle quality.
int CheckBreakoutSignal(double &stopLoss, string &tag)
{
   if(!g_rangeValid)
      return(0);

   int hour = GmtHour(TimeCurrent());
   if(!InHourWindow(hour, BreakoutStartHourGMT, BreakoutEndHourGMT))
      return(0);

   double pip   = Pip();
   double atr   = iATR(_Symbol, EntryTF, ATRPeriod, 1);
   double atrD1 = iATR(_Symbol, PERIOD_D1, ATRPeriod, 1);
   if(atr <= 0.0)
      return(0);

   double width = g_rangeHigh - g_rangeLow;
   double widthPips = width / pip;
   if(widthPips < MinRangePips || widthPips > MaxRangePips)
      return(0);
   if(atrD1 > 0.0 && width > MaxRangeDailyATRFrac * atrD1)
      return(0);

   double o1 = iOpen(_Symbol, EntryTF, 1);
   double c1 = iClose(_Symbol, EntryTF, 1);
   double h1 = iHigh(_Symbol, EntryTF, 1);
   double l1 = iLow(_Symbol, EntryTF, 1);
   double c2 = iClose(_Symbol, EntryTF, 2);
   double candleRange = h1 - l1;
   if(candleRange <= 0.0)
      return(0);
   double bodyRatio = MathAbs(c1 - o1) / candleRange;
   double buffer = BreakoutBufferPips * pip;
   double mid = (g_rangeHigh + g_rangeLow) / 2.0;
   double vwap = SessionVWAP();

   // Bullish breakout
   if(!g_breakoutBuyDone
      && c1 > g_rangeHigh + buffer && c2 <= g_rangeHigh + buffer
      && c1 > o1 && bodyRatio >= BreakoutMinBodyRatio
      && (c1 - g_rangeHigh) <= MaxBreakoutExtensionATR * atr
      && (!BreakoutRequireTrend || g_trend > 0)
      && (!UseVWAPFilter || vwap <= 0.0 || c1 > vwap))
   {
      stopLoss = (BreakoutStopAtRangeMid ? mid : g_rangeLow) - StopBufferATR * atr;
      tag = "LBO";
      return(1);
   }

   // Bearish breakout
   if(!g_breakoutSellDone
      && c1 < g_rangeLow - buffer && c2 >= g_rangeLow - buffer
      && c1 < o1 && bodyRatio >= BreakoutMinBodyRatio
      && (g_rangeLow - c1) <= MaxBreakoutExtensionATR * atr
      && (!BreakoutRequireTrend || g_trend < 0)
      && (!UseVWAPFilter || vwap <= 0.0 || c1 < vwap))
   {
      stopLoss = (BreakoutStopAtRangeMid ? mid : g_rangeHigh) + StopBufferATR * atr;
      tag = "LBO";
      return(-1);
   }

   return(0);
}

// Module B: H1 trend + M15 pullback to the fast EMA with RSI reset, then a momentum trigger candle.
int CheckPullbackSignal(double &stopLoss, string &tag)
{
   if(g_trend == 0)
      return(0);
   if(g_barCounter - g_lastPullbackBar < PullbackCooldownBars)
      return(0);

   int hour = GmtHour(TimeCurrent());
   if(!InHourWindow(hour, PullbackStartHourGMT, PullbackEndHourGMT))
      return(0);

   double atr = iATR(_Symbol, EntryTF, ATRPeriod, 1);
   if(atr <= 0.0)
      return(0);

   double emaF1 = iMA(_Symbol, EntryTF, EntryFastEMA, 0, MODE_EMA, PRICE_CLOSE, 1);
   double emaS1 = iMA(_Symbol, EntryTF, EntrySlowEMA, 0, MODE_EMA, PRICE_CLOSE, 1);
   double o1 = iOpen(_Symbol, EntryTF, 1);
   double c1 = iClose(_Symbol, EntryTF, 1);
   double h1 = iHigh(_Symbol, EntryTF, 1);
   double l1 = iLow(_Symbol, EntryTF, 1);
   double h2 = iHigh(_Symbol, EntryTF, 2);
   double l2 = iLow(_Symbol, EntryTF, 2);
   double candleRange = h1 - l1;
   if(candleRange <= 0.0)
      return(0);
   double bodyRatio = MathAbs(c1 - o1) / candleRange;
   double rsi1 = iRSI(_Symbol, EntryTF, RSIPeriod, PRICE_CLOSE, 1);
   double vwap = SessionVWAP();

   bool touched = false;
   double rsiMin = 100.0, rsiMax = 0.0;
   double lowest = l1, highest = h1;

   for(int i = 2; i <= PullbackLookbackBars + 1; i++)
   {
      double ef = iMA(_Symbol, EntryTF, EntryFastEMA, 0, MODE_EMA, PRICE_CLOSE, i);
      double lo = iLow(_Symbol, EntryTF, i);
      double hi = iHigh(_Symbol, EntryTF, i);
      double r  = iRSI(_Symbol, EntryTF, RSIPeriod, PRICE_CLOSE, i);

      if(g_trend > 0 && lo <= ef + PullbackTouchATR * atr) touched = true;
      if(g_trend < 0 && hi >= ef - PullbackTouchATR * atr) touched = true;
      if(r < rsiMin) rsiMin = r;
      if(r > rsiMax) rsiMax = r;
      if(lo < lowest) lowest = lo;
      if(hi > highest) highest = hi;
   }

   if(!touched)
      return(0);

   if(g_trend > 0)
   {
      if(emaF1 <= emaS1)                               return(0);
      if(rsiMin > RSIPullbackBuyLevel)                 return(0);
      if(lowest < emaS1 - MaxPenetrationATR * atr)     return(0);
      if(!(c1 > o1 && c1 > h2 && c1 > emaF1))          return(0);
      if(bodyRatio < TriggerMinBodyRatio || rsi1 < 50) return(0);
      if(c1 - emaF1 > MaxExtensionATR * atr)           return(0);
      if(UseVWAPFilter && vwap > 0.0 && c1 <= vwap)    return(0);

      stopLoss = lowest - StopBufferATR * atr;
      tag = "PB";
      return(1);
   }

   if(emaF1 >= emaS1)                               return(0);
   if(rsiMax < RSIPullbackSellLevel)                return(0);
   if(highest > emaS1 + MaxPenetrationATR * atr)    return(0);
   if(!(c1 < o1 && c1 < l2 && c1 < emaF1))          return(0);
   if(bodyRatio < TriggerMinBodyRatio || rsi1 > 50) return(0);
   if(emaF1 - c1 > MaxExtensionATR * atr)           return(0);
   if(UseVWAPFilter && vwap > 0.0 && c1 >= vwap)    return(0);

   stopLoss = highest + StopBufferATR * atr;
   tag = "PB";
   return(-1);
}

//==================================================================
// REGIME / CONTEXT
//==================================================================
int GetTrendDirection(string &note)
{
   double fast    = iMA(_Symbol, TrendTF, TrendFastEMA, 0, MODE_EMA, PRICE_CLOSE, 1);
   double fastOld = iMA(_Symbol, TrendTF, TrendFastEMA, 0, MODE_EMA, PRICE_CLOSE, 1 + TrendSlopeBars);
   double slow    = iMA(_Symbol, TrendTF, TrendSlowEMA, 0, MODE_EMA, PRICE_CLOSE, 1);
   double close1  = iClose(_Symbol, TrendTF, 1);

   if(fast <= 0.0 || slow <= 0.0)
   {
      note = "No trend data";
      return(0);
   }

   int dir = 0;
   if(fast > slow && fast > fastOld && close1 > slow) dir = 1;
   if(fast < slow && fast < fastOld && close1 < slow) dir = -1;

   if(dir != 0 && UseADXFilter)
   {
      double adx = iADX(_Symbol, TrendTF, ADXPeriod, PRICE_CLOSE, MODE_MAIN, 1);
      double pdi = iADX(_Symbol, TrendTF, ADXPeriod, PRICE_CLOSE, MODE_PLUSDI, 1);
      double mdi = iADX(_Symbol, TrendTF, ADXPeriod, PRICE_CLOSE, MODE_MINUSDI, 1);
      if(adx < MinADX || (dir > 0 && pdi <= mdi) || (dir < 0 && mdi <= pdi))
      {
         note = "Range/weak (ADX " + DoubleToString(adx, 1) + ")";
         return(0);
      }
      note = (dir > 0 ? "UP" : "DOWN") + " (ADX " + DoubleToString(adx, 1) + ")";
      return(dir);
   }

   note = (dir > 0 ? "UP" : (dir < 0 ? "DOWN" : "Neutral"));
   return(dir);
}

void UpdateAsianRange()
{
   datetime now = TimeCurrent();
   datetime dayStart = GmtDayStartInServer(now);
   datetime rangeStart = dayStart + AsianStartHourGMT * 3600;
   datetime rangeEnd   = dayStart + AsianEndHourGMT * 3600;
   if(AsianStartHourGMT > AsianEndHourGMT)
      rangeStart -= 86400;

   if(now < rangeEnd)
   {
      g_rangeValid = false;
      g_rangeNote = "Building";
      return;
   }

   if(g_rangeDay == dayStart)
      return;

   g_rangeDay = dayStart;
   g_rangeValid = false;

   double hi = 0.0, lo = DBL_MAX;
   int count = 0;
   for(int i = 1; i < 500; i++)
   {
      datetime t = iTime(_Symbol, EntryTF, i);
      if(t <= 0 || t < rangeStart)
         break;
      if(t >= rangeEnd)
         continue;
      double bh = iHigh(_Symbol, EntryTF, i);
      double bl = iLow(_Symbol, EntryTF, i);
      if(bh > hi) hi = bh;
      if(bl < lo) lo = bl;
      count++;
   }

   int expected = (int)((rangeEnd - rangeStart) / PeriodSeconds(EntryTF));
   if(count == 0 || count < expected * 0.6)
   {
      g_rangeNote = "Incomplete data";
      return;
   }

   g_rangeHigh = hi;
   g_rangeLow  = lo;
   g_rangeValid = true;
   g_rangeNote = DoubleToString((hi - lo) / Pip(), 1) + " pips";

   if(DrawAsianRange)
   {
      string name = "ICE_ASIA_" + TimeToString(dayStart, TIME_DATE);
      if(ObjectFind(0, name) < 0)
      {
         ObjectCreate(0, name, OBJ_RECTANGLE, 0, rangeStart, hi, rangeEnd, lo);
         ObjectSetInteger(0, name, OBJPROP_COLOR, clrDarkSlateGray);
         ObjectSetInteger(0, name, OBJPROP_BACK, true);
         ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      }
   }
}

// Volume-weighted average price since the GMT day open (tick volume based).
double SessionVWAP()
{
   datetime dayStart = GmtDayStartInServer(TimeCurrent());
   double pv = 0.0, vol = 0.0;
   for(int i = 1; i < 500; i++)
   {
      datetime t = iTime(_Symbol, EntryTF, i);
      if(t <= 0 || t < dayStart)
         break;
      double v  = (double)iVolume(_Symbol, EntryTF, i);
      double tp = (iHigh(_Symbol, EntryTF, i) + iLow(_Symbol, EntryTF, i) + iClose(_Symbol, EntryTF, i)) / 3.0;
      pv  += tp * v;
      vol += v;
   }
   if(vol <= 0.0)
      return(0.0);
   return(pv / vol);
}

//==================================================================
// GATES
//==================================================================
bool CanOpenNewTrade(string &reason)
{
   if(CountOpenPositions() > 0)
   {
      reason = "Position open";
      return(false);
   }

   datetime now = TimeCurrent();
   int hour = GmtHour(now);
   if(!InHourWindow(hour, AsianEndHourGMT, NoNewTradesAfterHourGMT))
   {
      reason = "Outside trading hours";
      return(false);
   }
   if(TimeDayOfWeek(now - ServerGMTOffsetHours * 3600) == 5 && hour >= FridayCloseHourGMT - 2)
   {
      reason = "Friday cutoff";
      return(false);
   }

   double spread = (Ask - Bid) / Pip();
   if(spread > MaxSpreadPips)
   {
      reason = "Spread " + DoubleToString(spread, 1) + " pips";
      return(false);
   }

   int tradesToday = 0, lossesToday = 0;
   double realized = 0.0;
   GetTodayStats(tradesToday, lossesToday, realized);

   if(tradesToday >= MaxTradesPerDay)
   {
      reason = "Max trades today";
      return(false);
   }
   if(lossesToday >= MaxLosingTradesPerDay)
   {
      reason = "Max losers today";
      return(false);
   }
   if(DailyLossLimitHit())
   {
      reason = "Daily loss limit";
      return(false);
   }
   return(true);
}

bool DailyLossLimitHit()
{
   if(DailyMaxLossPercent <= 0.0 || g_dayStartBalance <= 0.0)
      return(false);

   int t = 0, l = 0;
   double realized = 0.0;
   GetTodayStats(t, l, realized);
   double total = realized + FloatingProfit();
   return(total <= -DailyMaxLossPercent / 100.0 * g_dayStartBalance);
}

void GetTodayStats(int &trades, int &losses, double &realized)
{
   trades = 0;
   losses = 0;
   realized = 0.0;

   for(int i = OrdersHistoryTotal() - 1; i >= 0; i--)
   {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_HISTORY))
         continue;
      if(OrderMagicNumber() != MagicNumber || OrderSymbol() != _Symbol)
         continue;
      if(OrderType() != OP_BUY && OrderType() != OP_SELL)
         continue;
      if(OrderCloseTime() < g_dayStart)
         continue;

      double pnl = OrderProfit() + OrderSwap() + OrderCommission();
      realized += pnl;

      bool isRemainder = StringFind(OrderComment(), "from #") >= 0;
      if(!isRemainder && OrderOpenTime() >= g_dayStart)
         trades++;
      if(pnl < 0.0)
         losses++;
   }

   for(int j = OrdersTotal() - 1; j >= 0; j--)
   {
      if(!OrderSelect(j, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderMagicNumber() != MagicNumber || OrderSymbol() != _Symbol)
         continue;
      if(StringFind(OrderComment(), "from #") >= 0)
         continue;   // remainder of a partially closed trade already counted in history
      if(OrderOpenTime() >= g_dayStart)
         trades++;
   }
}

void ResetDailyStateIfNeeded()
{
   datetime dayStart = GmtDayStartInServer(TimeCurrent());
   if(dayStart == g_dayStart)
      return;

   g_dayStart = dayStart;
   g_dayStartBalance = AccountBalance();
   g_breakoutBuyDone = false;
   g_breakoutSellDone = false;
}

void EnforceSessionAndDailyExits()
{
   if(CountOpenPositions() == 0)
      return;

   datetime now = TimeCurrent();
   int hour = GmtHour(now);
   int dow = TimeDayOfWeek(now - ServerGMTOffsetHours * 3600);

   if(hour >= CloseAllHourGMT)
   {
      CloseAllPositions("End of intraday session");
      return;
   }
   if(dow == 5 && hour >= FridayCloseHourGMT)
   {
      CloseAllPositions("Friday close");
      return;
   }
   if(CloseOnDailyLossLimit && DailyLossLimitHit())
      CloseAllPositions("Daily loss limit");
}

//==================================================================
// EXECUTION
//==================================================================
bool TradingEnabled()
{
   if(IsTesting())
      return(TesterEnableTrading);
   return(EnableLiveTrading);
}

bool OpenTrade(int direction, double stopLoss, string tag)
{
   RefreshRates();
   double atr = iATR(_Symbol, EntryTF, ATRPeriod, 1);
   double price = (direction > 0) ? Ask : Bid;
   double stopDist = MathAbs(price - stopLoss);

   if(atr <= 0.0)
      return(false);

   if((direction > 0 && stopLoss >= price) || (direction < 0 && stopLoss <= price))
   {
      g_status = tag + " rejected: stop on wrong side";
      return(false);
   }

   if(stopDist < MinStopATR * atr)
   {
      stopDist = MinStopATR * atr;
      stopLoss = (direction > 0) ? price - stopDist : price + stopDist;
   }
   if(stopDist > MaxStopATR * atr)
   {
      g_status = tag + " rejected: stop " + DoubleToString(stopDist / Pip(), 1) + " pips > max";
      return(false);
   }

   double minStop = MarketInfo(_Symbol, MODE_STOPLEVEL) * Point;
   if(stopDist <= minStop)
   {
      g_status = tag + " rejected: inside broker stop level";
      return(false);
   }

   double takeProfit = 0.0;
   if(TakeProfitR > 0.0)
      takeProfit = (direction > 0) ? price + stopDist * TakeProfitR : price - stopDist * TakeProfitR;

   stopLoss = NormalizeDouble(stopLoss, Digits);
   takeProfit = NormalizeDouble(takeProfit, Digits);

   string dirText = (direction > 0) ? "BUY" : "SELL";
   string module = (tag == "LBO") ? "London breakout" : "Trend pullback";
   string msg = EA_NAME + " | " + _Symbol + " " + dirText + " (" + module + ") @ " + DoubleToString(price, Digits)
              + " SL " + DoubleToString(stopLoss, Digits) + " TP " + DoubleToString(takeProfit, Digits)
              + " | Risk " + DoubleToString(stopDist / Pip(), 1) + " pips | Trend " + g_trendNote;
   g_lastSignal = dirText + " " + tag + " " + TimeToString(TimeCurrent(), TIME_DATE | TIME_MINUTES);
   SendAlert(msg);

   if(!TradingEnabled())
   {
      g_status = "Signal (alert only)";
      return(true);
   }

   double lots = CalculateLots(stopDist);
   if(lots <= 0.0)
   {
      g_status = "Lot size too small for risk settings";
      return(false);
   }

   int slippage = (int)MathRound(SlippagePips * Pip() / Point);
   int type = (direction > 0) ? OP_BUY : OP_SELL;
   int ticket = OrderSend(_Symbol, type, lots, price, slippage, stopLoss, takeProfit,
                          TradeComment + " " + tag, MagicNumber, 0, (direction > 0) ? clrLime : clrRed);
   if(ticket < 0)
   {
      Print(EA_NAME, " OrderSend failed. Error ", GetLastError(), " | ", msg);
      g_status = "OrderSend failed";
      return(false);
   }

   GlobalVariableSet(GV_PREFIX + "R_" + IntegerToString(ticket), stopDist);
   Print(EA_NAME, " opened #", ticket, " ", DoubleToString(lots, 2), " lots | ", msg);
   g_status = "Opened " + dirText + " " + tag;
   return(true);
}

double CalculateLots(double stopDist)
{
   double minLot  = MarketInfo(_Symbol, MODE_MINLOT);
   double maxLot  = MarketInfo(_Symbol, MODE_MAXLOT);
   double lotStep = MarketInfo(_Symbol, MODE_LOTSTEP);
   double lots;

   if(FixedLots > 0.0)
      lots = FixedLots;
   else
   {
      double tickValue = MarketInfo(_Symbol, MODE_TICKVALUE);
      double tickSize  = MarketInfo(_Symbol, MODE_TICKSIZE);
      if(tickValue <= 0.0 || tickSize <= 0.0 || stopDist <= 0.0)
         return(0.0);
      double riskMoney = AccountBalance() * RiskPercent / 100.0;
      double lossPerLot = stopDist / tickSize * tickValue;
      lots = riskMoney / lossPerLot;
   }

   if(lotStep > 0.0)
      lots = MathFloor(lots / lotStep) * lotStep;
   if(lots < minLot)
      return(0.0);
   if(lots > maxLot)
      lots = maxLot;
   return(NormalizeDouble(lots, 2));
}

//==================================================================
// TRADE MANAGEMENT
//==================================================================
void ManageOpenTrades()
{
   double atr = iATR(_Symbol, EntryTF, ATRPeriod, 1);
   double pip = Pip();

   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderMagicNumber() != MagicNumber || OrderSymbol() != _Symbol)
         continue;

      int type = OrderType();
      if(type != OP_BUY && type != OP_SELL)
         continue;

      int ticket = OrderTicket();
      double openPrice = OrderOpenPrice();
      double sl = OrderStopLoss();
      double tp = OrderTakeProfit();
      string comment = OrderComment();
      double risk = GetInitialRisk(ticket, comment, openPrice, sl, atr);
      if(risk <= 0.0)
         continue;

      RefreshRates();
      double price = (type == OP_BUY) ? Bid : Ask;
      double profitDist = (type == OP_BUY) ? price - openPrice : openPrice - price;
      double rNow = profitDist / risk;

      // 1) Partial close
      if(UsePartialClose && rNow >= PartialCloseR && !IsPartialDone(ticket, comment))
      {
         double minLot = MarketInfo(_Symbol, MODE_MINLOT);
         double step = MarketInfo(_Symbol, MODE_LOTSTEP);
         double closeLots = OrderLots() * PartialClosePercent / 100.0;
         if(step > 0.0)
            closeLots = MathFloor(closeLots / step) * step;
         closeLots = NormalizeDouble(closeLots, 2);

         if(closeLots >= minLot && OrderLots() - closeLots >= minLot)
         {
            int slippage = (int)MathRound(SlippagePips * pip / Point);
            if(OrderClose(ticket, closeLots, price, slippage, clrYellow))
            {
               GlobalVariableSet(GV_PREFIX + "P_" + IntegerToString(ticket), 1.0);
               Print(EA_NAME, " partial close #", ticket, " ", DoubleToString(closeLots, 2), " lots at ", DoubleToString(rNow, 2), "R");
               continue;   // remainder gets a new ticket; managed on the next tick
            }
         }
         else
            GlobalVariableSet(GV_PREFIX + "P_" + IntegerToString(ticket), 1.0);  // too small to split
      }

      double newSL = sl;

      // 2) Break-even
      if(UseBreakEven && rNow >= BreakEvenR)
      {
         double be = (type == OP_BUY) ? openPrice + BreakEvenLockPips * pip : openPrice - BreakEvenLockPips * pip;
         if(type == OP_BUY && (newSL == 0.0 || be > newSL)) newSL = be;
         if(type == OP_SELL && (newSL == 0.0 || be < newSL)) newSL = be;
      }

      // 3) ATR trailing
      if(UseATRTrailing && atr > 0.0 && rNow >= TrailStartR)
      {
         double trail = (type == OP_BUY) ? price - TrailATRMult * atr : price + TrailATRMult * atr;
         if(type == OP_BUY && trail > newSL) newSL = trail;
         if(type == OP_SELL && (newSL == 0.0 || trail < newSL)) newSL = trail;
      }

      newSL = NormalizeDouble(newSL, Digits);
      bool improves = (type == OP_BUY) ? (newSL > sl + Point / 2.0) : (sl == 0.0 || newSL < sl - Point / 2.0);
      if(newSL > 0.0 && improves)
      {
         double minStop = MarketInfo(_Symbol, MODE_STOPLEVEL) * Point;
         bool validDistance = (type == OP_BUY) ? (price - newSL > minStop) : (newSL - price > minStop);
         if(validDistance && !OrderModify(ticket, openPrice, newSL, tp, 0, clrDodgerBlue))
            Print(EA_NAME, " OrderModify failed #", ticket, " error ", GetLastError());
      }
   }
}

double GetInitialRisk(int ticket, string comment, double openPrice, double sl, double atr)
{
   string name = GV_PREFIX + "R_" + IntegerToString(ticket);
   if(GlobalVariableCheck(name))
      return(GlobalVariableGet(name));

   int original = OriginalTicketFromComment(comment);
   if(original > 0)
   {
      string origName = GV_PREFIX + "R_" + IntegerToString(original);
      if(GlobalVariableCheck(origName))
      {
         double r = GlobalVariableGet(origName);
         GlobalVariableSet(name, r);
         return(r);
      }
   }

   if(sl > 0.0 && MathAbs(openPrice - sl) > 0.0)
      return(MathAbs(openPrice - sl));
   return(atr);
}

bool IsPartialDone(int ticket, string comment)
{
   if(OriginalTicketFromComment(comment) > 0)
      return(true);
   return(GlobalVariableCheck(GV_PREFIX + "P_" + IntegerToString(ticket)));
}

int OriginalTicketFromComment(string comment)
{
   int pos = StringFind(comment, "from #");
   if(pos < 0)
      return(0);
   return((int)StringToInteger(StringSubstr(comment, pos + 6)));
}

int CountOpenPositions()
{
   int count = 0;
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderMagicNumber() == MagicNumber && OrderSymbol() == _Symbol
         && (OrderType() == OP_BUY || OrderType() == OP_SELL))
         count++;
   }
   return(count);
}

double FloatingProfit()
{
   double total = 0.0;
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderMagicNumber() == MagicNumber && OrderSymbol() == _Symbol)
         total += OrderProfit() + OrderSwap() + OrderCommission();
   }
   return(total);
}

void CloseAllPositions(string reason)
{
   int slippage = (int)MathRound(SlippagePips * Pip() / Point);
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderMagicNumber() != MagicNumber || OrderSymbol() != _Symbol)
         continue;

      RefreshRates();
      double price = (OrderType() == OP_BUY) ? Bid : Ask;
      if(OrderType() == OP_BUY || OrderType() == OP_SELL)
      {
         if(OrderClose(OrderTicket(), OrderLots(), price, slippage, clrOrange))
            Print(EA_NAME, " closed #", OrderTicket(), " | ", reason);
         else
            Print(EA_NAME, " close failed #", OrderTicket(), " error ", GetLastError());
      }
   }
}

//==================================================================
// UTILITIES
//==================================================================
double Pip()
{
   if(Digits == 3 || Digits == 5)
      return(Point * 10.0);
   return(Point);
}

int GmtHour(datetime serverTime)
{
   return(TimeHour(serverTime - ServerGMTOffsetHours * 3600));
}

datetime GmtDayStartInServer(datetime serverTime)
{
   long offset = (long)ServerGMTOffsetHours * 3600;
   long gmt = (long)serverTime - offset;
   long gmtDayStart = gmt - (gmt % 86400);
   return((datetime)(gmtDayStart + offset));
}

bool InHourWindow(int hour, int startHour, int endHour)
{
   if(startHour <= endHour)
      return(hour >= startHour && hour < endHour);
   return(hour >= startHour || hour < endHour);
}

void SendAlert(string msg)
{
   if(IsTesting())
   {
      Print(msg);
      return;
   }
   if(EnablePopupAlert)
      Alert(msg);
   if(EnablePushNotification)
      SendNotification(msg);
}

void UpdatePanel()
{
   if(!ShowPanel)
      return;

   int t = 0, l = 0;
   double realized = 0.0;
   GetTodayStats(t, l, realized);

   string text = EA_NAME + " v1.00  [" + (TradingEnabled() ? "TRADING" : "ALERTS ONLY") + "]\n"
               + "Trend (" + TfName(TrendTF) + "): " + g_trendNote + "\n"
               + "Asian range: " + (g_rangeValid ? DoubleToString(g_rangeLow, Digits) + " - " + DoubleToString(g_rangeHigh, Digits) + " (" + g_rangeNote + ")" : g_rangeNote) + "\n"
               + "Session VWAP: " + DoubleToString(SessionVWAP(), Digits) + "\n"
               + "Today: trades " + IntegerToString(t) + "/" + IntegerToString(MaxTradesPerDay)
               + " | losers " + IntegerToString(l) + " | P/L " + DoubleToString(realized + FloatingProfit(), 2) + "\n"
               + "Status: " + g_status + "\n"
               + "Last signal: " + g_lastSignal;
   Comment(text);
}

string TfName(int tf)
{
   switch(tf)
   {
      case PERIOD_M1:  return("M1");
      case PERIOD_M5:  return("M5");
      case PERIOD_M15: return("M15");
      case PERIOD_M30: return("M30");
      case PERIOD_H1:  return("H1");
      case PERIOD_H4:  return("H4");
      case PERIOD_D1:  return("D1");
   }
   return(IntegerToString(tf));
}
