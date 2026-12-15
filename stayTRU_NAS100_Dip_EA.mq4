#property strict
#property copyright "stayTRU"
#property link      ""
#property version   "1.00"
#property description "stayTRU NAS100 Dip EA v1.00: long-only daily mean reversion for the Nasdaq 100. Buys a weak daily close (IBS) while the index is above its 200-day average, exits on the first close above the prior day's high. Attach to a NAS100 / US100 / USTEC / T100 D1 chart."

//--- Strategy (published Internal Bar Strength / Connors-style rules; not optimised)
input int    TrendSMAPeriod          = 200;    // only buy while the Daily close is above this average (no dip buying in bear markets)
input double IBSEntryMax             = 0.20;   // IBS = (close - low) / (high - low); buy when the day closed in its bottom 20%
input bool   ExitAbovePrevHigh       = true;   // exit when a Daily close is above the previous day's high

//--- Risk
input double ExposurePercent         = 100.0;  // position size: notional value as % of equity (100 = 1:1, no leverage)
input double StopATRMult             = 4.0;    // emergency stop: x * ATR(D1) below entry (about 6% at normal volatility)
input int    StopATRPeriod           = 14;
input int    MaxDaysInTrade          = 0;      // 0 = off; otherwise close after this many Daily bars
input double MaxSpreadBp             = 5.0;    // live only: skip entry while spread > x basis points of price (12.5 points at 25,000; normal is 1-3)
input int    EntryWindowHours        = 6;      // keep retrying the entry this many hours into the new Daily bar if spread is too wide

//--- Execution
input bool   EnableTradeExecution    = true;   // places real orders on the account the EA is attached to
input int    MagicNumber             = 27052029;
input string TradeComment            = "stayTRU NAS100";
input int    SlippagePoints          = 30;

//--- Alerts
input bool   EnablePopupAlert        = true;
input bool   EnablePushNotification  = true;
input bool   EnableEmailAlert        = false;
input bool   EnableSoundAlert        = true;
input string SoundFile               = "alert.wav";

string   EA_NAME = "stayTRU NAS100 Dip EA";
datetime g_lastDailyBar = 0;
datetime g_entryDoneFor = 0;
bool     g_entryPending = false;

int OnInit()
{
   if(!IsSupportedSymbol(Symbol()))
   {
      Print(EA_NAME, ": ", Symbol(), " is not a Nasdaq 100 symbol (expected NAS100 / US100 / USTEC / T100 / NDX). EA disabled.");
      return(INIT_PARAMETERS_INCORRECT);
   }
   Print(EA_NAME, " v1.00 initialized on ", Symbol(),
         " | contract value per 1 lot per point: ", DoubleToString(PointValuePerLot(), 4), " ", AccountCurrency(),
         " | min lot ", DoubleToString(MarketInfo(Symbol(), MODE_MINLOT), 2),
         " | swap long ", DoubleToString(MarketInfo(Symbol(), MODE_SWAPLONG), 2),
         " | trade execution: ", (EnableTradeExecution || IsTesting()) ? "enabled" : "disabled");
   return(INIT_SUCCEEDED);
}

void OnTick()
{
   datetime d0 = iTime(Symbol(), PERIOD_D1, 0);
   if(d0 == 0 || iBars(Symbol(), PERIOD_D1) < TrendSMAPeriod + 5)
      return;

   if(d0 != g_lastDailyBar)
   {
      g_lastDailyBar = d0;
      OnNewDailyBar();
   }

   if(g_entryPending)
      TryEntry();
}

// Runs once per Daily bar, on the first tick after the previous day closed.
void OnNewDailyBar()
{
   g_entryPending = false;
   int ticket = FindOpenTicket();

   if(ticket > 0)
   {
      if(ShouldExit(ticket))
         CloseTicket(ticket);
      return;
   }

   if(EntrySignal())
   {
      g_entryPending = true;
      SendAlert("BUY signal: IBS " + DoubleToString(IBS(1), 2) + " below " + DoubleToString(IBSEntryMax, 2) +
                ", close above SMA" + IntegerToString(TrendSMAPeriod) + ".");
   }
}

bool EntrySignal()
{
   double close1 = iClose(Symbol(), PERIOD_D1, 1);
   double sma    = iMA(Symbol(), PERIOD_D1, TrendSMAPeriod, 0, MODE_SMA, PRICE_CLOSE, 1);
   if(close1 <= 0.0 || sma <= 0.0)
      return(false);
   return(close1 > sma && IBS(1) < IBSEntryMax);
}

double IBS(int shift)
{
   double h = iHigh(Symbol(), PERIOD_D1, shift);
   double l = iLow(Symbol(), PERIOD_D1, shift);
   double c = iClose(Symbol(), PERIOD_D1, shift);
   if(h - l <= 0.0)
      return(0.5);
   return((c - l) / (h - l));
}

bool ShouldExit(int ticket)
{
   if(!OrderSelect(ticket, SELECT_BY_TICKET))
      return(false);

   if(ExitAbovePrevHigh && iClose(Symbol(), PERIOD_D1, 1) > iHigh(Symbol(), PERIOD_D1, 2))
   {
      Print(EA_NAME, ": exit - Daily close ", DoubleToString(iClose(Symbol(), PERIOD_D1, 1), Digits),
            " above previous high ", DoubleToString(iHigh(Symbol(), PERIOD_D1, 2), Digits));
      return(true);
   }

   if(MaxDaysInTrade > 0)
   {
      int barsHeld = iBarShift(Symbol(), PERIOD_D1, OrderOpenTime());
      if(barsHeld >= MaxDaysInTrade)
      {
         Print(EA_NAME, ": exit - held ", barsHeld, " Daily bars");
         return(true);
      }
   }
   return(false);
}

void TryEntry()
{
   if(TimeCurrent() - g_lastDailyBar > EntryWindowHours * 3600)
   {
      Print(EA_NAME, ": entry window expired (spread stayed above ", DoubleToString(MaxSpreadBp, 1), " bp)");
      g_entryPending = false;
      return;
   }
   if(FindOpenTicket() > 0)
   {
      g_entryPending = false;
      return;
   }

   double spreadBp = (Ask - Bid) / Bid * 10000.0;
   if(!IsTesting() && spreadBp > MaxSpreadBp)
      return;   // retry on later ticks (tester: fixed spread is charged, gate skipped)

   g_entryPending = false;
   if(!EnableTradeExecution && !IsTesting())
      return;

   double atr = iATR(Symbol(), PERIOD_D1, StopATRPeriod, 1);
   double sl  = (StopATRMult > 0.0 && atr > 0.0) ? NormalizeDouble(Ask - StopATRMult * atr, Digits) : 0.0;
   double lots = LotsForExposure();
   if(lots <= 0.0)
   {
      Print(EA_NAME, ": equity too small for the minimum lot at ", DoubleToString(ExposurePercent, 0), "% exposure - no trade");
      return;
   }

   RefreshRates();
   int ticket = OrderSend(Symbol(), OP_BUY, lots, Ask, SlippagePoints, sl, 0, TradeComment, MagicNumber, 0, clrLime);
   if(ticket < 0)
      Print(EA_NAME, ": OrderSend failed, error ", GetLastError());
   else
      Print(EA_NAME, ": BUY ", DoubleToString(lots, 2), " lots at ", DoubleToString(Ask, Digits), " stop ", DoubleToString(sl, Digits));
}

// Account-currency value of a 1-point move for 1 lot.
double PointValuePerLot()
{
   double tickValue = MarketInfo(Symbol(), MODE_TICKVALUE);
   double tickSize  = MarketInfo(Symbol(), MODE_TICKSIZE);
   if(tickSize <= 0.0)
      return(0.0);
   return(tickValue / tickSize);
}

double LotsForExposure()
{
   double notionalPerLot = Ask * PointValuePerLot();
   if(notionalPerLot <= 0.0)
      return(0.0);

   double lots    = AccountEquity() * ExposurePercent / 100.0 / notionalPerLot;
   double step    = MarketInfo(Symbol(), MODE_LOTSTEP);
   double minLot  = MarketInfo(Symbol(), MODE_MINLOT);
   double maxLot  = MarketInfo(Symbol(), MODE_MAXLOT);
   if(step > 0.0)
      lots = MathFloor(lots / step) * step;
   if(lots < minLot)
      return(0.0);
   return(MathMin(lots, maxLot));
}

int FindOpenTicket()
{
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderSymbol() == Symbol() && OrderMagicNumber() == MagicNumber && OrderType() == OP_BUY)
         return(OrderTicket());
   }
   return(0);
}

void CloseTicket(int ticket)
{
   for(int attempt = 0; attempt < 3; attempt++)
   {
      RefreshRates();
      if(!OrderSelect(ticket, SELECT_BY_TICKET))
         return;
      if(OrderClose(ticket, OrderLots(), Bid, SlippagePoints, clrRed))
      {
         SendAlert("EXIT: closed at " + DoubleToString(Bid, Digits) + ", profit " + DoubleToString(OrderProfit() + OrderSwap(), 2));
         return;
      }
      Print(EA_NAME, ": OrderClose failed, error ", GetLastError());
      Sleep(500);
   }
}

// Accepts common broker names for the Nasdaq 100 CFD, with any suffix.
bool IsSupportedSymbol(string symbol)
{
   string s = symbol;
   StringToUpper(s);
   string names[] = {"NAS100", "NAS", "US100", "USTEC", "USTECH", "T100", "NDX", "NQ", "USATECH", "NASDAQ"};
   for(int i = 0; i < ArraySize(names); i++)
      if(StringFind(s, names[i], 0) == 0)
         return(true);
   return(false);
}

// SAST (UTC+2) timestamp for alert messages.
datetime SASTNow()
{
   if(IsTesting())
      return(TimeCurrent());
   return(TimeGMT() + 2 * 3600);
}

void SendAlert(string text)
{
   string msg = EA_NAME + " " + Symbol() + ": " + text + " (" + TimeToString(SASTNow(), TIME_DATE | TIME_MINUTES) + " SAST)";
   Print(msg);
   if(IsTesting())
      return;
   if(EnablePopupAlert)       Alert(msg);
   if(EnablePushNotification) SendNotification(msg);
   if(EnableEmailAlert)       SendMail(EA_NAME + " " + Symbol(), msg);
   if(EnableSoundAlert)       PlaySound(SoundFile);
}
