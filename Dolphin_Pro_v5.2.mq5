//+------------------------------------------------------------------+
//|                                         Dolphin_Pro_v5.2.mq5     |
//|                     PROFESSIONAL MULTI-STRATEGY TRADING SYSTEM    |
//|                     Features: SMC + Original | Manual Execution  |
//+------------------------------------------------------------------+
#property copyright "Dolphin Pro Trading System v5.2"
#property link      "https://www.dolphinpro.com"
#property version   "3.00"
#property strict

#include <Trade\Trade.mqh>
#include <Trade\PositionInfo.mqh>
#include <Trade\AccountInfo.mqh>
#include <Trade\SymbolInfo.mqh>

//--- Enumerations
enum ENUM_RISK_TYPE {
    RISK_BALANCE_PERCENT,
    RISK_EQUITY_PERCENT,
    RISK_FIXED_LOT
};

enum TRADING_STATE {
    STATE_STOPPED,
    STATE_PAUSED,
    STATE_RUNNING
};

enum ENUM_STRATEGY_TYPE {
    STRATEGY_ORIGINAL,      // Original Scalping Strategy
    STRATEGY_SMC           // Smart Money Concepts
};

enum ENUM_MARKET_STRUCTURE {
    STRUCTURE_BULLISH,
    STRUCTURE_BEARISH,
    STRUCTURE_RANGING
};

//--- Input Parameters
input group "=== UI CUSTOMIZATION ==="
input color UI_BackgroundColor = C'25,25,35';              // Panel Background (Dark)
input color UI_HeaderColor = C'40,80,140';                 // Header Color (Blue)
input color UI_TextColor = clrWhite;                       // Text Color                       
input color UI_AlertColor1 = clrLime;                      
input color UI_AlertColor2 = clrRed;                       
input color UI_BuyButtonColor = clrDodgerBlue;            // BUY Button Color
input color UI_SellButtonColor = clrOrangeRed;            // SELL Button Color
input bool UI_EnableAlerts = true;                         
input bool UI_EnableSoundAlerts = true;                    
input bool UI_ShowLowMarginWarnings = false;               

input group "=== STRATEGY SELECTION ==="
input ENUM_STRATEGY_TYPE InitialStrategy = STRATEGY_ORIGINAL; // Trading Strategy
input bool InitialAutoSwitch = false;                      // Auto-Switch Strategy Based on Market

input group "=== ORIGINAL STRATEGY SETTINGS ==="
input ENUM_RISK_TYPE InitialRiskType = RISK_FIXED_LOT;     
input double InitialRiskPercent = 1.5;                     
input double InitialFixedLot = 0.01;                       
input int InitialMaxTrades = 5;                            
input double InitialStopLoss = 300;                        
input double InitialTakeProfit = 2.5;                      
input int InitialMaxSpread = 300;                          
input bool InitialAggressiveMode = false;                  

input group "=== SMC STRATEGY SETTINGS ==="
input int SMC_SwingLookback = 50;                          // Swing Points Lookback
input double SMC_OrderBlockStrength = 0.7;                 // Order Block Strength (0-1)
input double SMC_FVGMinSize = 20;                          // Min Fair Value Gap Size (points)
input bool SMC_UseLiquidity = true;                        // Use Liquidity Sweeps
input bool SMC_UseBreakOfStructure = true;                 // Use Break of Structure (BOS)
input bool SMC_UseChangeOfCharacter = true;                // Use Change of Character (CHoCH)
input int SMC_StructurePeriod = 100;                       // Structure Analysis Period
input double SMC_RiskReward = 3.0;                         // Risk:Reward Ratio

input group "=== MANUAL EXECUTION SETTINGS ==="
input double ManualLotSize = 0.01;                         // Manual Execution Lot Size
input double ManualStopLoss = 300;                         // Manual SL (points)
input double ManualTakeProfit = 900;                       // Manual TP (points)
input bool ManualUseCurrentStrategy = true;                // Use Current Strategy for Manual Trades

input group "=== MULTI-MARKET SUPPORT ==="
input bool EnableForex = true;                             // Enable Forex Trading
input bool EnableSynthetics = true;                        // Enable Synthetic Indices
input bool EnableCrypto = true;                            // Enable Crypto Trading
input bool EnableIndices = true;                           // Enable Stock Indices
input bool EnableCommodities = true;                       // Enable Commodities

//--- Global Variables
ENUM_STRATEGY_TYPE g_CurrentStrategy;
bool g_AutoSwitchStrategy;
ENUM_RISK_TYPE g_RiskType;
double g_RiskPercent;
double g_FixedLot;
int g_MaxSimultaneousTrades;
double g_StopLossPoints;
double g_TakeProfitMultiplier;
int g_MaxSpreadPoints;
bool g_AggressiveMode;

//--- Original Strategy Variables
int g_FastPeriod = 8;
int g_SlowPeriod = 21;
double g_MinProfitPoints = 50;
bool g_UseTrailingStop = true;
double g_TrailingStopPoints = 100;
bool g_UseVolatilityFilter = true;

//--- SMC Variables
struct SMCData {
    double lastSwingHigh;
    double lastSwingLow;
    datetime lastSwingHighTime;
    datetime lastSwingLowTime;
    ENUM_MARKET_STRUCTURE marketStructure;
    bool bosDetected;
    bool chochDetected;
    double orderBlockHigh;
    double orderBlockLow;
    datetime orderBlockTime;
    double fvgHigh;
    double fvgLow;
    datetime fvgTime;
    double liquidityHigh;
    double liquidityLow;
    bool isBullishOB;
};
SMCData g_SMC;

//--- Trading State
TRADING_STATE g_TradingState = STATE_STOPPED;
CTrade g_Trade;
CPositionInfo g_Position;
CAccountInfo g_Account;
CSymbolInfo g_Symbol;

//--- Statistics
double g_StartingBalance = 0;
double g_DailyStartBalance = 0;
datetime g_LastDayCheck = 0;
int g_TotalTradesOpened = 0;
int g_WinningTrades = 0;
int g_LosingTrades = 0;
double g_TotalProfit = 0;
double g_TotalLoss = 0;
double g_DailyProfit = 0;     // Daily profit/loss tracking

//--- Editable Trading Parameters (Live adjustable from UI)
double g_UI_LotSize = 0.01;
int g_UI_MaxTrades = 5;
double g_UI_RiskReward = 3.0;  // Risk:Reward ratio (1:X)
int g_UI_StopLoss = 600;
int g_UI_TakeProfit = 1800;
bool g_ParamsExpanded = false; // Toggle parameters visibility

//--- UI Variables
int g_PanelX = 20;
int g_PanelY = 30;
int g_PanelWidth = 380;  // Narrower for cleaner look
int g_PanelHeight = 710; // Increased to fit all content including bulk operations
int g_EditingField = -1;

//--- UI Object Names
string g_PanelBg = "DolphinProPanel_BG";
string g_PanelHeader = "DolphinProPanel_Header";
string g_PanelTitle = "DolphinProPanel_Title";
string g_BtnClose = "DolphinProBtn_Close";
string g_BtnMinimize = "DolphinProBtn_Minimize";
string g_BtnBuyNow = "DolphinProBtn_BuyNow";
string g_BtnSellNow = "DolphinProBtn_SellNow";
string g_BtnStrategyToggle = "DolphinProBtn_StrategyToggle";
string g_BtnCloseProfitable = "DolphinProBtn_CloseProfitable";
string g_BtnCloseLosing = "DolphinProBtn_CloseLosing";
string g_LabelPrefix = "DolphinProLbl_";
string g_EditPrefix = "DolphinProEdit_";
string g_BtnPrefix = "DolphinProBtn_";

//--- Alert Variables
bool g_IsAlerting = false;
datetime g_LastAlertTime = 0;
int g_AlertBlinkCount = 0;
color g_CurrentAlertColor;
bool g_IsInsufficientFundsAlert = false;
string g_LastAlertMessage = "";
datetime g_LastInsufficientFundsWarning = 0;

//--- Indicator Handles
int g_FastMA_Handle = INVALID_HANDLE;
int g_SlowMA_Handle = INVALID_HANDLE;
int g_ATR_Handle = INVALID_HANDLE;
double g_FastMA[], g_SlowMA[], g_ATR[];

//--- UI Minimized State
bool g_IsMinimized = false;
int g_MinimizedHeight = 80;

//--- Market Type Detection
enum ENUM_MARKET_TYPE {
    MARKET_FOREX,
    MARKET_SYNTHETIC,
    MARKET_CRYPTO,
    MARKET_INDICES,
    MARKET_COMMODITIES,
    MARKET_UNKNOWN
};
ENUM_MARKET_TYPE g_CurrentMarketType = MARKET_UNKNOWN;

//--- Market-Specific Configuration
struct MarketConfig {
    double minLotSize;
    double defaultLotSize;
    double stopLossPoints;
    double takeProfitPoints;
    int maxSpread;
    double trailingStopPoints;
    double minProfitPoints;
};

MarketConfig g_MarketConfig;

//--- Market Configuration Presets
void SetForexConfig() {
    g_MarketConfig.minLotSize = 0.01;
    g_MarketConfig.defaultLotSize = 0.01;
    g_MarketConfig.stopLossPoints = 300;
    g_MarketConfig.takeProfitPoints = 750;
    g_MarketConfig.maxSpread = 30;
    g_MarketConfig.trailingStopPoints = 150;
    g_MarketConfig.minProfitPoints = 50;
    Print("✓ Forex configuration loaded: SL=", g_MarketConfig.stopLossPoints, " TP=", g_MarketConfig.takeProfitPoints);
}

void SetSyntheticConfig() {
    g_MarketConfig.minLotSize = 0.01;
    g_MarketConfig.defaultLotSize = 0.05;
    g_MarketConfig.stopLossPoints = 800;
    g_MarketConfig.takeProfitPoints = 2400;
    g_MarketConfig.maxSpread = 500;
    g_MarketConfig.trailingStopPoints = 400;
    g_MarketConfig.minProfitPoints = 200;
    Print("✓ Synthetic configuration loaded: SL=", g_MarketConfig.stopLossPoints, " TP=", g_MarketConfig.takeProfitPoints);
}

void SetCryptoConfig() {
    g_MarketConfig.minLotSize = 0.01;
    g_MarketConfig.defaultLotSize = 0.01;
    g_MarketConfig.stopLossPoints = 1000;
    g_MarketConfig.takeProfitPoints = 3000;
    g_MarketConfig.maxSpread = 800;
    g_MarketConfig.trailingStopPoints = 500;
    g_MarketConfig.minProfitPoints = 300;
    Print("✓ Crypto configuration loaded: SL=", g_MarketConfig.stopLossPoints, " TP=", g_MarketConfig.takeProfitPoints);
}

void SetIndicesConfig() {
    g_MarketConfig.minLotSize = 0.01;
    g_MarketConfig.defaultLotSize = 0.01;
    g_MarketConfig.stopLossPoints = 500;
    g_MarketConfig.takeProfitPoints = 1500;
    g_MarketConfig.maxSpread = 300;
    g_MarketConfig.trailingStopPoints = 250;
    g_MarketConfig.minProfitPoints = 150;
    Print("✓ Indices configuration loaded: SL=", g_MarketConfig.stopLossPoints, " TP=", g_MarketConfig.takeProfitPoints);
}

void SetCommoditiesConfig() {
    g_MarketConfig.minLotSize = 0.01;
    g_MarketConfig.defaultLotSize = 0.01;
    g_MarketConfig.stopLossPoints = 600;
    g_MarketConfig.takeProfitPoints = 1800;
    g_MarketConfig.maxSpread = 400;
    g_MarketConfig.trailingStopPoints = 300;
    g_MarketConfig.minProfitPoints = 180;
    Print("✓ Commodities configuration loaded: SL=", g_MarketConfig.stopLossPoints, " TP=", g_MarketConfig.takeProfitPoints);
}

void ApplyMarketConfiguration(ENUM_MARKET_TYPE marketType) {
    switch(marketType) {
        case MARKET_FOREX:
            SetForexConfig();
            break;
        case MARKET_SYNTHETIC:
            SetSyntheticConfig();
            break;
        case MARKET_CRYPTO:
            SetCryptoConfig();
            break;
        case MARKET_INDICES:
            SetIndicesConfig();
            break;
        case MARKET_COMMODITIES:
            SetCommoditiesConfig();
            break;
        default:
            SetForexConfig(); // Default to Forex
            break;
    }
    
    // Apply configuration to global variables
    g_FixedLot = g_MarketConfig.defaultLotSize;
    g_StopLossPoints = g_MarketConfig.stopLossPoints;
    g_MaxSpreadPoints = g_MarketConfig.maxSpread;
    g_TrailingStopPoints = g_MarketConfig.trailingStopPoints;
    g_MinProfitPoints = g_MarketConfig.minProfitPoints;
    
    // Calculate TP multiplier
    g_TakeProfitMultiplier = g_MarketConfig.takeProfitPoints / g_MarketConfig.stopLossPoints;
    
    Print("═══════════════════════════════════════");
    Print("  AUTO-CONFIGURATION COMPLETE");
    Print("═══════════════════════════════════════");
    Print("  Market: ", GetMarketTypeName(marketType));
    Print("  Lot Size: ", g_MarketConfig.defaultLotSize);
    Print("  Stop Loss: ", g_MarketConfig.stopLossPoints, " points");
    Print("  Take Profit: ", g_MarketConfig.takeProfitPoints, " points");
    Print("  Max Spread: ", g_MarketConfig.maxSpread, " points");
    Print("  Trailing Stop: ", g_MarketConfig.trailingStopPoints, " points");
    Print("═══════════════════════════════════════");
}

//+------------------------------------------------------------------+
//| Expert initialization function                                     |
//+------------------------------------------------------------------+
int OnInit()
{
    Print("=== Dolphin Pro EA v5.2 Initializing ===");
    
    //--- Initialize symbol info first
    g_Symbol.Name(_Symbol);
    g_Symbol.Refresh();
    
    //--- Detect market type
    g_CurrentMarketType = DetectMarketType();
    
    //--- Apply market-specific configuration AUTOMATICALLY
    ApplyMarketConfiguration(g_CurrentMarketType);
    
    //--- Initialize UI editable parameters from market config
    g_UI_LotSize = g_MarketConfig.defaultLotSize;
    g_UI_MaxTrades = InitialMaxTrades;
    g_UI_StopLoss = (int)g_MarketConfig.stopLossPoints;
    g_UI_TakeProfit = (int)g_MarketConfig.takeProfitPoints;
    g_UI_RiskReward = (double)g_UI_TakeProfit / (double)g_UI_StopLoss;
    
    //--- Initialize editable parameters (market config overrides inputs)
    g_CurrentStrategy = InitialStrategy;
    g_AutoSwitchStrategy = InitialAutoSwitch;
    g_RiskType = InitialRiskType;
    g_RiskPercent = InitialRiskPercent;
    // g_FixedLot, g_StopLossPoints, etc. are set by ApplyMarketConfiguration
    g_MaxSimultaneousTrades = InitialMaxTrades;
    g_AggressiveMode = InitialAggressiveMode;
    
    //--- Set up trade parameters
    g_Trade.SetExpertMagicNumber(777999);
    g_Trade.SetDeviationInPoints(10);
    g_Trade.SetTypeFilling(ORDER_FILLING_FOK);
    g_Trade.SetAsyncMode(false);
    
    //--- Initialize arrays
    ArraySetAsSeries(g_FastMA, true);
    ArraySetAsSeries(g_SlowMA, true);
    ArraySetAsSeries(g_ATR, true);
    
    //--- Create indicators
    g_FastMA_Handle = iMA(_Symbol, PERIOD_CURRENT, g_FastPeriod, 0, MODE_EMA, PRICE_CLOSE);
    g_SlowMA_Handle = iMA(_Symbol, PERIOD_CURRENT, g_SlowPeriod, 0, MODE_EMA, PRICE_CLOSE);
    g_ATR_Handle = iATR(_Symbol, PERIOD_CURRENT, 20);
    
    if(g_FastMA_Handle == INVALID_HANDLE || g_SlowMA_Handle == INVALID_HANDLE || g_ATR_Handle == INVALID_HANDLE) {
        Print("Error creating indicators!");
        return INIT_FAILED;
    }
    
    //--- Initialize SMC structure
    InitializeSMC();
    
    //--- Set starting balance
    g_StartingBalance = AccountInfoDouble(ACCOUNT_BALANCE);
    g_DailyStartBalance = g_StartingBalance;
    g_LastDayCheck = TimeCurrent();
    
    //--- Create Professional UI
    CreateAdvancedUI();
    
    //--- Check AutoTrading
    if(!TerminalInfoInteger(TERMINAL_TRADE_ALLOWED)) {
        Print("⚠️ WARNING: AutoTrading is DISABLED in MT5 settings!");
    }
    
    if(!MQLInfoInteger(MQL_TRADE_ALLOWED)) {
        Print("⚠️ WARNING: AutoTrading is DISABLED for this EA!");
        Alert("🚨 DOLPHIN PRO EA WARNING!\n\nAutoTrading is DISABLED!\n\nClick the AutoTrading button in toolbar");
    }
    
    Print("=== Dolphin Pro EA v5.2 Initialized Successfully ===");
    Print("Active Strategy: ", GetStrategyName(g_CurrentStrategy));
    Print("Market Type: ", GetMarketTypeName(g_CurrentMarketType));
    
    return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
//| Expert deinitialization function                                   |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
    //--- Release indicator handles
    if(g_FastMA_Handle != INVALID_HANDLE) IndicatorRelease(g_FastMA_Handle);
    if(g_SlowMA_Handle != INVALID_HANDLE) IndicatorRelease(g_SlowMA_Handle);
    if(g_ATR_Handle != INVALID_HANDLE) IndicatorRelease(g_ATR_Handle);
    
    //--- Delete all UI objects
    DeleteAdvancedUI();
    
    Print("=== Dolphin Pro EA v5.2 Deinitialized ===");
}

//+------------------------------------------------------------------+
//| Expert tick function                                               |
//+------------------------------------------------------------------+
void OnTick()
{
    //--- Update symbol info
    g_Symbol.Refresh();
    
    //--- Update daily stats
    CheckDailyReset();
    
    //--- Handle alerts
    UpdateAlerts();
    
    //--- Update UI
    UpdateAdvancedUI();
    
    //--- Only trade if running
    if(g_TradingState != STATE_RUNNING) return;
    
    //--- Check spread
    long spread = SymbolInfoInteger(_Symbol, SYMBOL_SPREAD);
    if(spread > g_MaxSpreadPoints) return;
    
    //--- Update SMC analysis
    if(g_CurrentStrategy == STRATEGY_SMC) {
        UpdateSMCAnalysis();
    }
    
    //--- Auto-switch strategy if enabled
    if(g_AutoSwitchStrategy) {
        AutoSwitchStrategy();
    }
    
    //--- Execute strategy
    if(g_CurrentStrategy == STRATEGY_ORIGINAL) {
        ExecuteOriginalStrategy();
    } else {
        ExecuteSMCStrategy();
    }
    
    //--- Manage open positions
    ManageOpenPositions();
}

//+------------------------------------------------------------------+
//| Trade Transaction Event - Tracks TP/SL hits automatically         |
//+------------------------------------------------------------------+
void OnTradeTransaction(const MqlTradeTransaction &trans,
                        const MqlTradeRequest &request,
                        const MqlTradeResult &result)
{
    // Only process deal transactions
    if(trans.type == TRADE_TRANSACTION_DEAL_ADD) {
        // Get deal info
        ulong dealTicket = trans.deal;
        if(HistoryDealSelect(dealTicket)) {
            // Check if it's our EA's deal
            long dealMagic = HistoryDealGetInteger(dealTicket, DEAL_MAGIC);
            if(dealMagic == 777999) {
                string dealSymbol = HistoryDealGetString(dealTicket, DEAL_SYMBOL);
                if(dealSymbol == _Symbol) {
                    // Check if it's a position close (exit)
                    long dealEntry = HistoryDealGetInteger(dealTicket, DEAL_ENTRY);
                    if(dealEntry == DEAL_ENTRY_OUT || dealEntry == DEAL_ENTRY_OUT_BY) {
                        // Get profit from closed position
                        double profit = HistoryDealGetDouble(dealTicket, DEAL_PROFIT);
                        double swap = HistoryDealGetDouble(dealTicket, DEAL_SWAP);
                        double commission = HistoryDealGetDouble(dealTicket, DEAL_COMMISSION);
                        double totalProfit = profit + swap + commission;
                        
                        // Update tracking
                        if(totalProfit > 0) {
                            g_WinningTrades++;
                            g_TotalProfit += totalProfit;
                            g_DailyProfit += totalProfit;
                            Print("✓ Trade Closed: +$", DoubleToString(totalProfit, 2), " | Total P/L: +$", DoubleToString(g_TotalProfit - g_TotalLoss, 2));
                        } else {
                            g_LosingTrades++;
                            g_TotalLoss += MathAbs(totalProfit);
                            g_DailyProfit += totalProfit;
                            Print("✗ Trade Closed: -$", DoubleToString(MathAbs(totalProfit), 2), " | Total P/L: ", DoubleToString(g_TotalProfit - g_TotalLoss, 2));
                        }
                        
                        // Update UI immediately
                        UpdateAdvancedUI();
                    }
                }
            }
        }
    }
}

//+------------------------------------------------------------------+
//| Chart event handler                                                |
//+------------------------------------------------------------------+
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
{
    if(id == CHARTEVENT_OBJECT_CLICK) {
        //--- Start/Pause/Stop buttons
        if(sparam == g_BtnPrefix + "Start") {
            g_TradingState = STATE_RUNNING;
            Print("✓ Trading STARTED");
        }
        else if(sparam == g_BtnPrefix + "Pause") {
            g_TradingState = STATE_PAUSED;
            Print("⏸ Trading PAUSED");
        }
        else if(sparam == g_BtnPrefix + "Stop") {
            g_TradingState = STATE_STOPPED;
            CloseAllPositions();
            Print("⏹ Trading STOPPED - All positions closed");
        }
        
        //--- Manual Execution Buttons
        else if(sparam == g_BtnBuyNow) {
            ExecuteManualBuy();
            ObjectSetInteger(0, g_BtnBuyNow, OBJPROP_STATE, false);
        }
        else if(sparam == g_BtnSellNow) {
            ExecuteManualSell();
            ObjectSetInteger(0, g_BtnSellNow, OBJPROP_STATE, false);
        }
        
        //--- Strategy Toggle Button
        else if(sparam == g_BtnStrategyToggle) {
            ToggleStrategy();
            ObjectSetInteger(0, g_BtnStrategyToggle, OBJPROP_STATE, false);
        }
        
        //--- Close Profitable Trades
        else if(sparam == g_BtnCloseProfitable) {
            CloseProfitablePositions();
            ObjectSetInteger(0, g_BtnCloseProfitable, OBJPROP_STATE, false);
        }
        
        //--- Close Losing Trades
        else if(sparam == g_BtnCloseLosing) {
            CloseLosingPositions();
            ObjectSetInteger(0, g_BtnCloseLosing, OBJPROP_STATE, false);
        }
        
        //--- Close All button
        else if(sparam == g_BtnPrefix + "CloseAll") {
            CloseAllPositions();
            ObjectSetInteger(0, g_BtnPrefix + "CloseAll", OBJPROP_STATE, false);
            Print("All positions closed manually");
        }
        
        //--- Edit Box Handlers (for live parameter updates)
        else if(sparam == g_EditPrefix + "Lot") {
            string val = ObjectGetString(0, g_EditPrefix + "Lot", OBJPROP_TEXT);
            double newLot = StringToDouble(val);
            if(newLot >= g_Symbol.LotsMin() && newLot <= g_Symbol.LotsMax()) {
                g_UI_LotSize = newLot;
                Print("✓ Lot Size updated: ", g_UI_LotSize);
            }
        }
        else if(sparam == g_EditPrefix + "MaxTrades") {
            string val = ObjectGetString(0, g_EditPrefix + "MaxTrades", OBJPROP_TEXT);
            int newMax = (int)StringToInteger(val);
            if(newMax > 0 && newMax <= 50) {
                g_UI_MaxTrades = newMax;
                g_MaxSimultaneousTrades = newMax;
                Print("✓ Max Trades updated: ", g_UI_MaxTrades);
            }
        }
        else if(sparam == g_EditPrefix + "RR") {
            string val = ObjectGetString(0, g_EditPrefix + "RR", OBJPROP_TEXT);
            double newRR = StringToDouble(val);
            if(newRR > 0 && newRR <= 10) {
                g_UI_RiskReward = newRR;
                g_UI_TakeProfit = (int)(g_UI_StopLoss * g_UI_RiskReward);
                Print("✓ Risk:Reward updated: 1:", g_UI_RiskReward, " TP:", g_UI_TakeProfit);
            }
        }
        else if(sparam == g_EditPrefix + "SL") {
            string val = ObjectGetString(0, g_EditPrefix + "SL", OBJPROP_TEXT);
            int newSL = (int)StringToInteger(val);
            if(newSL > 0 && newSL <= 5000) {
                g_UI_StopLoss = newSL;
                g_UI_TakeProfit = (int)(g_UI_StopLoss * g_UI_RiskReward);
                Print("✓ Stop Loss updated: ", g_UI_StopLoss, " TP:", g_UI_TakeProfit);
            }
        }
        
        //--- Minimize button
        else if(sparam == g_BtnMinimize) {
            g_IsMinimized = !g_IsMinimized;
            UpdatePanelSize();
        }
        
        //--- Close button
        else if(sparam == g_BtnClose) {
            ExpertRemove();
        }
        
        ChartRedraw();
    }
}

//+------------------------------------------------------------------+
//| Detect Market Type                                                 |
//+------------------------------------------------------------------+
ENUM_MARKET_TYPE DetectMarketType()
{
    string symbol = _Symbol;
    
    //--- Check for Synthetic Indices
    if(StringFind(symbol, "Volatility") >= 0 || 
       StringFind(symbol, "Crash") >= 0 || 
       StringFind(symbol, "Boom") >= 0 ||
       StringFind(symbol, "Step") >= 0 ||
       StringFind(symbol, "Jump") >= 0 ||
       StringFind(symbol, "Range") >= 0) {
        return MARKET_SYNTHETIC;
    }
    
    //--- Check for Crypto
    if(StringFind(symbol, "BTC") >= 0 || 
       StringFind(symbol, "ETH") >= 0 ||
       StringFind(symbol, "XRP") >= 0 ||
       StringFind(symbol, "LTC") >= 0 ||
       StringFind(symbol, "USDT") >= 0) {
        return MARKET_CRYPTO;
    }
    
    //--- Check for Indices
    if(StringFind(symbol, "US30") >= 0 || 
       StringFind(symbol, "NAS100") >= 0 ||
       StringFind(symbol, "SPX") >= 0 ||
       StringFind(symbol, "UK100") >= 0 ||
       StringFind(symbol, "GER") >= 0 ||
       StringFind(symbol, "JPN") >= 0) {
        return MARKET_INDICES;
    }
    
    //--- Check for Commodities
    if(StringFind(symbol, "XAU") >= 0 || 
       StringFind(symbol, "GOLD") >= 0 ||
       StringFind(symbol, "XAG") >= 0 ||
       StringFind(symbol, "SILVER") >= 0 ||
       StringFind(symbol, "OIL") >= 0 ||
       StringFind(symbol, "WTI") >= 0) {
        return MARKET_COMMODITIES;
    }
    
    //--- Default to Forex
    return MARKET_FOREX;
}

//+------------------------------------------------------------------+
//| Print Market Information                                           |
//+------------------------------------------------------------------+
void PrintMarketInfo()
{
    string marketName = GetMarketTypeName(g_CurrentMarketType);
    bool isEnabled = IsMarketEnabled(g_CurrentMarketType);
    
    Print("═══════════════════════════════════════");
    Print("  MARKET DETECTION");
    Print("═══════════════════════════════════════");
    Print("  Symbol: ", _Symbol);
    Print("  Market Type: ", marketName);
    Print("  Trading Enabled: ", (isEnabled ? "YES" : "NO"));
    Print("  Point Value: ", g_Symbol.Point());
    Print("  Tick Value: ", g_Symbol.TickValue());
    Print("  Min Volume: ", g_Symbol.LotsMin());
    Print("  Max Volume: ", g_Symbol.LotsMax());
    Print("  Volume Step: ", g_Symbol.LotsStep());
    Print("═══════════════════════════════════════");
    
    if(!isEnabled) {
        Alert("⚠️ WARNING: ", marketName, " trading is DISABLED in settings!\n\nEnable it in EA inputs to trade this market.");
    }
}

//+------------------------------------------------------------------+
//| Check if market is enabled                                         |
//+------------------------------------------------------------------+
bool IsMarketEnabled(ENUM_MARKET_TYPE marketType)
{
    switch(marketType) {
        case MARKET_FOREX: return EnableForex;
        case MARKET_SYNTHETIC: return EnableSynthetics;
        case MARKET_CRYPTO: return EnableCrypto;
        case MARKET_INDICES: return EnableIndices;
        case MARKET_COMMODITIES: return EnableCommodities;
        default: return false;
    }
}

//+------------------------------------------------------------------+
//| Get market type name                                               |
//+------------------------------------------------------------------+
string GetMarketTypeName(ENUM_MARKET_TYPE marketType)
{
    switch(marketType) {
        case MARKET_FOREX: return "Forex";
        case MARKET_SYNTHETIC: return "Synthetic Indices";
        case MARKET_CRYPTO: return "Cryptocurrency";
        case MARKET_INDICES: return "Stock Indices";
        case MARKET_COMMODITIES: return "Commodities";
        default: return "Unknown";
    }
}

//+------------------------------------------------------------------+
//| Initialize SMC Structure                                           |
//+------------------------------------------------------------------+
void InitializeSMC()
{
    g_SMC.lastSwingHigh = 0;
    g_SMC.lastSwingLow = 0;
    g_SMC.lastSwingHighTime = 0;
    g_SMC.lastSwingLowTime = 0;
    g_SMC.marketStructure = STRUCTURE_RANGING;
    g_SMC.bosDetected = false;
    g_SMC.chochDetected = false;
    g_SMC.orderBlockHigh = 0;
    g_SMC.orderBlockLow = 0;
    g_SMC.orderBlockTime = 0;
    g_SMC.fvgHigh = 0;
    g_SMC.fvgLow = 0;
    g_SMC.fvgTime = 0;
    g_SMC.liquidityHigh = 0;
    g_SMC.liquidityLow = 0;
    g_SMC.isBullishOB = false;
}

//+------------------------------------------------------------------+
//| Update SMC Analysis                                                |
//+------------------------------------------------------------------+
void UpdateSMCAnalysis()
{
    //--- Detect swing points
    DetectSwingPoints();
    
    //--- Detect market structure
    DetectMarketStructure();
    
    //--- Detect order blocks
    DetectOrderBlocks();
    
    //--- Detect fair value gaps
    DetectFairValueGaps();
    
    //--- Detect liquidity zones
    if(SMC_UseLiquidity) {
        DetectLiquidityZones();
    }
}

//+------------------------------------------------------------------+
//| Detect Swing Points                                                |
//+------------------------------------------------------------------+
void DetectSwingPoints()
{
    double high[], low[];
    ArraySetAsSeries(high, true);
    ArraySetAsSeries(low, true);
    
    if(CopyHigh(_Symbol, PERIOD_CURRENT, 0, SMC_SwingLookback, high) <= 0) return;
    if(CopyLow(_Symbol, PERIOD_CURRENT, 0, SMC_SwingLookback, low) <= 0) return;
    
    //--- Find swing high
    int middleBar = SMC_SwingLookback / 2;
    bool isSwingHigh = true;
    
    for(int i = 0; i < SMC_SwingLookback; i++) {
        if(i == middleBar) continue;
        if(high[middleBar] <= high[i]) {
            isSwingHigh = false;
            break;
        }
    }
    
    if(isSwingHigh && high[middleBar] > g_SMC.lastSwingHigh) {
        g_SMC.lastSwingHigh = high[middleBar];
        g_SMC.lastSwingHighTime = iTime(_Symbol, PERIOD_CURRENT, middleBar);
    }
    
    //--- Find swing low
    bool isSwingLow = true;
    
    for(int i = 0; i < SMC_SwingLookback; i++) {
        if(i == middleBar) continue;
        if(low[middleBar] >= low[i]) {
            isSwingLow = false;
            break;
        }
    }
    
    if(isSwingLow && (g_SMC.lastSwingLow == 0 || low[middleBar] < g_SMC.lastSwingLow)) {
        g_SMC.lastSwingLow = low[middleBar];
        g_SMC.lastSwingLowTime = iTime(_Symbol, PERIOD_CURRENT, middleBar);
    }
}

//+------------------------------------------------------------------+
//| Detect Market Structure                                            |
//+------------------------------------------------------------------+
void DetectMarketStructure()
{
    double close[];
    ArraySetAsSeries(close, true);
    
    if(CopyClose(_Symbol, PERIOD_CURRENT, 0, SMC_StructurePeriod, close) <= 0) return;
    
    int higherHighs = 0;
    int lowerLows = 0;
    
    for(int i = 1; i < SMC_StructurePeriod - 1; i++) {
        if(close[i-1] < close[i] && close[i] > close[i+1]) higherHighs++;
        if(close[i-1] > close[i] && close[i] < close[i+1]) lowerLows++;
    }
    
    //--- Determine structure
    if(higherHighs > lowerLows * 1.5) {
        g_SMC.marketStructure = STRUCTURE_BULLISH;
        if(SMC_UseBreakOfStructure) g_SMC.bosDetected = true;
    }
    else if(lowerLows > higherHighs * 1.5) {
        g_SMC.marketStructure = STRUCTURE_BEARISH;
        if(SMC_UseBreakOfStructure) g_SMC.bosDetected = true;
    }
    else {
        g_SMC.marketStructure = STRUCTURE_RANGING;
        if(SMC_UseChangeOfCharacter) g_SMC.chochDetected = true;
    }
}

//+------------------------------------------------------------------+
//| Detect Order Blocks                                                |
//+------------------------------------------------------------------+
void DetectOrderBlocks()
{
    double open[], high[], low[], close[];
    ArraySetAsSeries(open, true);
    ArraySetAsSeries(high, true);
    ArraySetAsSeries(low, true);
    ArraySetAsSeries(close, true);
    
    int bars = 50;
    if(CopyOpen(_Symbol, PERIOD_CURRENT, 0, bars, open) <= 0) return;
    if(CopyHigh(_Symbol, PERIOD_CURRENT, 0, bars, high) <= 0) return;
    if(CopyLow(_Symbol, PERIOD_CURRENT, 0, bars, low) <= 0) return;
    if(CopyClose(_Symbol, PERIOD_CURRENT, 0, bars, close) <= 0) return;
    
    //--- Look for bullish order block (last down candle before strong up move)
    for(int i = 2; i < bars - 2; i++) {
        double candleSize = MathAbs(close[i] - open[i]);
        double nextCandleSize = MathAbs(close[i-1] - open[i-1]);
        
        //--- Bullish OB: down candle followed by strong up candle
        if(close[i] < open[i] && close[i-1] > open[i-1] && 
           nextCandleSize > candleSize * SMC_OrderBlockStrength) {
            g_SMC.orderBlockLow = low[i];
            g_SMC.orderBlockHigh = high[i];
            g_SMC.orderBlockTime = iTime(_Symbol, PERIOD_CURRENT, i);
            g_SMC.isBullishOB = true;
            break;
        }
        
        //--- Bearish OB: up candle followed by strong down candle
        if(close[i] > open[i] && close[i-1] < open[i-1] && 
           nextCandleSize > candleSize * SMC_OrderBlockStrength) {
            g_SMC.orderBlockLow = low[i];
            g_SMC.orderBlockHigh = high[i];
            g_SMC.orderBlockTime = iTime(_Symbol, PERIOD_CURRENT, i);
            g_SMC.isBullishOB = false;
            break;
        }
    }
}

//+------------------------------------------------------------------+
//| Detect Fair Value Gaps                                             |
//+------------------------------------------------------------------+
void DetectFairValueGaps()
{
    double high[], low[];
    ArraySetAsSeries(high, true);
    ArraySetAsSeries(low, true);
    
    if(CopyHigh(_Symbol, PERIOD_CURRENT, 0, 10, high) <= 0) return;
    if(CopyLow(_Symbol, PERIOD_CURRENT, 0, 10, low) <= 0) return;
    
    //--- Bullish FVG: gap between candle 2 low and candle 0 high
    if(low[2] > high[0]) {
        double gapSize = (low[2] - high[0]) / g_Symbol.Point();
        if(gapSize >= SMC_FVGMinSize) {
            g_SMC.fvgLow = high[0];
            g_SMC.fvgHigh = low[2];
            g_SMC.fvgTime = iTime(_Symbol, PERIOD_CURRENT, 1);
        }
    }
    
    //--- Bearish FVG: gap between candle 2 high and candle 0 low
    if(high[2] < low[0]) {
        double gapSize = (low[0] - high[2]) / g_Symbol.Point();
        if(gapSize >= SMC_FVGMinSize) {
            g_SMC.fvgLow = high[2];
            g_SMC.fvgHigh = low[0];
            g_SMC.fvgTime = iTime(_Symbol, PERIOD_CURRENT, 1);
        }
    }
}

//+------------------------------------------------------------------+
//| Detect Liquidity Zones                                             |
//+------------------------------------------------------------------+
void DetectLiquidityZones()
{
    double high[], low[];
    ArraySetAsSeries(high, true);
    ArraySetAsSeries(low, true);
    
    int bars = 100;
    if(CopyHigh(_Symbol, PERIOD_CURRENT, 0, bars, high) <= 0) return;
    if(CopyLow(_Symbol, PERIOD_CURRENT, 0, bars, low) <= 0) return;
    
    //--- Find recent high (liquidity above)
    g_SMC.liquidityHigh = high[ArrayMaximum(high, 0, bars)];
    
    //--- Find recent low (liquidity below)
    g_SMC.liquidityLow = low[ArrayMinimum(low, 0, bars)];
}

//+------------------------------------------------------------------+
//| Execute Original Strategy                                          |
//+------------------------------------------------------------------+
void ExecuteOriginalStrategy()
{
    //--- Update indicators
    if(CopyBuffer(g_FastMA_Handle, 0, 0, 3, g_FastMA) <= 0) return;
    if(CopyBuffer(g_SlowMA_Handle, 0, 0, 3, g_SlowMA) <= 0) return;
    if(CopyBuffer(g_ATR_Handle, 0, 0, 3, g_ATR) <= 0) return;
    
    //--- Count open positions
    int openPositions = CountOpenPositions();
    if(openPositions >= g_MaxSimultaneousTrades) return;
    
    //--- Volatility filter
    if(g_UseVolatilityFilter) {
        double avgATR = (g_ATR[0] + g_ATR[1] + g_ATR[2]) / 3.0;
        if(g_ATR[0] < avgATR * 0.7) return;
    }
    
    //--- Trading signals
    bool buySignal = g_FastMA[1] < g_SlowMA[1] && g_FastMA[0] > g_SlowMA[0];
    bool sellSignal = g_FastMA[1] > g_SlowMA[1] && g_FastMA[0] < g_SlowMA[0];
    
    if(buySignal) {
        OpenBuyPosition();
    }
    else if(sellSignal) {
        OpenSellPosition();
    }
}

//+------------------------------------------------------------------+
//| Execute SMC Strategy                                               |
//+------------------------------------------------------------------+
void ExecuteSMCStrategy()
{
    //--- Count open positions
    int openPositions = CountOpenPositions();
    if(openPositions >= g_MaxSimultaneousTrades) return;
    
    //--- Refresh and get reliable prices
    g_Symbol.RefreshRates();
    double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
    double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
    
    if(ask <= 0 || bid <= 0) return; // Invalid prices
    
    //--- Bullish SMC Setup
    bool bullishSetup = false;
    string bullishReason = "";
    if(g_SMC.marketStructure == STRUCTURE_BULLISH || g_SMC.bosDetected) {
        //--- Price in bullish order block
        if(g_SMC.isBullishOB && bid >= g_SMC.orderBlockLow && bid <= g_SMC.orderBlockHigh) {
            bullishSetup = true;
            bullishReason = "Bullish Order Block";
            Print("🟢 SMC ENTRY IDENTIFIED: ", bullishReason, " | Bid: ", bid, " | OB Range: [", g_SMC.orderBlockLow, " - ", g_SMC.orderBlockHigh, "]");
        }
        //--- Price in FVG
        else if(bid >= g_SMC.fvgLow && bid <= g_SMC.fvgHigh && g_SMC.fvgHigh > g_SMC.fvgLow) {
            bullishSetup = true;
            bullishReason = "Fair Value Gap (Bullish)";
            Print("🟢 SMC ENTRY IDENTIFIED: ", bullishReason, " | Bid: ", bid, " | FVG Range: [", g_SMC.fvgLow, " - ", g_SMC.fvgHigh, "]");
        }
        //--- Liquidity sweep
        else if(SMC_UseLiquidity && bid <= g_SMC.liquidityLow * 1.001) {
            bullishSetup = true;
            bullishReason = "Liquidity Sweep (Buy Side)";
            Print("🟢 SMC ENTRY IDENTIFIED: ", bullishReason, " | Bid: ", bid, " | Liquidity: ", g_SMC.liquidityLow);
        }
    }
    
    //--- Bearish SMC Setup
    bool bearishSetup = false;
    string bearishReason = "";
    if(g_SMC.marketStructure == STRUCTURE_BEARISH || g_SMC.chochDetected) {
        //--- Price in bearish order block
        if(!g_SMC.isBullishOB && ask >= g_SMC.orderBlockLow && ask <= g_SMC.orderBlockHigh) {
            bearishSetup = true;
            bearishReason = "Bearish Order Block";
            Print("🔴 SMC ENTRY IDENTIFIED: ", bearishReason, " | Ask: ", ask, " | OB Range: [", g_SMC.orderBlockLow, " - ", g_SMC.orderBlockHigh, "]");
        }
        //--- Price in FVG
        else if(ask >= g_SMC.fvgLow && ask <= g_SMC.fvgHigh && g_SMC.fvgHigh > g_SMC.fvgLow) {
            bearishSetup = true;
            bearishReason = "Fair Value Gap (Bearish)";
            Print("🔴 SMC ENTRY IDENTIFIED: ", bearishReason, " | Ask: ", ask, " | FVG Range: [", g_SMC.fvgLow, " - ", g_SMC.fvgHigh, "]");
        }
        //--- Liquidity sweep
        else if(SMC_UseLiquidity && ask >= g_SMC.liquidityHigh * 0.999) {
            bearishSetup = true;
            bearishReason = "Liquidity Sweep (Sell Side)";
            Print("🔴 SMC ENTRY IDENTIFIED: ", bearishReason, " | Ask: ", ask, " | Liquidity: ", g_SMC.liquidityHigh);
        }
    }
    
    //--- Execute trades
    if(bullishSetup) {
        OpenBuyPositionSMC();
    }
    else if(bearishSetup) {
        OpenSellPositionSMC();
    }
}

//+------------------------------------------------------------------+
//| Open Buy Position (Original Strategy)                             |
//+------------------------------------------------------------------+
//| Open Buy Position (Original Strategy)                             |
//+------------------------------------------------------------------+
void OpenBuyPosition()
{
    if(!IsMarketEnabled(g_CurrentMarketType)) {
        Print("⚠️ Trading disabled for ", GetMarketTypeName(g_CurrentMarketType));
        return;
    }
    
    //--- Refresh and get reliable price
    g_Symbol.RefreshRates();
    double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
    
    if(ask <= 0) {
        Print("⚠️ Invalid Ask price: ", ask);
        return;
    }
    
    //--- Use UI parameters
    double sl = ask - g_UI_StopLoss * g_Symbol.Point();
    double tp = ask + g_UI_TakeProfit * g_Symbol.Point();
    
    //--- Normalize and validate stop levels
    NormalizeStops(ask, sl, tp, true);
    
    double lotSize = g_UI_LotSize;  // Use UI lot size
    
    //--- Check margin
    double marginRequired = 0;
    if(!OrderCalcMargin(ORDER_TYPE_BUY, _Symbol, lotSize, ask, marginRequired)) {
        Print("⚠️ Cannot calculate margin requirement!");
        return;
    }
    
    double freeMargin = AccountInfoDouble(ACCOUNT_MARGIN_FREE);
    if(marginRequired > freeMargin) {
        Print("⚠️ INSUFFICIENT FUNDS! Need $", marginRequired, " but only $", freeMargin, " available");
        return;
    }
    
    if(g_Trade.Buy(lotSize, _Symbol, ask, sl, tp, "DolphinPro v5.2 Buy [Original]")) {
        Print("✓ BUY opened: Lot=", lotSize, " Price=", ask, " Strategy=ORIGINAL");
        g_TotalTradesOpened++;
        TriggerTradeAlert();
    } else {
        PrintTradeError(GetLastError());
    }
}

//+------------------------------------------------------------------+
//| Open Sell Position (Original Strategy)                            |
//+------------------------------------------------------------------+
void OpenSellPosition()
{
    if(!IsMarketEnabled(g_CurrentMarketType)) {
        Print("⚠️ Trading disabled for ", GetMarketTypeName(g_CurrentMarketType));
        return;
    }
    
    //--- Refresh and get reliable price
    g_Symbol.RefreshRates();
    double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
    
    if(bid <= 0) {
        Print("⚠️ Invalid Bid price: ", bid);
        return;
    }
    
    //--- Use UI parameters
    double sl = bid + g_UI_StopLoss * g_Symbol.Point();
    double tp = bid - g_UI_TakeProfit * g_Symbol.Point();
    
    //--- Normalize and validate stop levels
    NormalizeStops(bid, sl, tp, false);
    
    double lotSize = g_UI_LotSize;  // Use UI lot size
    
    //--- Check margin
    double marginRequired = 0;
    if(!OrderCalcMargin(ORDER_TYPE_SELL, _Symbol, lotSize, bid, marginRequired)) {
        Print("⚠️ Cannot calculate margin requirement!");
        return;
    }
    
    double freeMargin = AccountInfoDouble(ACCOUNT_MARGIN_FREE);
    if(marginRequired > freeMargin) {
        Print("⚠️ INSUFFICIENT FUNDS! Need $", marginRequired, " but only $", freeMargin, " available");
        return;
    }
    
    if(g_Trade.Sell(lotSize, _Symbol, bid, sl, tp, "DolphinPro v5.2 Sell [Original]")) {
        Print("✓ SELL opened: Lot=", lotSize, " Price=", bid, " Strategy=ORIGINAL");
        g_TotalTradesOpened++;
        TriggerTradeAlert();
    } else {
        PrintTradeError(GetLastError());
    }
}

//+------------------------------------------------------------------+
//| Open Buy Position (SMC Strategy)                                  |
//+------------------------------------------------------------------+
void OpenBuyPositionSMC()
{
    if(!IsMarketEnabled(g_CurrentMarketType)) {
        Print("⚠️ Trading disabled for ", GetMarketTypeName(g_CurrentMarketType));
        return;
    }
    
    //--- Refresh and get reliable price
    g_Symbol.RefreshRates();
    double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
    
    if(ask <= 0) {
        Print("⚠️ Invalid Ask price: ", ask);
        return;
    }
    
    //--- Use UI parameters for SL and TP
    double sl = ask - g_UI_StopLoss * g_Symbol.Point();
    double tp = ask + g_UI_TakeProfit * g_Symbol.Point();
    
    //--- Normalize and validate stop levels
    NormalizeStops(ask, sl, tp, true);
    
    double lotSize = g_UI_LotSize;  // Use UI lot size
    
    if(g_Trade.Buy(lotSize, _Symbol, ask, sl, tp, "DolphinPro v5.2 Buy [SMC]")) {
        Print("✓ BUY opened (SMC): Lot=", lotSize, " Price=", ask, " SL=", sl, " TP=", tp);
        g_TotalTradesOpened++;
        TriggerTradeAlert();
    } else {
        PrintTradeError(GetLastError());
    }
}

//+------------------------------------------------------------------+
//| Open Sell Position (SMC Strategy)                                 |
//+------------------------------------------------------------------+
void OpenSellPositionSMC()
{
    if(!IsMarketEnabled(g_CurrentMarketType)) {
        Print("⚠️ Trading disabled for ", GetMarketTypeName(g_CurrentMarketType));
        return;
    }
    
    //--- Refresh and get reliable price
    g_Symbol.RefreshRates();
    double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
    
    if(bid <= 0) {
        Print("⚠️ Invalid Bid price: ", bid);
        return;
    }
    
    //--- Use UI parameters for SL and TP
    double sl = bid + g_UI_StopLoss * g_Symbol.Point();
    double tp = bid - g_UI_TakeProfit * g_Symbol.Point();
    
    //--- Normalize and validate stop levels
    NormalizeStops(bid, sl, tp, false);
    
    double lotSize = g_UI_LotSize;  // Use UI lot size
    
    if(g_Trade.Sell(lotSize, _Symbol, bid, sl, tp, "DolphinPro v5.2 Sell [SMC]")) {
        Print("✓ SELL opened (SMC): Lot=", lotSize, " Price=", bid, " SL=", sl, " TP=", tp);
        g_TotalTradesOpened++;
        TriggerTradeAlert();
    } else {
        PrintTradeError(GetLastError());
    }
}

//+------------------------------------------------------------------+
//| Normalize Stop Levels (Bulletproof Version)                       |
//+------------------------------------------------------------------+
bool NormalizeStops(double price, double &sl, double &tp, bool isBuy)
{
    //--- Get broker's minimum stop level
    long stopsLevel = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL);
    long freezeLevel = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_FREEZE_LEVEL);
    
    //--- Calculate minimum distance (use the larger of stops level or freeze level)
    double minDistance = MathMax(stopsLevel, freezeLevel) * g_Symbol.Point();
    
    //--- If broker has no minimum, use market-configured distance
    if(minDistance < 10 * g_Symbol.Point()) {
        minDistance = g_MarketConfig.stopLossPoints * g_Symbol.Point();
    }
    
    //--- Add HUGE safety buffer (3x minimum to be absolutely safe)
    minDistance *= 3.0;
    
    //--- Ensure minimum is at least what we configured for this market
    double configuredMinimum = g_MarketConfig.stopLossPoints * g_Symbol.Point();
    minDistance = MathMax(minDistance, configuredMinimum);
    
    Print("DEBUG: Broker stops level = ", stopsLevel, 
          ", Freeze level = ", freezeLevel,
          ", Final min distance = ", minDistance / g_Symbol.Point(), " points");
    
    if(isBuy) {
        //--- For BUY orders
        double currentSLDistance = (sl > 0) ? (price - sl) : 0;
        double currentTPDistance = (tp > 0) ? (tp - price) : 0;
        
        if(sl > 0 && currentSLDistance < minDistance) {
            sl = NormalizeDouble(price - minDistance, g_Symbol.Digits());
            Print("⚠️ BUY SL adjusted from ", currentSLDistance / g_Symbol.Point(), " to ", minDistance / g_Symbol.Point(), " points");
        }
        if(tp > 0 && currentTPDistance < minDistance) {
            tp = NormalizeDouble(price + minDistance, g_Symbol.Digits());
            Print("⚠️ BUY TP adjusted from ", currentTPDistance / g_Symbol.Point(), " to ", minDistance / g_Symbol.Point(), " points");
        }
    } else {
        //--- For SELL orders
        double currentSLDistance = (sl > 0) ? (sl - price) : 0;
        double currentTPDistance = (tp > 0) ? (price - tp) : 0;
        
        if(sl > 0 && currentSLDistance < minDistance) {
            sl = NormalizeDouble(price + minDistance, g_Symbol.Digits());
            Print("⚠️ SELL SL adjusted from ", currentSLDistance / g_Symbol.Point(), " to ", minDistance / g_Symbol.Point(), " points");
        }
        if(tp > 0 && currentTPDistance < minDistance) {
            tp = NormalizeDouble(price - minDistance, g_Symbol.Digits());
            Print("⚠️ SELL TP adjusted from ", currentTPDistance / g_Symbol.Point(), " to ", minDistance / g_Symbol.Point(), " points");
        }
    }
    
    //--- Final verification
    if(isBuy) {
        double finalSLDist = (sl > 0) ? (price - sl) : 0;
        double finalTPDist = (tp > 0) ? (tp - price) : 0;
        Print("✓ FINAL BUY: Price=", price, " SL=", sl, " (", finalSLDist / g_Symbol.Point(), " pts) TP=", tp, " (", finalTPDist / g_Symbol.Point(), " pts)");
    } else {
        double finalSLDist = (sl > 0) ? (sl - price) : 0;
        double finalTPDist = (tp > 0) ? (price - tp) : 0;
        Print("✓ FINAL SELL: Price=", price, " SL=", sl, " (", finalSLDist / g_Symbol.Point(), " pts) TP=", tp, " (", finalTPDist / g_Symbol.Point(), " pts)");
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Execute Manual Buy                                                 |
//+------------------------------------------------------------------+
void ExecuteManualBuy()
{
    if(!IsMarketEnabled(g_CurrentMarketType)) {
        Alert("⚠️ Trading disabled for ", GetMarketTypeName(g_CurrentMarketType));
        return;
    }
    
    //--- CRITICAL: Refresh symbol data before getting prices
    g_Symbol.RefreshRates();
    
    //--- Get current prices using SymbolInfoDouble (more reliable)
    double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
    double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
    
    //--- Verify we have valid prices
    if(ask <= 0 || bid <= 0) {
        Print("❌ ERROR: Invalid prices! Ask=", ask, " Bid=", bid);
        Alert("❌ Cannot get current price!\n\nPlease try again.");
        return;
    }
    
    //--- Print complete symbol information for debugging
    Print("═══════════════════════════════════════");
    Print("  MANUAL BUY - SYMBOL INFORMATION");
    Print("═══════════════════════════════════════");
    Print("  Symbol: ", _Symbol);
    Print("  Ask: ", ask);
    Print("  Bid: ", bid);
    Print("  Digits: ", g_Symbol.Digits());
    Print("  Point: ", g_Symbol.Point());
    Print("  Stop Level: ", SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL));
    Print("  Freeze Level: ", SymbolInfoInteger(_Symbol, SYMBOL_TRADE_FREEZE_LEVEL));
    Print("  Min Lot: ", g_Symbol.LotsMin());
    Print("  Max Lot: ", g_Symbol.LotsMax());
    Print("  Lot Step: ", g_Symbol.LotsStep());
    Print("  Market Config SL: ", g_MarketConfig.stopLossPoints);
    Print("  Market Config TP: ", g_MarketConfig.takeProfitPoints);
    Print("═══════════════════════════════════════");
    
    double sl, tp;
    
    //--- Use UI-configured distances (user can edit these live)
    sl = ask - g_UI_StopLoss * g_Symbol.Point();
    tp = ask + g_UI_TakeProfit * g_Symbol.Point();
    
    Print("BEFORE Normalize: Ask=", ask, " SL=", sl, " (", (ask-sl)/g_Symbol.Point(), " pts) TP=", tp, " (", (tp-ask)/g_Symbol.Point(), " pts)");
    
    //--- Normalize and validate stop levels
    NormalizeStops(ask, sl, tp, true);
    
    Print("AFTER Normalize: Ask=", ask, " SL=", sl, " TP=", tp);
    
    //--- Use UI-configured lot size
    double lotSize = g_UI_LotSize;
    
    //--- Ensure lot size meets broker requirements
    double minLot = g_Symbol.LotsMin();
    double maxLot = g_Symbol.LotsMax();
    double lotStep = g_Symbol.LotsStep();
    
    lotSize = MathMax(lotSize, minLot);
    lotSize = MathMin(lotSize, maxLot);
    lotSize = NormalizeDouble(MathFloor(lotSize / lotStep) * lotStep, 2);
    
    Print("EXECUTING BUY: Lot=", lotSize, " Ask=", ask, " SL=", sl, " TP=", tp);
    
    if(g_Trade.Buy(lotSize, _Symbol, ask, sl, tp, "DolphinPro v5.2 MANUAL BUY")) {
        Print("✓ MANUAL BUY SUCCESS: Lot=", lotSize, " Entry=", ask, " SL=", sl, " TP=", tp);
        Alert("✓ BUY ORDER EXECUTED!\n\nLot: ", lotSize, "\nEntry: ", ask, "\nSL: ", sl, " (", (int)((ask-sl)/g_Symbol.Point()), " pts)\nTP: ", tp, " (", (int)((tp-ask)/g_Symbol.Point()), " pts)");
        TriggerTradeAlert();
    } else {
        int error = GetLastError();
        Print("❌ MANUAL BUY FAILED with error: ", error);
        PrintTradeError(error);
        Alert("❌ BUY FAILED!\n\nError: ", error, "\n\nCheck Experts log for full details");
    }
}

//+------------------------------------------------------------------+
//| Execute Manual Sell                                                |
//+------------------------------------------------------------------+
void ExecuteManualSell()
{
    if(!IsMarketEnabled(g_CurrentMarketType)) {
        Alert("⚠️ Trading disabled for ", GetMarketTypeName(g_CurrentMarketType));
        return;
    }
    
    //--- CRITICAL: Refresh symbol data before getting prices
    g_Symbol.RefreshRates();
    
    //--- Get current prices using SymbolInfoDouble (more reliable)
    double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
    double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
    
    //--- Verify we have valid prices
    if(ask <= 0 || bid <= 0) {
        Print("❌ ERROR: Invalid prices! Ask=", ask, " Bid=", bid);
        Alert("❌ Cannot get current price!\n\nPlease try again.");
        return;
    }
    
    //--- Print complete symbol information for debugging
    Print("═══════════════════════════════════════");
    Print("  MANUAL SELL - SYMBOL INFORMATION");
    Print("═══════════════════════════════════════");
    Print("  Symbol: ", _Symbol);
    Print("  Ask: ", ask);
    Print("  Bid: ", bid);
    Print("  Digits: ", g_Symbol.Digits());
    Print("  Point: ", g_Symbol.Point());
    Print("  Stop Level: ", SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL));
    Print("  Freeze Level: ", SymbolInfoInteger(_Symbol, SYMBOL_TRADE_FREEZE_LEVEL));
    Print("  Min Lot: ", g_Symbol.LotsMin());
    Print("  Max Lot: ", g_Symbol.LotsMax());
    Print("  Lot Step: ", g_Symbol.LotsStep());
    Print("  Market Config SL: ", g_MarketConfig.stopLossPoints);
    Print("  Market Config TP: ", g_MarketConfig.takeProfitPoints);
    Print("═══════════════════════════════════════");
    
    double sl, tp;
    
    //--- Use UI-configured distances (user can edit these live)
    sl = bid + g_UI_StopLoss * g_Symbol.Point();
    tp = bid - g_UI_TakeProfit * g_Symbol.Point();
    
    Print("BEFORE Normalize: Bid=", bid, " SL=", sl, " (", (sl-bid)/g_Symbol.Point(), " pts) TP=", tp, " (", (bid-tp)/g_Symbol.Point(), " pts)");
    
    //--- Normalize and validate stop levels
    NormalizeStops(bid, sl, tp, false);
    
    Print("AFTER Normalize: Bid=", bid, " SL=", sl, " TP=", tp);
    
    //--- Use UI-configured lot size
    double lotSize = g_UI_LotSize;
    
    //--- Ensure lot size meets broker requirements
    double minLot = g_Symbol.LotsMin();
    double maxLot = g_Symbol.LotsMax();
    double lotStep = g_Symbol.LotsStep();
    
    lotSize = MathMax(lotSize, minLot);
    lotSize = MathMin(lotSize, maxLot);
    lotSize = NormalizeDouble(MathFloor(lotSize / lotStep) * lotStep, 2);
    
    Print("EXECUTING SELL: Lot=", lotSize, " Bid=", bid, " SL=", sl, " TP=", tp);
    
    if(g_Trade.Sell(lotSize, _Symbol, bid, sl, tp, "DolphinPro v5.2 MANUAL SELL")) {
        Print("✓ MANUAL SELL SUCCESS: Lot=", lotSize, " Entry=", bid, " SL=", sl, " TP=", tp);
        Alert("✓ SELL ORDER EXECUTED!\n\nLot: ", lotSize, "\nEntry: ", bid, "\nSL: ", sl, " (", (int)((sl-bid)/g_Symbol.Point()), " pts)\nTP: ", tp, " (", (int)((bid-tp)/g_Symbol.Point()), " pts)");
        TriggerTradeAlert();
    } else {
        int error = GetLastError();
        Print("❌ MANUAL SELL FAILED with error: ", error);
        PrintTradeError(error);
        Alert("❌ SELL FAILED!\n\nError: ", error, "\n\nCheck Experts log for full details");
    }
}

//+------------------------------------------------------------------+
//| Toggle Strategy                                                    |
//+------------------------------------------------------------------+
void ToggleStrategy()
{
    if(g_CurrentStrategy == STRATEGY_ORIGINAL) {
        g_CurrentStrategy = STRATEGY_SMC;
        Print("✓ Strategy switched to: SMART MONEY CONCEPTS (SMC)");
        Alert("📊 STRATEGY CHANGED\n\nNow using: SMART MONEY CONCEPTS (SMC)");
    } else {
        g_CurrentStrategy = STRATEGY_ORIGINAL;
        Print("✓ Strategy switched to: ORIGINAL SCALPING");
        Alert("📊 STRATEGY CHANGED\n\nNow using: ORIGINAL SCALPING");
    }
}

//+------------------------------------------------------------------+
//| Auto Switch Strategy                                               |
//+------------------------------------------------------------------+
void AutoSwitchStrategy()
{
    //--- Switch based on market structure
    if(g_SMC.marketStructure == STRUCTURE_BULLISH || g_SMC.marketStructure == STRUCTURE_BEARISH) {
        if(g_CurrentStrategy != STRATEGY_SMC) {
            g_CurrentStrategy = STRATEGY_SMC;
            Print("✓ Auto-switched to SMC (Strong trend detected)");
        }
    } else if(g_SMC.marketStructure == STRUCTURE_RANGING) {
        if(g_CurrentStrategy != STRATEGY_ORIGINAL) {
            g_CurrentStrategy = STRATEGY_ORIGINAL;
            Print("✓ Auto-switched to Original (Ranging market detected)");
        }
    }
}

//+------------------------------------------------------------------+
//| Get Strategy Name                                                  |
//+------------------------------------------------------------------+
string GetStrategyName(ENUM_STRATEGY_TYPE strategy)
{
    switch(strategy) {
        case STRATEGY_ORIGINAL: return "Original Scalping";
        case STRATEGY_SMC: return "Smart Money Concepts";
        default: return "Unknown";
    }
}

//+------------------------------------------------------------------+
//| Calculate Lot Size                                                 |
//+------------------------------------------------------------------+
double CalculateLotSize()
{
    double lotSize = InitialFixedLot;
    
    if(g_RiskType == RISK_BALANCE_PERCENT) {
        double balance = AccountInfoDouble(ACCOUNT_BALANCE);
        double riskAmount = balance * (g_RiskPercent / 100.0);
        double tickValue = g_Symbol.TickValue();
        double tickSize = g_Symbol.TickSize();
        double stopLossPrice = g_StopLossPoints * g_Symbol.Point();
        lotSize = riskAmount / (stopLossPrice * tickValue / tickSize);
    }
    else if(g_RiskType == RISK_EQUITY_PERCENT) {
        double equity = AccountInfoDouble(ACCOUNT_EQUITY);
        double riskAmount = equity * (g_RiskPercent / 100.0);
        double tickValue = g_Symbol.TickValue();
        double tickSize = g_Symbol.TickSize();
        double stopLossPrice = g_StopLossPoints * g_Symbol.Point();
        lotSize = riskAmount / (stopLossPrice * tickValue / tickSize);
    }
    else {
        lotSize = g_FixedLot;
    }
    
    //--- Normalize lot size
    double minLot = g_Symbol.LotsMin();
    double maxLot = g_Symbol.LotsMax();
    double lotStep = g_Symbol.LotsStep();
    
    lotSize = MathMax(lotSize, minLot);
    lotSize = MathMin(lotSize, maxLot);
    lotSize = MathFloor(lotSize / lotStep) * lotStep;
    
    return lotSize;
}

//+------------------------------------------------------------------+
//| Count Open Positions                                               |
//+------------------------------------------------------------------+
int CountOpenPositions()
{
    int count = 0;
    for(int i = 0; i < PositionsTotal(); i++) {
        if(g_Position.SelectByIndex(i)) {
            if(g_Position.Symbol() == _Symbol && g_Position.Magic() == 777999) {
                count++;
            }
        }
    }
    return count;
}

//+------------------------------------------------------------------+
//| Manage Open Positions                                              |
//+------------------------------------------------------------------+
void ManageOpenPositions()
{
    for(int i = PositionsTotal() - 1; i >= 0; i--) {
        if(g_Position.SelectByIndex(i)) {
            if(g_Position.Symbol() == _Symbol && g_Position.Magic() == 777999) {
                //--- Early profit taking DISABLED to let trades reach TP
                //--- (Was closing at 50 points - way too early!)
                
                //--- Trailing stop
                if(g_UseTrailingStop) {
                    ApplyTrailingStop(g_Position.Ticket());
                }
            }
        }
    }
}

//+------------------------------------------------------------------+
//| Apply Trailing Stop                                                |
//+------------------------------------------------------------------+
void ApplyTrailingStop(ulong ticket)
{
    if(!g_Position.SelectByTicket(ticket)) return;
    
    double ask = g_Symbol.Ask();
    double bid = g_Symbol.Bid();
    double currentSL = g_Position.StopLoss();
    double currentTP = g_Position.TakeProfit();
    
    if(g_Position.Type() == POSITION_TYPE_BUY) {
        double newSL = bid - g_TrailingStopPoints * g_Symbol.Point();
        if(newSL > currentSL + 10 * g_Symbol.Point()) {
            g_Trade.PositionModify(ticket, newSL, currentTP);
        }
    }
    else if(g_Position.Type() == POSITION_TYPE_SELL) {
        double newSL = ask + g_TrailingStopPoints * g_Symbol.Point();
        if(newSL < currentSL - 10 * g_Symbol.Point() || currentSL == 0) {
            g_Trade.PositionModify(ticket, newSL, currentTP);
        }
    }
}

//+------------------------------------------------------------------+
//| Close All Positions                                                |
//+------------------------------------------------------------------+
void CloseAllPositions()
{
    for(int i = PositionsTotal() - 1; i >= 0; i--) {
        if(g_Position.SelectByIndex(i)) {
            if(g_Position.Symbol() == _Symbol && g_Position.Magic() == 777999) {
                double profit = g_Position.Profit();
                g_Trade.PositionClose(g_Position.Ticket());
                
                if(profit > 0) {
                    g_WinningTrades++;
                    g_TotalProfit += profit;
                    g_DailyProfit += profit;
                } else {
                    g_LosingTrades++;
                    g_TotalLoss += MathAbs(profit);
                    g_DailyProfit += profit;
                }
            }
        }
    }
}

//+------------------------------------------------------------------+
//| Close Profitable Positions Only                                   |
//+------------------------------------------------------------------+
void CloseProfitablePositions()
{
    int closed = 0;
    for(int i = PositionsTotal() - 1; i >= 0; i--) {
        if(g_Position.SelectByIndex(i)) {
            if(g_Position.Symbol() == _Symbol && g_Position.Magic() == 777999) {
                double profit = g_Position.Profit();
                if(profit > 0) {
                    if(g_Trade.PositionClose(g_Position.Ticket())) {
                        closed++;
                        g_WinningTrades++;
                        g_TotalProfit += profit;
                        g_DailyProfit += profit;
                    }
                }
            }
        }
    }
    
    if(closed > 0) {
        Print("✓ Closed ", closed, " profitable trade(s)");
        Alert("💰 PROFITABLE TRADES CLOSED\n\n", closed, " winning position(s) closed");
    } else {
        Print("ℹ No profitable trades to close");
        Alert("ℹ NO PROFITABLE TRADES\n\nAll current trades are at loss or breakeven");
    }
}

//+------------------------------------------------------------------+
//| Close Losing Positions Only                                       |
//+------------------------------------------------------------------+
void CloseLosingPositions()
{
    int closed = 0;
    for(int i = PositionsTotal() - 1; i >= 0; i--) {
        if(g_Position.SelectByIndex(i)) {
            if(g_Position.Symbol() == _Symbol && g_Position.Magic() == 777999) {
                double profit = g_Position.Profit();
                if(profit < 0) {
                    if(g_Trade.PositionClose(g_Position.Ticket())) {
                        closed++;
                        g_LosingTrades++;
                        g_TotalLoss += MathAbs(profit);
                        g_DailyProfit += profit;
                    }
                }
            }
        }
    }
    
    if(closed > 0) {
        Print("✓ Closed ", closed, " losing trade(s)");
        Alert("⚠️ LOSING TRADES CLOSED\n\n", closed, " losing position(s) closed");
    } else {
        Print("ℹ No losing trades to close");
        Alert("ℹ NO LOSING TRADES\n\nAll current trades are profitable or breakeven");
    }
}

//+------------------------------------------------------------------+
//| Print Trade Error                                                  |
//+------------------------------------------------------------------+
void PrintTradeError(int error)
{
    string errorMsg = "";
    
    if(error == 4752 || error == 4753) {
        errorMsg = "🚨 AUTO TRADING DISABLED! Click 'Algo Trading' button (make it GREEN)";
    }
    else if(error == 4756 || error == 130) {
        errorMsg = "⚠️ INVALID STOPS! SL/TP too close. Increase stop loss distance";
    }
    else if(error == 134 || error == 10019 || error == 10020) {
        errorMsg = "💰 INSUFFICIENT FUNDS! Reduce lot size or deposit more";
    }
    else if(error == 131 || error == 10011) {
        errorMsg = "📊 INVALID LOT SIZE! Check broker's minimum lot size";
    }
    else if(error == 133) {
        errorMsg = "🔒 TRADING DISABLED! Market closed or symbol not tradeable";
    }
    else if(error == 138) {
        errorMsg = "⚡ REQUOTE! Price moved, EA will retry on next signal";
    }
    else {
        errorMsg = StringFormat("❌ ERROR %d - Check MT5 documentation", error);
    }
    
    Print(errorMsg);
}

//+------------------------------------------------------------------+
//| Check Daily Reset                                                  |
//+------------------------------------------------------------------+
void CheckDailyReset()
{
    datetime currentTime = TimeCurrent();
    MqlDateTime timeStruct;
    TimeToStruct(currentTime, timeStruct);
    
    MqlDateTime lastCheckStruct;
    TimeToStruct(g_LastDayCheck, lastCheckStruct);
    
    if(timeStruct.day != lastCheckStruct.day) {
        // Print yesterday's results
        Print("═══════════════════════════════════");
        Print("  END OF DAY REPORT");
        Print("═══════════════════════════════════");
        Print("Yesterday's P/L: $", DoubleToString(g_DailyProfit, 2));
        Print("═══════════════════════════════════");
        
        // Reset for new day
        g_DailyProfit = 0;
        g_DailyStartBalance = AccountInfoDouble(ACCOUNT_BALANCE);
        g_LastDayCheck = currentTime;
        Print("✓ New trading day started");
    }
}

//+------------------------------------------------------------------+
//| Create Advanced UI                                                 |
//+------------------------------------------------------------------+
void CreateAdvancedUI()
{
    int yPos = g_PanelY;
    
    //--- Panel background
    ObjectCreate(0, g_PanelBg, OBJ_RECTANGLE_LABEL, 0, 0, 0);
    ObjectSetInteger(0, g_PanelBg, OBJPROP_XDISTANCE, g_PanelX);
    ObjectSetInteger(0, g_PanelBg, OBJPROP_YDISTANCE, yPos);
    ObjectSetInteger(0, g_PanelBg, OBJPROP_XSIZE, g_PanelWidth);
    ObjectSetInteger(0, g_PanelBg, OBJPROP_YSIZE, g_PanelHeight);
    ObjectSetInteger(0, g_PanelBg, OBJPROP_BGCOLOR, UI_BackgroundColor);
    ObjectSetInteger(0, g_PanelBg, OBJPROP_BORDER_TYPE, BORDER_FLAT);
    ObjectSetInteger(0, g_PanelBg, OBJPROP_CORNER, CORNER_LEFT_UPPER);
    ObjectSetInteger(0, g_PanelBg, OBJPROP_SELECTABLE, false);
    ObjectSetInteger(0, g_PanelBg, OBJPROP_BACK, true);
    
    //--- Header
    ObjectCreate(0, g_PanelHeader, OBJ_RECTANGLE_LABEL, 0, 0, 0);
    ObjectSetInteger(0, g_PanelHeader, OBJPROP_XDISTANCE, g_PanelX);
    ObjectSetInteger(0, g_PanelHeader, OBJPROP_YDISTANCE, yPos);
    ObjectSetInteger(0, g_PanelHeader, OBJPROP_XSIZE, g_PanelWidth);
    ObjectSetInteger(0, g_PanelHeader, OBJPROP_YSIZE, 35);
    ObjectSetInteger(0, g_PanelHeader, OBJPROP_BGCOLOR, UI_HeaderColor);
    ObjectSetInteger(0, g_PanelHeader, OBJPROP_BORDER_TYPE, BORDER_FLAT);
    ObjectSetInteger(0, g_PanelHeader, OBJPROP_CORNER, CORNER_LEFT_UPPER);
    ObjectSetInteger(0, g_PanelHeader, OBJPROP_SELECTABLE, false);
    ObjectSetInteger(0, g_PanelHeader, OBJPROP_BACK, true);
    
    //--- Title (Dolphin + Strategy only)
    ObjectCreate(0, g_PanelTitle, OBJ_LABEL, 0, 0, 0);
    ObjectSetInteger(0, g_PanelTitle, OBJPROP_XDISTANCE, g_PanelX + 10);
    ObjectSetInteger(0, g_PanelTitle, OBJPROP_YDISTANCE, yPos + 10);
    ObjectSetInteger(0, g_PanelTitle, OBJPROP_CORNER, CORNER_LEFT_UPPER);
    ObjectSetInteger(0, g_PanelTitle, OBJPROP_COLOR, clrWhite);
    ObjectSetInteger(0, g_PanelTitle, OBJPROP_FONTSIZE, 11);
    ObjectSetString(0, g_PanelTitle, OBJPROP_FONT, "Arial Bold");
    // Dynamic title: "Dolphin Pro" when stopped, strategy when running
    string titleText = (g_TradingState == STATE_STOPPED) ? "🐬 Dolphin Pro" : "🐬 " + GetStrategyName(g_CurrentStrategy);
    ObjectSetString(0, g_PanelTitle, OBJPROP_TEXT, titleText);
    
    //--- Minimize Button
    ObjectCreate(0, g_BtnMinimize, OBJ_BUTTON, 0, 0, 0);
    ObjectSetInteger(0, g_BtnMinimize, OBJPROP_XDISTANCE, g_PanelX + g_PanelWidth - 70);
    ObjectSetInteger(0, g_BtnMinimize, OBJPROP_YDISTANCE, yPos + 5);
    ObjectSetInteger(0, g_BtnMinimize, OBJPROP_XSIZE, 30);
    ObjectSetInteger(0, g_BtnMinimize, OBJPROP_YSIZE, 25);
    ObjectSetInteger(0, g_BtnMinimize, OBJPROP_CORNER, CORNER_LEFT_UPPER);
    ObjectSetInteger(0, g_BtnMinimize, OBJPROP_COLOR, clrWhite);
    ObjectSetInteger(0, g_BtnMinimize, OBJPROP_BGCOLOR, clrDarkSlateGray);
    ObjectSetInteger(0, g_BtnMinimize, OBJPROP_FONTSIZE, 8);
    ObjectSetString(0, g_BtnMinimize, OBJPROP_FONT, "Arial Bold");
    ObjectSetString(0, g_BtnMinimize, OBJPROP_TEXT, "─");
    
    //--- Close Button
    ObjectCreate(0, g_BtnClose, OBJ_BUTTON, 0, 0, 0);
    ObjectSetInteger(0, g_BtnClose, OBJPROP_XDISTANCE, g_PanelX + g_PanelWidth - 35);
    ObjectSetInteger(0, g_BtnClose, OBJPROP_YDISTANCE, yPos + 5);
    ObjectSetInteger(0, g_BtnClose, OBJPROP_XSIZE, 30);
    ObjectSetInteger(0, g_BtnClose, OBJPROP_YSIZE, 25);
    ObjectSetInteger(0, g_BtnClose, OBJPROP_CORNER, CORNER_LEFT_UPPER);
    ObjectSetInteger(0, g_BtnClose, OBJPROP_COLOR, clrWhite);
    ObjectSetInteger(0, g_BtnClose, OBJPROP_BGCOLOR, clrDarkRed);
    ObjectSetInteger(0, g_BtnClose, OBJPROP_FONTSIZE, 8);
    ObjectSetString(0, g_BtnClose, OBJPROP_FONT, "Arial Bold");
    ObjectSetString(0, g_BtnClose, OBJPROP_TEXT, "✖");
    
    yPos += 45;
    
    //═══════════════════════════════════════════════════════════
    // STATUS SECTION (matching image)
    //═══════════════════════════════════════════════════════════
    CreateLabel("StatusLabel", "Status:", g_PanelX + 18, yPos, 9, clrSilver);
    CreateLabel("StatusVal", "STOPPED", g_PanelX + 180, yPos, 10, clrRed);
    yPos += 25;
    
    CreateLabel("BalanceLabel", "Balance:", g_PanelX + 18, yPos, 9, clrSilver);
    CreateLabel("BalanceVal", "$0.00", g_PanelX + 180, yPos, 10, clrCyan);
    yPos += 25;
    
    CreateLabel("EquityLabel", "Equity:", g_PanelX + 18, yPos, 9, clrSilver);
    CreateLabel("EquityVal", "$0.00", g_PanelX + 180, yPos, 10, clrCyan);
    yPos += 25;
    
    CreateLabel("RunningLabel", "Running Trades:", g_PanelX + 18, yPos, 9, clrSilver);
    CreateLabel("RunningVal", "0", g_PanelX + 180, yPos, 10, clrYellow);
    yPos += 25;
    
    CreateLabel("DailyLabel", "Daily P/L:", g_PanelX + 18, yPos, 9, clrSilver);
    CreateLabel("DailyPLVal", "$0.00", g_PanelX + 180, yPos, 10, clrLime);
    yPos += 25;
    
    CreateLabel("TotalLabel", "Total P/L:", g_PanelX + 18, yPos, 9, clrSilver);
    CreateLabel("ProfitVal", "$0.00", g_PanelX + 180, yPos, 10, clrLime);
    yPos += 25;
    
    CreateLabel("WinLabel", "Win Rate:", g_PanelX + 18, yPos, 9, clrSilver);
    CreateLabel("WinRateVal", "0.0%", g_PanelX + 180, yPos, 10, clrLime);
    yPos += 30;
    
    //═══════════════════════════════════════════════════════════
    // PARAMETERS SECTION (centered header)
    //═══════════════════════════════════════════════════════════
    CreateSectionHeader("ParamsHeader", "PARAMETERS", yPos);
    yPos += 25;
    
    CreateLabel("LotLabel", "Lot Size:", g_PanelX + 18, yPos, 9, clrSilver);
    CreateEditBox("Lot", DoubleToString(g_UI_LotSize, 2), g_PanelX + 180, yPos - 3, 150, 24);
    yPos += 32;
    
    CreateLabel("MaxLabel", "Max Trades:", g_PanelX + 18, yPos, 9, clrSilver);
    CreateEditBox("MaxTrades", IntegerToString(g_UI_MaxTrades), g_PanelX + 180, yPos - 3, 150, 24);
    yPos += 32;
    
    CreateLabel("RRLabel", "Risk:Reward (1:X):", g_PanelX + 18, yPos, 9, clrSilver);
    CreateEditBox("RR", DoubleToString(g_UI_RiskReward, 1), g_PanelX + 180, yPos - 3, 150, 24);
    yPos += 32;
    
    CreateLabel("SLLabel", "Stop Loss (pts):", g_PanelX + 18, yPos, 9, clrSilver);
    CreateEditBox("SL", IntegerToString(g_UI_StopLoss), g_PanelX + 180, yPos - 3, 150, 24);
    yPos += 32;
    
    CreateLabel("TPLabel", "Take Profit (pts):", g_PanelX + 18, yPos, 9, clrSilver);
    CreateLabel("TPValue", IntegerToString(g_UI_TakeProfit), g_PanelX + 180, yPos, 10, clrLime);
    yPos += 35;
    
    //═══════════════════════════════════════════════════════════
    // STRATEGY TOGGLE (centered header)
    //═══════════════════════════════════════════════════════════
    CreateSectionHeader("StrategyHeader", "STRATEGY", yPos);
    yPos += 25;
    CreateButton(g_BtnStrategyToggle, "TOGGLE STRATEGY", g_PanelX + 15, yPos, 350, 35, C'120,60,180');
    yPos += 45;
    
    //═══════════════════════════════════════════════════════════
    // MANUAL TRADING (centered header)
    //═══════════════════════════════════════════════════════════
    CreateSectionHeader("ManualExec", "MANUAL TRADING", yPos);
    yPos += 25;
    
    CreateButton(g_BtnBuyNow, "🔼 BUY", g_PanelX + 15, yPos, 165, 40, C'40,140,80');
    CreateButton(g_BtnSellNow, "🔽 SELL", g_PanelX + 195, yPos, 170, 40, C'200,60,60');
    yPos += 50;
    
    //═══════════════════════════════════════════════════════════
    // AUTO TRADING (centered header)
    //═══════════════════════════════════════════════════════════
    CreateSectionHeader("Controls", "AUTO TRADING", yPos);
    yPos += 25;
    
    CreateButton(g_BtnPrefix + "Start", "▶ START", g_PanelX + 15, yPos, 110, 35, C'40,140,80');
    CreateButton(g_BtnPrefix + "Pause", "⏸ PAUSE", g_PanelX + 135, yPos, 110, 35, C'200,140,0');
    CreateButton(g_BtnPrefix + "Stop", "⏹ STOP", g_PanelX + 255, yPos, 110, 35, C'200,60,60');
    yPos += 45;
    
    //═══════════════════════════════════════════════════════════
    // BULK OPERATIONS (3 buttons in a row)
    //═══════════════════════════════════════════════════════════
    CreateSectionHeader("PosMgmt", "BULK OPERATIONS", yPos);
    yPos += 25;
    
    // Three buttons in a row (within panel bounds)
    CreateButton(g_BtnCloseProfitable, "💰 Profit", g_PanelX + 15, yPos, 110, 35, C'40,130,70');
    CreateButton(g_BtnCloseLosing, "✖ Loss", g_PanelX + 135, yPos, 110, 35, C'160,50,50');
    CreateButton(g_BtnPrefix + "CloseAll", "⊗ All", g_PanelX + 255, yPos, 110, 35, C'120,40,40');
    yPos += 45; // Add bottom margin
    
    ChartRedraw();
}

//+------------------------------------------------------------------+
//| Update Advanced UI                                                 |
//+------------------------------------------------------------------+
void UpdateAdvancedUI()
{
    //--- Update strategy
    ObjectSetString(0, g_LabelPrefix + "StrategyVal", OBJPROP_TEXT, GetStrategyName(g_CurrentStrategy));
    //--- Update title: "Dolphin Pro" when stopped, strategy when running
    string titleText = (g_TradingState == STATE_STOPPED) ? "🐬 Dolphin Pro" : "🐬 " + GetStrategyName(g_CurrentStrategy);
    ObjectSetString(0, g_PanelTitle, OBJPROP_TEXT, titleText);
    
    //--- Update market type
    ObjectSetString(0, g_LabelPrefix + "MarketVal", OBJPROP_TEXT, GetMarketTypeName(g_CurrentMarketType));
    
    //--- Update auto-config values
    ObjectSetString(0, g_LabelPrefix + "ConfigVal", OBJPROP_TEXT, 
                    StringFormat("SL:%d TP:%d Lot:%.2f", 
                    (int)g_MarketConfig.stopLossPoints, 
                    (int)g_MarketConfig.takeProfitPoints,
                    g_MarketConfig.defaultLotSize));
    
    //--- Update statistics
    // Balance and Equity
    ObjectSetString(0, g_LabelPrefix + "BalanceVal", OBJPROP_TEXT, StringFormat("$%.2f", AccountInfoDouble(ACCOUNT_BALANCE)));
    ObjectSetString(0, g_LabelPrefix + "EquityVal", OBJPROP_TEXT, StringFormat("$%.2f", AccountInfoDouble(ACCOUNT_EQUITY)));
    
    // Running trades count
    int runningTrades = CountOpenPositions();
    ObjectSetString(0, g_LabelPrefix + "RunningVal", OBJPROP_TEXT, IntegerToString(runningTrades));
    
    // Real-time P/L calculation (closed + open positions)
    double closedPL = g_TotalProfit - g_TotalLoss;
    double openPL = 0;
    
    // Calculate unrealized P/L from open positions
    for(int i = PositionsTotal() - 1; i >= 0; i--) {
        ulong ticket = PositionGetTicket(i);
        if(ticket > 0 && PositionGetString(POSITION_SYMBOL) == _Symbol) {
            if(PositionGetInteger(POSITION_MAGIC) == 777999) {
                openPL += PositionGetDouble(POSITION_PROFIT);
            }
        }
    }
    
    // Total P/L with +/- sign and color
    double totalPL = closedPL + openPL;
    color plColor = (totalPL >= 0) ? clrLime : clrRed;
    string plSign = (totalPL >= 0) ? "+" : "";
    ObjectSetString(0, g_LabelPrefix + "ProfitVal", OBJPROP_TEXT, StringFormat("%s$%.2f", plSign, totalPL));
    ObjectSetInteger(0, g_LabelPrefix + "ProfitVal", OBJPROP_COLOR, plColor);
    
    //--- Update Daily P/L (real-time with open positions)
    double dailyOpenPL = openPL; // Include open P/L in daily
    double dailyTotal = g_DailyProfit + dailyOpenPL;
    color dailyColor = (dailyTotal >= 0) ? clrLime : clrRed;
    string dailySign = (dailyTotal >= 0) ? "+" : "";
    ObjectSetString(0, g_LabelPrefix + "DailyPLVal", OBJPROP_TEXT, StringFormat("%s$%.2f", dailySign, dailyTotal));
    ObjectSetInteger(0, g_LabelPrefix + "DailyPLVal", OBJPROP_COLOR, dailyColor);
    
    double winRate = (g_TotalTradesOpened > 0) ? (g_WinningTrades * 100.0 / g_TotalTradesOpened) : 0;
    ObjectSetString(0, g_LabelPrefix + "WinRateVal", OBJPROP_TEXT, StringFormat("%.1f%%", winRate));
    
    //--- Update only TP (calculated value, not editable)
    ObjectSetString(0, g_LabelPrefix + "TPValue", OBJPROP_TEXT, IntegerToString(g_UI_TakeProfit));
    
    //--- SMC zones shown on chart only (not in panel)
    
    //--- Update status
    string statusText = "STOPPED";
    color statusColor = clrRed;
    if(g_TradingState == STATE_RUNNING) {
        statusText = "RUNNING";
        statusColor = clrLime;
    } else if(g_TradingState == STATE_PAUSED) {
        statusText = "PAUSED";
        statusColor = clrOrange;
    }
    ObjectSetString(0, g_LabelPrefix + "StatusVal", OBJPROP_TEXT, statusText);
    ObjectSetInteger(0, g_LabelPrefix + "StatusVal", OBJPROP_COLOR, statusColor);
}

//+------------------------------------------------------------------+
//| Delete Advanced UI                                                 |
//+------------------------------------------------------------------+
void DeleteAdvancedUI()
{
    ObjectsDeleteAll(0, "DolphinPro");
}

//+------------------------------------------------------------------+
//| Create Label                                                       |
//+------------------------------------------------------------------+
void CreateLabel(string name, string text, int x, int y, int fontSize, color clr)
{
    string objName = g_LabelPrefix + name;
    ObjectCreate(0, objName, OBJ_LABEL, 0, 0, 0);
    ObjectSetInteger(0, objName, OBJPROP_XDISTANCE, x);
    ObjectSetInteger(0, objName, OBJPROP_YDISTANCE, y);
    ObjectSetInteger(0, objName, OBJPROP_CORNER, CORNER_LEFT_UPPER);
    ObjectSetInteger(0, objName, OBJPROP_COLOR, clr);
    ObjectSetInteger(0, objName, OBJPROP_FONTSIZE, fontSize);
    ObjectSetString(0, objName, OBJPROP_FONT, "Arial");
    ObjectSetString(0, objName, OBJPROP_TEXT, text);
}

//+------------------------------------------------------------------+
//| Create Section Header (Centered with Full Decorators)             |
//+------------------------------------------------------------------+
void CreateSectionHeader(string name, string text, int y)
{
    string objName = g_LabelPrefix + name;
    
    // Calculate center position for text
    int centerX = g_PanelX + (g_PanelWidth / 2);
    
    // Create centered label with decorators
    string headerText = "════════ " + text + " ════════";
    
    ObjectCreate(0, objName, OBJ_LABEL, 0, 0, 0);
    ObjectSetInteger(0, objName, OBJPROP_XDISTANCE, centerX);
    ObjectSetInteger(0, objName, OBJPROP_YDISTANCE, y);
    ObjectSetInteger(0, objName, OBJPROP_CORNER, CORNER_LEFT_UPPER);
    ObjectSetInteger(0, objName, OBJPROP_ANCHOR, ANCHOR_CENTER);  // Center alignment
    ObjectSetInteger(0, objName, OBJPROP_COLOR, C'255,215,0');
    ObjectSetInteger(0, objName, OBJPROP_FONTSIZE, 8);  // Smaller font
    ObjectSetString(0, objName, OBJPROP_FONT, "Arial");
    ObjectSetString(0, objName, OBJPROP_TEXT, headerText);
}

//+------------------------------------------------------------------+
//| Create Button                                                      |
//+------------------------------------------------------------------+
void CreateButton(string name, string text, int x, int y, int width, int height, color bgColor)
{
    ObjectCreate(0, name, OBJ_BUTTON, 0, 0, 0);
    ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
    ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
    ObjectSetInteger(0, name, OBJPROP_XSIZE, width);
    ObjectSetInteger(0, name, OBJPROP_YSIZE, height);
    ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
    ObjectSetInteger(0, name, OBJPROP_COLOR, clrWhite);
    ObjectSetInteger(0, name, OBJPROP_BGCOLOR, bgColor);
    ObjectSetInteger(0, name, OBJPROP_FONTSIZE, 9);
    ObjectSetString(0, name, OBJPROP_FONT, "Arial Bold");
    ObjectSetString(0, name, OBJPROP_TEXT, text);
}

//+------------------------------------------------------------------+
//| Create Edit Box                                                    |
//+------------------------------------------------------------------+
void CreateEditBox(string name, string text, int x, int y, int width, int height)
{
    string objName = g_EditPrefix + name;
    ObjectCreate(0, objName, OBJ_EDIT, 0, 0, 0);
    ObjectSetInteger(0, objName, OBJPROP_XDISTANCE, x);
    ObjectSetInteger(0, objName, OBJPROP_YDISTANCE, y);
    ObjectSetInteger(0, objName, OBJPROP_XSIZE, width);
    ObjectSetInteger(0, objName, OBJPROP_YSIZE, height);
    ObjectSetInteger(0, objName, OBJPROP_CORNER, CORNER_LEFT_UPPER);
    ObjectSetInteger(0, objName, OBJPROP_COLOR, clrWhite);
    ObjectSetInteger(0, objName, OBJPROP_BGCOLOR, C'35,35,45');
    ObjectSetInteger(0, objName, OBJPROP_BORDER_COLOR, C'70,130,180');
    ObjectSetInteger(0, objName, OBJPROP_FONTSIZE, 9);
    ObjectSetString(0, objName, OBJPROP_FONT, "Arial");
    ObjectSetString(0, objName, OBJPROP_TEXT, text);
    ObjectSetInteger(0, objName, OBJPROP_ALIGN, ALIGN_CENTER);
}

//+------------------------------------------------------------------+
//| Update Panel Size                                                  |
//+------------------------------------------------------------------+
void UpdatePanelSize()
{
    if(g_IsMinimized) {
        ObjectSetInteger(0, g_PanelBg, OBJPROP_YSIZE, g_MinimizedHeight);
        ObjectSetString(0, g_BtnMinimize, OBJPROP_TEXT, "□");
        
        // Hide all objects except header
        for(int i = ObjectsTotal(0, 0, -1) - 1; i >= 0; i--) {
            string objName = ObjectName(0, i, 0, -1);
            if(StringFind(objName, "DolphinPro") >= 0 && 
               objName != g_PanelBg && 
               objName != g_PanelHeader && 
               objName != g_PanelTitle &&
               objName != g_BtnMinimize &&
               objName != g_BtnClose) {
                ObjectSetInteger(0, objName, OBJPROP_TIMEFRAMES, OBJ_NO_PERIODS);
            }
        }
    } else {
        ObjectSetInteger(0, g_PanelBg, OBJPROP_YSIZE, g_PanelHeight);
        ObjectSetString(0, g_BtnMinimize, OBJPROP_TEXT, "─");
        
        // Show all objects
        for(int i = ObjectsTotal(0, 0, -1) - 1; i >= 0; i--) {
            string objName = ObjectName(0, i, 0, -1);
            if(StringFind(objName, "DolphinPro") >= 0) {
                ObjectSetInteger(0, objName, OBJPROP_TIMEFRAMES, OBJ_ALL_PERIODS);
            }
        }
    }
    ChartRedraw();
}

//+------------------------------------------------------------------+
//| Trigger Trade Alert                                                |
//+------------------------------------------------------------------+
void TriggerTradeAlert()
{
    if(UI_EnableAlerts) {
        g_IsAlerting = true;
        g_LastAlertTime = TimeCurrent();
        g_AlertBlinkCount = 0;
    }
    
    if(UI_EnableSoundAlerts) {
        PlaySound("alert.wav");
    }
}

//+------------------------------------------------------------------+
//| Update Alerts                                                      |
//+------------------------------------------------------------------+
void UpdateAlerts()
{
    if(!g_IsAlerting) return;
    
    if(TimeCurrent() - g_LastAlertTime > 5) {
        g_IsAlerting = false;
        return;
    }
    
    if(g_AlertBlinkCount % 2 == 0) {
        ObjectSetInteger(0, g_PanelHeader, OBJPROP_BGCOLOR, UI_AlertColor1);
    } else {
        ObjectSetInteger(0, g_PanelHeader, OBJPROP_BGCOLOR, UI_AlertColor2);
    }
    
    g_AlertBlinkCount++;
}
//+------------------------------------------------------------------+
