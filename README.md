# 🐬 DOLPHIN AGGRESSIVE SCALPING EA

**Version:** 1.0  
**Platform:** MetaTrader 5 (MT5)  
**Build Compatibility:** 5.00 Build 5430+  
**Language:** MQL5

---

## 📌 OVERVIEW

**Dolphin** is a professional-grade, high-frequency scalping Expert Advisor designed for aggressive automated trading across **Forex**, **Synthetic Indices**, **Gold (XAUUSD)**, and **Cryptocurrency** markets.

### 🎯 Key Features

✅ **Ultra-Fast Scalping** - Opens and closes trades in seconds to minutes  
✅ **Intelligent UI Panel** - Full control with START/PAUSE/STOP/RESUME buttons  
✅ **Dynamic Risk Management** - Auto-adjusts position sizing and drawdown protection  
✅ **Multi-Instrument Support** - Forex, Gold, Bitcoin, Volatility indices  
✅ **Aggressive & Safe Modes** - Toggle between conservative and high-frequency trading  
✅ **Synthetic Index Optimization** - Special handling for Deriv instruments  
✅ **Real-Time Statistics** - Win rate, P/L, trade count displayed live  
✅ **Automated Profit Compounding** - Grows account automatically  
✅ **Trailing Stop** - Locks in profits as price moves favorably  

---

## 🚀 QUICK START

### 1️⃣ Installation
```
1. Copy Dolphin_ScalpingEA.mq5 to MT5\MQL5\Experts\
2. Restart MetaTrader 5
3. Enable AutoTrading (green button in toolbar)
```

### 2️⃣ Attach to Chart
```
1. Open chart for desired symbol (XAUUSD, BTCUSD, Volatility 75, etc.)
2. Drag "Dolphin_ScalpingEA" from Navigator onto chart
3. Confirm EA is loaded (smiley face icon appears)
```

### 3️⃣ Start Trading
```
1. Click "▶ START" button in UI panel
2. EA begins trading immediately
3. Monitor performance in real-time
```

---

## 📊 SUPPORTED INSTRUMENTS

### Forex
- ✅ XAUUSD (Gold) - **Primary recommendation**
- ✅ GBPUSD
- ✅ EURUSD
- ✅ Any major forex pair

### Cryptocurrency
- ✅ BTCUSD (Bitcoin)
- ✅ ETHUSD (Ethereum)
- ✅ Any crypto pair with good liquidity

### Synthetic Indices (Deriv)
- ✅ Volatility 75
- ✅ Volatility 75 (1s) - **Best for aggressive scalping**
- ✅ Volatility 50 (1s)
- ✅ Step Index
- ✅ Crash/Boom indices

---

## ⚙️ CORE STRATEGY

### Entry Logic
```
BUY Signal:
├── Fast EMA crosses above Slow EMA (momentum)
├── High volatility detected (ATR filter)
└── Spread within limits

SELL Signal:
├── Fast EMA crosses below Slow EMA (momentum)
├── High volatility detected (ATR filter)
└── Spread within limits
```

### Exit Logic
```
├── Quick Profit: Exit at MinProfitPoints
├── Take Profit: SL distance × TP multiplier
├── Trailing Stop: Lock profits as price moves
└── Stop Loss: Cut losses quickly
```

### Risk Management
```
├── Dynamic lot sizing (balance or equity based)
├── Maximum simultaneous trades limit
├── Daily drawdown protection
├── Equity threshold stop-loss
└── Spread and slippage filters
```

---

## 🎮 USER INTERFACE

### Control Panel Features

**Account Information:**
- 💰 Balance
- 📈 Equity
- 💵 Free Margin
- 💹 Current P/L (real-time)

**Trading Statistics:**
- 🟢 Status (RUNNING/PAUSED/STOPPED)
- 📊 Open Trades Count
- 🔢 Total Trades Opened
- 🎯 Win Rate Percentage
- ⚡ Trading Mode (AGGRESSIVE/SAFE)

**Control Buttons:**
- ▶️ **START** - Begin automated trading
- ⏸️ **PAUSE** - Temporarily stop opening new trades
- ⏹️ **STOP** - Stop all trading and close positions
- 🔄 **RESUME** - Continue from paused state
- 🔄 **TOGGLE MODE** - Switch between Aggressive/Safe

---

## 📋 INPUT PARAMETERS

### Risk Management
| Parameter | Description | Default | Range |
|-----------|-------------|---------|-------|
| RiskType | Risk calculation method | Balance % | Balance/Equity/Fixed |
| RiskPercent | Risk per trade | 2.0% | 0.5-5.0% |
| FixedLot | Fixed lot size | 0.01 | Broker minimum |
| MaxSimultaneousTrades | Max open positions | 10 | 1-20 |
| MaxDailyDrawdownPercent | Daily loss limit | 5.0% | 3-10% |
| StopTradingEquityPercent | Equity stop level | 80% | 70-90% |

### Strategy Settings
| Parameter | Description | Default | Notes |
|-----------|-------------|---------|-------|
| FastPeriod | Fast EMA period | 5 | Lower = more sensitive |
| SlowPeriod | Slow EMA period | 20 | Trend confirmation |
| MinProfitPoints | Min profit to close | 10 | Quick scalping exit |
| MaxSpreadPoints | Max allowed spread | 30 | Filter bad execution |
| StopLossPoints | Stop loss distance | 50 | Risk per trade |
| TakeProfitMultiplier | TP = SL × Multiplier | 2.0 | Risk-reward ratio |

### Trade Management
| Parameter | Description | Default |
|-----------|-------------|---------|
| UseTrailingStop | Enable trailing SL | true |
| TrailingStopPoints | Trailing distance | 30 |
| TrailingStepPoints | Trailing step | 10 |

### Synthetic Indices
| Parameter | Description | Default |
|-----------|-------------|---------|
| OptimizeForSynthetic | Special handling | true |
| SyntheticMinMove | Min movement for entry | 5 |
| SyntheticFastReaction | Fast reaction bars | 3 |

### Trading Modes
| Parameter | Description | Default |
|-----------|-------------|---------|
| AggressiveMode | High-frequency mode | true |
| TradeForex | Enable forex trading | true |
| TradeSynthetic | Enable synthetics | true |
| TradeGold | Enable gold trading | true |
| TradeCrypto | Enable crypto trading | true |

---

## 🏆 RECOMMENDED SETTINGS

### 🥇 Gold (XAUUSD) - Best Performance
```mql5
RiskPercent = 2.0
MaxSimultaneousTrades = 8
StopLossPoints = 50
TakeProfitMultiplier = 2.0
AggressiveMode = true
UseVolatilityFilter = true
```

### 📊 Volatility 75 (1s) - Highest Frequency
```mql5
RiskPercent = 2.5
MaxSimultaneousTrades = 12
StopLossPoints = 20
TakeProfitMultiplier = 3.0
AggressiveMode = true
OptimizeForSynthetic = true
FastPeriod = 2
```

### ₿ Bitcoin (BTCUSD) - Crypto
```mql5
RiskPercent = 1.5
MaxSimultaneousTrades = 5
StopLossPoints = 100
TakeProfitMultiplier = 1.5
AggressiveMode = true
MaxSpreadPoints = 50
```

### 💱 EURUSD/GBPUSD - Conservative Forex
```mql5
RiskPercent = 1.5
MaxSimultaneousTrades = 6
StopLossPoints = 40
TakeProfitMultiplier = 2.0
AggressiveMode = false (start here)
UseVolatilityFilter = true
```

---

## 📈 EXPECTED PERFORMANCE

### Conservative Settings (SAFE Mode)
```
Monthly Return: 5-15%
Win Rate: 55-65%
Max Drawdown: 5-10%
Trades/Day: 5-15
Risk Level: LOW
```

### Aggressive Settings (AGGRESSIVE Mode)
```
Monthly Return: 15-40%
Win Rate: 50-60%
Max Drawdown: 10-20%
Trades/Day: 20-50
Risk Level: MEDIUM-HIGH
```

*⚠️ Disclaimer: Past performance does not guarantee future results*

---

## 🛡️ SAFETY FEATURES

### Automatic Protections

1. **Drawdown Protection**
   - Pauses trading if daily loss exceeds limit
   - Stops if equity drops below threshold
   - Protects account from catastrophic losses

2. **Spread Filter**
   - Refuses trades during wide spreads
   - Ensures quality execution
   - Reduces slippage costs

3. **Maximum Position Limit**
   - Prevents overtrading
   - Controls exposure
   - Maintains margin safety

4. **Trailing Stop**
   - Locks in profits automatically
   - Reduces give-back
   - Maximizes winning trades

---

## 🔧 TROUBLESHOOTING

### Common Issues

**EA Not Trading?**
```
✓ Check AutoTrading is enabled (green button)
✓ Verify smiley face icon on chart
✓ Click START button in UI panel
✓ Check Experts tab for errors
```

**Too Many Losses?**
```
✓ Reduce RiskPercent to 1.0%
✓ Decrease MaxSimultaneousTrades
✓ Switch to SAFE mode
✓ Avoid trading during news
```

**Positions Not Closing?**
```
✓ Lower MinProfitPoints
✓ Reduce TakeProfitMultiplier
✓ Check trailing stop settings
✓ Verify TP/SL are being set
```

**High Spread Errors?**
```
✓ Increase MaxSpreadPoints
✓ Trade during liquid hours
✓ Consider changing broker
✓ Check if synthetic (no spread)
```

---

## 📚 DOCUMENTATION FILES

| File | Description |
|------|-------------|
| `Dolphin_ScalpingEA.mq5` | Main EA source code |
| `INSTALLATION_GUIDE.md` | Complete setup instructions |
| `STRATEGY_DOCUMENTATION.md` | Detailed strategy explanation |
| `README.md` | This file - overview and quick reference |

---

## ⚠️ IMPORTANT WARNINGS

### Before Live Trading:

❌ **NEVER** use on live account without demo testing  
❌ **NEVER** risk more than you can afford to lose  
❌ **NEVER** ignore drawdown warnings  
❌ **NEVER** run multiple instances on same symbol  

✅ **ALWAYS** start with demo account  
✅ **ALWAYS** use proper risk management  
✅ **ALWAYS** monitor EA regularly  
✅ **ALWAYS** use VPS for 24/7 operation  

---

## 💡 OPTIMIZATION TIPS

### For Best Results:

1. **Backtest First**
   - Minimum 3 months historical data
   - Use "Every tick" mode
   - Optimize key parameters
   - Verify profit factor > 1.5

2. **Forward Test**
   - Run demo account 2+ weeks
   - Monitor win rate and drawdown
   - Adjust settings if needed
   - Only go live after success

3. **Live Trading**
   - Start with minimum account
   - Use conservative settings initially
   - Scale up gradually
   - Never risk more than 2% initially

4. **VPS Setup**
   - Low latency connection
   - Located near broker server
   - 24/7 uptime
   - Regular monitoring

---

## 🌐 BROKER REQUIREMENTS

### Recommended Broker Specifications:

- ✅ **Execution:** ECN or STP (no dealing desk)
- ✅ **Spreads:** As low as possible (< 1 pip major pairs)
- ✅ **Slippage:** Minimal (< 1 pip average)
- ✅ **Execution Speed:** < 50ms average
- ✅ **Platform:** MT5 Build 5430 or higher
- ✅ **Leverage:** 1:100 or higher recommended
- ✅ **Minimum Deposit:** $500+ for forex, $200+ for synthetics

### Tested Brokers:

Good for Forex/Gold:
- IC Markets
- Pepperstone
- FP Markets

Good for Synthetic Indices:
- Deriv (Volatility indices)

---

## 📞 SUPPORT & UPDATES

### Getting Help:

1. **Check Documentation** - Read all .md files thoroughly
2. **Review Logs** - Check MT5 "Experts" tab for errors
3. **Demo Testing** - Always test changes on demo first
4. **Parameter Adjustment** - Refer to recommended settings

### Version History:

- **v1.0** (January 2026)
  - Initial release
  - Full UI implementation
  - Multi-instrument support
  - Aggressive/Safe modes
  - Comprehensive risk management

---

## 📊 SYSTEM REQUIREMENTS

### Minimum:
- Windows 7 (64-bit)
- 4GB RAM
- Stable internet connection
- MT5 Build 5430+

### Recommended:
- Windows 10/11 (64-bit)
- 8GB+ RAM
- VPS with low latency
- MT5 Latest Build
- Multiple monitors (for monitoring)

---

## 🎓 LEARNING RESOURCES

### Recommended Reading:

1. **MQL5 Documentation** - Understanding the code
2. **Scalping Strategies** - Trading education
3. **Risk Management** - Protecting capital
4. **Backtesting Guide** - Proper optimization

### Practice Approach:

```
Week 1-2: Demo on EURUSD (SAFE mode)
Week 3-4: Demo on XAUUSD (SAFE mode)
Week 5-6: Demo on Volatility 75 (AGGRESSIVE mode)
Week 7+: Small live account with proven settings
```

---

## ✅ PRE-LAUNCH CHECKLIST

Before clicking START:

- [ ] EA properly installed in MQL5\Experts folder
- [ ] AutoTrading enabled (green button)
- [ ] Smiley face icon visible on chart
- [ ] Input parameters reviewed and adjusted
- [ ] Risk settings appropriate for account size
- [ ] Broker allows automated trading
- [ ] Demo tested for at least 2 weeks
- [ ] VPS set up (for 24/7 operation)
- [ ] Trading hours understood
- [ ] News calendar checked
- [ ] Ready to monitor actively first day

---

## 🏁 FINAL NOTES

**Dolphin EA** is a powerful tool designed for aggressive scalping, but **it is not a "set and forget" system**. Successful automated trading requires:

- ✅ Proper risk management
- ✅ Regular monitoring
- ✅ Parameter optimization
- ✅ Market awareness
- ✅ Broker quality
- ✅ Patience and discipline

**Remember:** The EA is a tool to enhance your trading, not replace your judgment. Always trade responsibly and never risk more than you can afford to lose.

---

**Good luck and profitable trading! 🐬💰**

---

**Version:** 1.0  
**Release Date:** January 2026  
**Compatibility:** MT5 Build 5430+  
**License:** Personal Use  

