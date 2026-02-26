# MATLAB Trading Platform — User Guide

## Table of Contents

1. [Installation](#1-installation)
2. [Quick Start](#2-quick-start)
3. [Tutorial Scripts](#3-tutorial-scripts)
4. [User Roles & Permissions](#4-user-roles--permissions)
5. [Dashboard](#5-dashboard)
6. [Data Providers](#6-data-providers)
7. [Signals](#7-signals)
8. [Strategies](#8-strategies)
9. [Automated Trading Engine (ATE)](#9-automated-trading-engine-ate)
10. [Paper Trading Simulator](#10-paper-trading-simulator)
11. [Broker Connections](#11-broker-connections)
12. [Portfolio Analytics](#12-portfolio-analytics)
13. [Trainer & Trainee Workflows](#13-trainer--trainee-workflows)
14. [Risk Management](#14-risk-management)
15. [Testing](#15-testing)
16. [Troubleshooting](#16-troubleshooting)
17. [Function Reference](#17-function-reference)

---

## 1. Installation

### Requirements

- MATLAB R2021b or later (R2025b recommended)
- Python 3.8 or later
- Internet connection (for pip install)

### Steps

```matlab
cd('C:\dev\trading_platform');   % Navigate to the project folder
install                          % Run the installer
```

The installer will:
1. Detect your MATLAB and Python installations automatically
2. Create required directories (`data/`, `logs/`, `profiles/`)
3. Generate `config/local_config.m` with your machine-specific paths
4. Install Python packages (numpy, pandas, scikit-learn, etc.)
5. Configure the MATLAB-Python bridge
6. Run a smoke test to verify everything works

### Verify Installation

```matlab
install_check    % Runs 12 checks — all should PASS
```

---

## 2. Quick Start

### Launch the Dashboard

```matlab
% Create a profile (first time only)
profile = um_createProfile('your_name', 'trainer');

% Open the dashboard
dash = ui_createDashboard(profile, struct( ...
    'headless', false, ...
    'symbols', {{'AAPL', 'MSFT', 'SPY', 'GOOGL'}}));
```

### Place a Paper Order (command line)

```matlab
profile = um_createProfile('demo', 'trainer');

% Build an order
oe = ui_orderEntry('create', profile);
oe = ui_orderEntry('setField', oe, 'symbol', 'AAPL');
oe = ui_orderEntry('setField', oe, 'side', 'buy');
oe = ui_orderEntry('setField', oe, 'qty', 50);
order = ui_orderEntry('buildOrder', oe);

% Execute in paper mode
fill = psim_fill(order, 185.00);
fprintf('Filled: %d shares of %s @ $%.2f\n', fill.qty, order.symbol, fill.fillPrice);
```

### Run a Quick Backtest

```matlab
% Create a strategy
strat = strat_createStrategy('rsi_strategy', {'tech_rsi'}, [1.0]);

% Generate sample bars
rng(42);
n = 252;
bars.dates  = cellstr(datestr(datenum(2025,1,1)+(0:n-1)', 'yyyy-mm-dd'));
bars.open   = cumsum(randn(n,1)*0.5) + 100;
bars.high   = bars.open + abs(randn(n,1)*0.5);
bars.low    = bars.open - abs(randn(n,1)*0.5);
bars.close  = bars.open + randn(n,1)*0.3;
bars.volume = ones(n,1) * 1e6;

% Backtest
result = pb_backtest(strat, bars);
fprintf('Return: %.1f%%  Sharpe: %.2f  MaxDD: %.1f%%\n', ...
    result.totalReturn*100, result.sharpeRatio, result.maxDrawdown*100);
```

---

## 3. Tutorial Scripts

The `demos/` folder contains 6 step-by-step tutorial scripts. Each script is self-contained and produces formatted output explaining every step. Run them in order to learn the platform from the ground up.

**Before running:** Make sure `install` and `install_check` pass (see Section 1).

### Demo 01 — User Profiles (no internet needed)

```matlab
demo_01_user_profiles
```

**What you learn:** User roles (trainer, trainee, live_trader), permissions, risk limits, profile save/load.

**What you see:** Permissions comparison table, risk limits table, allowed/denied checks with reasons, save/load confirmation.

### Demo 02 — Market Data & Charts (requires internet)

```matlab
demo_02_market_data
```

**What you learn:** Fetching live quotes and historical OHLCV bars from Yahoo Finance, plotting price charts.

**What you see:** Live quote for AAPL, 3-month bar summary. **Figure 1:** Closing price with SMA20/SMA50. **Figure 2:** Candlestick chart with volume bars.

### Demo 03 — Indicators & Signals (requires internet)

```matlab
demo_03_indicators_signals
```

**What you learn:** Computing technical indicators via Python (RSI, MACD, Bollinger Bands, etc.), dispatching signals, ranking suggestions.

**What you see:** Indicator values table, 5-signal comparison table, ranked suggestions from signal panel, drill-down on top signal. **Figure:** Price chart with Bollinger Bands + RSI subplot.

### Demo 04 — Strategy & Backtesting (requires internet)

```matlab
demo_04_strategy_backtest
```

**What you learn:** Creating strategies from signal combinations, evaluating on live data, backtesting over 1 year, comparing results.

**What you see:** 3 strategy evaluations, backtest comparison table (return, Sharpe, drawdown, win rate, trades). **Figure:** Equity curves + drawdown comparison.

### Demo 05 — Paper Trading (requires internet)

```matlab
demo_05_paper_trading
```

**What you learn:** Placing market and limit orders, tracking portfolio, computing P&L per position, selling positions.

**What you see:** Order fills with prices, portfolio state table, P&L breakdown, limit order rejection with reason, final summary.

### Demo 06 — Automated Trading Engine (requires internet)

```matlab
demo_06_ate_engine
```

**What you learn:** Creating an ATE engine, adding strategies, processing bars automatically, pause/resume, trade log.

**What you see:** Engine status updates every 10 bars, pause/resume demonstration, final trade log table, emergency stop.

### Running All Demos

To run all tutorials in sequence:

```matlab
demo_01_user_profiles
demo_02_market_data
demo_03_indicators_signals
demo_04_strategy_backtest
demo_05_paper_trading
demo_06_ate_engine
```

---

## 4. User Roles & Permissions

The platform has three user roles with different access levels:

| Capability             | Trainer | Trainee | Live Trader |
|------------------------|:-------:|:-------:|:-----------:|
| Paper trading          |   Yes   |   Yes   |     Yes     |
| Live trading           |    No   |    No   |     Yes     |
| View signals           |   Yes   |   Yes   |     Yes     |
| Create strategies      |   Yes   |    No   |     Yes     |
| Modify strategies      |   Yes   |    No   |     Yes     |
| View portfolio         |   Yes   |   Yes   |     Yes     |
| View analytics         |   Yes   |   Yes   |     Yes     |
| Manage trainees        |   Yes   |    No   |      No     |
| Approve trainee trades |   Yes   |    No   |      No     |
| Set risk limits        |   Yes   |    No   |     Yes     |
| View all positions     |   Yes   |    No   |     Yes     |
| Export reports          |   Yes   |    No   |     Yes     |
| Connect broker         |    No   |    No   |     Yes     |
| Modify ATE             |   Yes   |    No   |     Yes     |
| Delete profiles        |   Yes   |    No   |      No     |

### Creating a Profile

```matlab
% Trainer — for overseeing trainees, paper trading, strategy design
prof = um_createProfile('alice', 'trainer');

% Trainee — restricted paper trading with trainer oversight
prof = um_createProfile('bob', 'trainee');

% Live Trader — full access including live broker connections
prof = um_createProfile('carol', 'live_trader');

% With custom risk limits
prof = um_createProfile('dave', 'live_trader', struct( ...
    'max_daily_loss', 3000, ...
    'max_position_size', 25000));
```

### Saving & Loading Profiles

```matlab
um_saveProfile(profile);                % Saves to profiles/username.mat
loaded = um_loadProfile('alice');       % Loads from disk
```

### Checking Permissions

```matlab
[allowed, reason] = um_isAllowed(profile, 'live_trade');
if ~allowed
    fprintf('Denied: %s\n', reason);
end
```

---

## 5. Dashboard

The dashboard is a dark-themed trading terminal with five panels:

```
+---------------------------------------------+
| HEADER: Title | Role/User/Provider | Clock   |
+---------------------------+-----------------+
|                           |   WATCHLIST     |
|   PRICE CHART             |   AAPL  ---     |
|   (axes for OHLCV data)   |   MSFT  ---     |
|                           |   SPY   ---     |
+----------+----------------+-----------------+
| ORDER    | POSITIONS      | STATUS          |
| ENTRY    | (table)        | Provider, Cash  |
| (form)   |                | P&L, Engine     |
| [Place]  |                | [EMERGENCY STOP]|
+----------+----------------+-----------------+
```

### Options

```matlab
dash = ui_createDashboard(profile, struct( ...
    'headless', false, ...                  % true = no figure (for testing)
    'provider', 'yahooFinance', ...         % or 'alpaca'
    'symbols', {{'AAPL','MSFT','SPY'}}, ... % initial watchlist
    'title', 'My Trading Platform'));       % window title
```

### Dashboard Components

**Watchlist** — tracks symbols with last price, change, and volume:
```matlab
wl = ui_watchlist('create', {'AAPL', 'MSFT'});
wl = ui_watchlist('add', wl, 'GOOGL');
wl = ui_watchlist('update', wl, 'AAPL', struct( ...
    'price', 185.50, 'change', 2.30, 'changePct', 1.26, 'volume', 5e6));
wl = ui_watchlist('remove', wl, 'MSFT');
symbols = ui_watchlist('list', wl);
```

**Price Chart** — displays OHLCV candle/line charts with overlays:
```matlab
chart = ui_priceChart('create', struct('symbol', 'AAPL'));
chart = ui_priceChart('update', chart, ohlcvData);
chart = ui_priceChart('setMode', chart, 'line');       % 'candle' or 'line'
chart = ui_priceChart('addOverlay', chart, 'sma20', sma20Values);
```

**Equity Curve** — tracks portfolio value over time:
```matlab
ec = ui_equityCurve('create', 1000000);        % initial cash
ec = ui_equityCurve('addSnapshot', ec, 1005000);
dd = ui_equityCurve('getDrawdown', ec);         % drawdown series
ret = ui_equityCurve('getReturns', ec);         % return series
```

**Provider Switch** — change data source at runtime:
```matlab
ps = ui_providerSwitch('create', 'yahooFinance');
ps = ui_providerSwitch('switch', ps, 'alpaca');
active = ui_providerSwitch('getActive', ps);
provList = ui_providerSwitch('list', ps);
```

---

## 6. Data Providers

Two data providers are built in:

### Yahoo Finance (no API key needed)

```matlab
bars  = yf_getBars('AAPL', '2025-01-01', '2025-12-31', '1d');
quote = yf_getQuote('AAPL');
```

### Alpaca (requires API key)

```matlab
bars  = alp_getBars('AAPL', '2025-01-01', '2025-12-31', '1d');
quote = alp_getQuote('AAPL');
sub   = alp_wsSubscribe({'AAPL','MSFT'}, {'trades','quotes'});
```

### Bar Data Format

All providers return a normalized struct:

| Field       | Type     | Description            |
|-------------|----------|------------------------|
| `.timestamps` | cell   | Date strings           |
| `.open`     | double[] | Open prices            |
| `.high`     | double[] | High prices            |
| `.low`      | double[] | Low prices             |
| `.close`    | double[] | Close prices           |
| `.volume`   | double[] | Volume                 |

---

## 7. Signals

The platform includes **30 signal modules** across five categories. Each signal analyzes market data and outputs a recommendation: **buy**, **sell**, or **neutral** with a strength (0–1) and confidence (0–1).

### Signal Output Format

Every signal returns a standardized struct:

```matlab
signal.name       = 'tech_rsi';       % signal module name
signal.symbol     = 'AAPL';           % ticker
signal.direction  = 'buy';            % 'buy', 'sell', or 'neutral'
signal.strength   = 0.85;             % 0–1, how strong the signal is
signal.confidence = 0.72;             % 0–1, confidence level
signal.timestamp  = '2026-02-26 ...'; % when generated
signal.details    = struct(...);      % module-specific details
```

### Dispatching Signals

Use `sf_dispatch` to call any signal by name:

```matlab
indicators = pb_indicators(close, high, low, open, volume);
sig = sf_dispatch('tech_rsi', indicators, prevIndicators, 'AAPL');
fprintf('%s: %s (strength=%.2f)\n', sig.name, sig.direction, sig.strength);
```

### Technical Signals (10)

| Signal             | Logic                                           |
|--------------------|-------------------------------------------------|
| `tech_sma_cross`   | Buy on golden cross (SMA20 > SMA50), sell on death cross |
| `tech_rsi`         | Buy if RSI14 < 30 (oversold), sell if > 70 (overbought)  |
| `tech_macd`        | Buy on bullish histogram crossover, sell on bearish       |
| `tech_bollinger`   | Buy below lower band, sell above upper band              |
| `tech_stochastic`  | Buy if %K crosses above %D in oversold zone              |
| `tech_adx`         | Confirms trend strength (ADX > 25 = trending)            |
| `tech_obv`         | Buy if OBV and price both rising (volume confirmation)   |
| `tech_mfi`         | Buy if MFI < 20, sell if MFI > 80                        |
| `tech_atr`         | Buy if volatility low (< 1% of price), sell if high      |
| `tech_vwap`        | Buy if price above VWAP                                  |

### Statistical Signals (6)

| Signal                 | Logic                                          |
|------------------------|-------------------------------------------------|
| `stat_momentum`        | Buy if SMA momentum > 1%                        |
| `stat_mean_reversion`  | Buy if price > 3% below SMA50                   |
| `stat_zscore`          | Buy if z-score < -2.0, sell if > 2.0            |
| `stat_beta`            | Buy if high-beta and market rising               |
| `stat_correlation`     | Buy if high correlation and benchmark rising     |
| `stat_volatility`      | Buy in low-vol regime, sell in high-vol          |

### Fundamental Signals (5)

| Signal                | Logic                                           |
|-----------------------|-------------------------------------------------|
| `fund_pe_ratio`       | Buy if P/E < 0.7x sector average                |
| `fund_earnings`       | Buy if EPS growth > 10%                          |
| `fund_dividend`       | Buy if yield > 4% with positive growth           |
| `fund_book_value`     | Buy if P/B < 1.0                                 |
| `fund_revenue_growth` | Buy if revenue growth > 15%                      |

### Machine Learning Signals (5)

| Signal                   | Logic                                        |
|--------------------------|----------------------------------------------|
| `ml_trend_classifier`    | Buy if trend probability > 0.65              |
| `ml_volatility_regime`   | Buy in regime 1 (low vol), sell in regime 3  |
| `ml_mean_reversion_prob` | Buy if reversion probability > 0.7           |
| `ml_sentiment`           | Buy if NLP sentiment > 0.3                   |
| `ml_anomaly_detector`    | Sell if anomaly score > 0.8                  |

### Macro Signals (4)

| Signal                | Logic                                           |
|-----------------------|-------------------------------------------------|
| `macro_interest_rate` | Buy if rates falling, sell if rising > 0.25%     |
| `macro_inflation`     | Buy if CPI < 2%, sell if > 4%                    |
| `macro_gdp_growth`    | Buy if GDP growth > 3%, sell if < 0%             |
| `macro_unemployment`  | Buy if unemployment < 4%, sell if > 7%           |

### Computing Indicators

The `pb_indicators` function calls Python to compute all technical indicators at once:

```matlab
ind = pb_indicators(close, high, low, open, volume);
% Returns struct with: sma20, sma50, rsi14, macd_hist, bb_upper, bb_lower,
%   bb_middle, stoch_k, stoch_d, adx14, obv, mfi14, atr14, vwap, ...
```

---

## 8. Strategies

A strategy combines one or more signals with weights to produce a single recommendation.

### Creating a Strategy

```matlab
% Single-signal strategy
strat = strat_createStrategy('simple_rsi', {'tech_rsi'}, [1.0]);

% Multi-signal strategy with custom weights
strat = strat_createStrategy('multi_signal', ...
    {'tech_rsi', 'tech_macd', 'stat_momentum', 'macro_gdp_growth'}, ...
    [0.35, 0.25, 0.25, 0.15]);
% Weights are automatically normalized to sum to 1.0
```

### Evaluating a Strategy

```matlab
rec = strat_evaluate(strat, indicators, prevIndicators, 'AAPL');
fprintf('Direction: %s  Score: %.2f  Confidence: %.2f\n', ...
    rec.direction, rec.score, rec.avgConfidence);
% rec.signals contains the individual signal results
```

### Combining Signals Manually

```matlab
signals = [sig1, sig2, sig3];
weights = [0.5, 0.3, 0.2];
rec = strat_combineSignals(signals, weights);
```

### Filtering Signals

```matlab
filtered = strat_filterSignals(signals, struct( ...
    'minConfidence', 0.5, ...    % drop low-confidence signals
    'minStrength', 0.3, ...      % drop weak signals
    'direction', 'buy'));         % keep only buy signals
```

---

## 9. Automated Trading Engine (ATE)

The ATE automates the full loop: evaluate strategies, generate orders, check risk, route to broker.

### Setup

```matlab
profile = um_createProfile('algo_trader', 'live_trader');

% Create engine with options
eng = ate_create('my_engine', profile, struct( ...
    'maxOpenPositions', 10, ...
    'defaultQty', 100, ...
    'minScore', 0.1, ...
    'cooldownBars', 1));

% Add one or more strategies
strat1 = strat_createStrategy('rsi_macd', {'tech_rsi', 'tech_macd'}, [0.6, 0.4]);
strat2 = strat_createStrategy('momentum', {'stat_momentum', 'tech_obv'}, [0.5, 0.5]);
eng = ate_addStrategy(eng, strat1);
eng = ate_addStrategy(eng, strat2);
```

### Running

```matlab
% Start the engine
eng = ate_setState(eng, 'running');

% Feed market data bar by bar
for i = 2:nBars
    indicators     = pb_indicators(close(1:i), high(1:i), low(1:i), open(1:i), volume(1:i));
    prevIndicators = pb_indicators(close(1:i-1), high(1:i-1), low(1:i-1), open(1:i-1), volume(1:i-1));

    [eng, results] = ate_executeBar(eng, indicators, prevIndicators, 'AAPL', close(i));
end
```

### Engine States

| State     | Description                                |
|-----------|--------------------------------------------|
| `idle`    | Created but not started                    |
| `running` | Actively processing bars and trading       |
| `paused`  | Temporarily stopped, can resume            |
| `stopped` | Fully stopped (e.g., by emergency stop)    |

```matlab
eng = ate_setState(eng, 'paused');    % Pause
eng = ate_setState(eng, 'running');   % Resume
eng = ate_setState(eng, 'stopped');   % Full stop
```

### Monitoring

```matlab
status = ate_getStatus(eng);
fprintf('State: %s  Strategies: %d  Trades: %d  Bars: %d\n', ...
    status.state, status.numStrategies, status.numTrades, status.barCount);

tradeLog = ate_getTradeLog(eng);   % All trades
buyTrades = ate_getTradeLog(eng, struct('direction', 'buy'));
```

### ATE Pipeline (what happens each bar)

```
Market Bar
  -> pb_indicators()           compute all technical indicators
  -> strat_evaluate()          evaluate each strategy
  -> ate_generateOrder()       convert recommendations to orders
  -> ate_riskCheck()           validate against profile risk limits
  -> ate_routeOrder()          send to broker (paper or live)
  -> ate_log()                 record trade in log
```

### Emergency Stop

From the dashboard, click **EMERGENCY STOP**, or programmatically:

```matlab
sb = ui_stopButton('create');
[sb, eng] = ui_stopButton('trigger', sb, eng);
% eng.state is now 'stopped'
```

---

## 10. Paper Trading Simulator

All users start in paper mode. The simulator fills orders at realistic prices.

### Simulating a Fill

```matlab
order = struct('symbol', 'AAPL', 'side', 'buy', 'qty', 100, ...
    'type', 'market', 'limitPrice', 0);
fill = psim_fill(order, 185.00);
% fill.filled = true, fill.fillPrice = 185.00, fill.fillValue = 18500
```

### Tracking a Portfolio

```matlab
% Start with empty portfolio
portfolio = struct('cash', 1000000, 'positions', struct( ...
    'symbol', {}, 'qty', {}, 'avgCost', {}), 'history', {{}});

% Execute fills
portfolio = psim_portfolio(portfolio, fill);

% Check P&L
prices = struct('AAPL', 187.50);
pnl = psim_pnl(portfolio, prices);
fprintf('Unrealized P&L: $%.2f  Portfolio Value: $%.2f\n', ...
    pnl.unrealized, pnl.portfolioValue);
```

### Order Types

| Type           | Behavior                                    |
|----------------|---------------------------------------------|
| `market`       | Fills immediately at market price            |
| `limit`        | Fills only if price reaches limit            |
| `stop`         | Triggers market order when stop price hit    |
| `stop_limit`   | Triggers limit order when stop price hit     |
| `trailing_stop` | Stop follows price by a percentage          |

---

## 11. Broker Connections

Five brokers are supported. All default to **paper mode**. Only `live_trader` profiles can use live mode.

| Broker    | Auth Method       | Paper Mode | Live Mode |
|-----------|-------------------|:----------:|:---------:|
| Alpaca    | API Key + Secret  |    Yes     |    Yes    |
| Schwab    | OAuth 2.0         |    Yes     |    Yes    |
| IBKR      | Client Portal     |    Yes     |    Yes    |
| Tradier   | Bearer Token      |    Yes     |    Yes    |
| E*TRADE   | OAuth 1.0a        |    Yes     |    Yes    |

### Using the Broker Router

The `broker()` function routes orders to the correct adapter:

```matlab
% Paper mode (default for all roles)
result = broker('placeOrder', 'alpaca', orderSpec, marketPrice, 'paper', profile);

% Live mode (live_trader only — shows confirmation dialog)
conf = ui_confirmLive('create', orderSpec, profile);
conf = ui_confirmLive('approve', conf);
result = broker('placeOrder', 'alpaca', orderSpec, marketPrice, 'live', profile);

% Get account info
acct = broker('getAccount', 'alpaca', 'paper', profile);
fprintf('Cash: $%.2f  Equity: $%.2f\n', acct.cash, acct.equity);
```

### Live Trading Safety

- Trainers and trainees are **blocked from live mode** at the code level
- Live orders require explicit confirmation via `ui_confirmLive`
- The ATE defaults to paper mode unless explicitly configured for live
- Emergency stop instantly halts all ATE activity

---

## 12. Portfolio Analytics

### Backtesting

```matlab
strat = strat_createStrategy('my_strat', {'tech_rsi', 'tech_macd'}, [0.5, 0.5]);
result = pb_backtest(strat, bars);

fprintf('Total Return:  %.1f%%\n', result.totalReturn * 100);
fprintf('Sharpe Ratio:  %.2f\n',   result.sharpeRatio);
fprintf('Max Drawdown:  %.1f%%\n', result.maxDrawdown * 100);
fprintf('Win Rate:      %.1f%%\n', result.winRate * 100);
fprintf('Total Trades:  %d\n',     result.numTrades);
```

### Parameter Optimization

```matlab
paramGrid = struct( ...
    'minScore', [0.05, 0.10, 0.15], ...
    'defaultQty', [50, 100, 150]);

optResult = pb_optimize(strat, bars, paramGrid);
fprintf('Best params: minScore=%.2f, qty=%d\n', ...
    optResult.bestParams.minScore, optResult.bestParams.defaultQty);
% optResult.heatmap contains the full grid results
```

### Efficient Frontier

```matlab
% returns = T x N matrix of daily returns for N assets
result = pb_efficientFrontier(returns);
fprintf('Best Sharpe: %.2f\n', result.bestSharpe);
% result.risks, result.returns, result.weights for the frontier curve
```

### Performance Tearsheet

```matlab
report = pb_tearsheet(backtestResult, struct('format', 'html', 'title', 'RSI Strategy'));
% Includes: equity curve, drawdown, monthly returns, trade analysis
```

### Export Reports

```matlab
pb_exportReport(data, 'csv', 'output/report.csv');
pb_exportReport(data, 'json', 'output/report.json');
pb_exportReport(data, 'html', 'output/report.html');
```

---

## 13. Trainer & Trainee Workflows

### Trainer Workflow

Trainers oversee trainees, manage their risk, and approve trades.

```matlab
% Create trainer profile and dashboard
trainer = um_createProfile('head_trainer', 'trainer');
dash = ui_createDashboard(trainer, struct('headless', false));
td = ui_trainerDashboard('create', trainer);

% Add trainees
trainee1 = um_createProfile('student_1', 'trainee');
td = ui_trainerDashboard('addTrainee', td, trainee1);

% Set custom risk limits for a trainee
td = ui_trainerDashboard('setTraineeLimit', td, 'student_1', 'max_daily_loss', 500);

% View trainee list
trainees = ui_trainerDashboard('getTrainees', td);

% Remove a trainee
td = ui_trainerDashboard('removeTrainee', td, 'student_1');
```

### Trainee Workflow

Trainees practice paper trading under supervision.

```matlab
% Create trainee profile and dashboard
trainee = um_createProfile('student_1', 'trainee');
dash = ui_createDashboard(trainee, struct('headless', false));
trd = ui_traineeDashboard('create', trainee);

% View restrictions
restrictions = ui_traineeDashboard('getRestrictions', trd);
% restrictions.canLiveTrade = false
% restrictions.canCreateStrategy = false

% Submit order for trainer approval
orderSpec = struct('symbol', 'AAPL', 'side', 'buy', 'qty', 10);
trd = ui_traineeDashboard('submitForApproval', trd, orderSpec, 'order');

% Track learning progress
progress = ui_traineeDashboard('getLearningProgress', trd);
fprintf('Trades: %d  P&L: $%.2f  Pending: %d\n', ...
    progress.totalTrades, progress.paperPnl, progress.pending);
```

### Learning Mode

```matlab
session = ui_learningMode('create', trainee);
session = ui_learningMode('startExercise', session, 'basic_order');
session = ui_learningMode('getProgress', session);
```

---

## 14. Risk Management

### Default Risk Limits by Role

| Limit                | Trainer    | Trainee   | Live Trader |
|----------------------|------------|-----------|-------------|
| Max position size    | $100,000   | $10,000   | $50,000     |
| Max daily loss       | $10,000    | $1,000    | $5,000      |
| Max total exposure   | $500,000   | $25,000   | $200,000    |
| Max order value      | $50,000    | $5,000    | $25,000     |
| Max trades per day   | 100        | 20        | 50          |
| Max drawdown %       | 20%        | 10%       | 15%         |

### Checking Risk Before a Trade

```matlab
[passed, violation] = riskLimits_check(profile, 'max_order_value', 30000);
if ~passed
    fprintf('Blocked: %s\n', violation);
end
```

### ATE Built-in Risk Checks

The ATE automatically runs `ate_riskCheck` before every order:

```matlab
[passed, reason] = ate_riskCheck(eng, order);
% Checks: position limits, daily loss, exposure, order value
```

---

## 15. Testing

### Run Individual Sprint Tests

```matlab
run_test('S01')    % Python bridge
run_test('S05')    % Technical signals
run_test('S09')    % ATE core
run_test('S12')    % Dashboard
run_test('S21')    % Acceptance tests
```

### Run All Tests

```matlab
run_test('all')    % Runs all 214 tests across 21 sprints
```

### Sprint Test Map

| Sprint | Area                        | Tests |
|--------|-----------------------------|-------|
| S01    | Python bridge               | 12    |
| S02    | Data layer                  | 16    |
| S03    | User management & paper sim | 22    |
| S04    | Broker (Alpaca)             | 8     |
| S05    | Technical signals           | 12    |
| S06    | Statistical & fundamental   | 15    |
| S07    | ML & macro signals          | 12    |
| S08    | Strategy combiner           | 10    |
| S09    | ATE core                    | 12    |
| S10    | ATE routing                 | 8     |
| S11    | ATE integration             | 5     |
| S12    | Core dashboard              | 6     |
| S13    | Order & position UI         | 8     |
| S14    | Signal & suggestion panel   | 8     |
| S15    | Trainer & trainee UI        | 8     |
| S16    | Schwab & IBKR brokers       | 6     |
| S17    | Tradier & E*TRADE brokers   | 6     |
| S18    | Portfolio analytics         | 8     |
| S19    | Full integration            | 12    |
| S20    | Performance benchmarks      | 10    |
| S21    | Acceptance & security       | 12    |

---

## 16. Troubleshooting

### "Python not found"

```matlab
% Check what Python MATLAB sees
pyenv

% Point MATLAB to your Python manually
pyenv('Version', 'C:\path\to\python.exe');

% Re-run installer
install
```

### "Module not found" (Python)

```matlab
% Reinstall Python packages
cfg = config();
system(sprintf('"%s" -m pip install -r requirements.txt', cfg.pythonPath));

% Verify
r = pySetup(true);
```

### "pyenv cannot be changed"

This happens if Python was already loaded in the session. Restart MATLAB and run:

```matlab
pyenv('Version', 'C:\path\to\python.exe', 'ExecutionMode', 'OutOfProcess');
```

### Dashboard shows blank

Make sure you pass `'headless', false`:

```matlab
dash = ui_createDashboard(profile, struct('headless', false));
```

### Permission denied errors

Check your role:

```matlab
[ok, reason] = um_isAllowed(profile, 'live_trade');
fprintf('%s\n', reason);
```

---

## 17. Function Reference

### Core Configuration

| Function          | Description                                     |
|-------------------|-------------------------------------------------|
| `config()`        | Returns project configuration struct             |
| `pySetup()`       | Verify/install Python packages                   |
| `pb_indicators()` | Compute all technical indicators via Python      |

### User Management

| Function             | Description                              |
|----------------------|------------------------------------------|
| `um_createProfile()` | Create user profile with role            |
| `um_saveProfile()`   | Save profile to disk                     |
| `um_loadProfile()`   | Load profile from disk                   |
| `um_isAllowed()`     | Check permission for action              |
| `riskLimits_check()` | Validate value against risk limit        |

### Signals

| Function         | Description                               |
|------------------|-------------------------------------------|
| `sf_dispatch()`  | Route signal name to correct module       |
| `makeSignal()`   | Create standardized signal struct         |

### Strategy

| Function                  | Description                          |
|---------------------------|--------------------------------------|
| `strat_createStrategy()`  | Define a named strategy              |
| `strat_evaluate()`        | Evaluate strategy on current data    |
| `strat_combineSignals()`  | Combine signals into recommendation  |
| `strat_filterSignals()`   | Filter signals by criteria           |

### ATE

| Function              | Description                               |
|-----------------------|-------------------------------------------|
| `ate_create()`        | Create ATE engine instance                |
| `ate_addStrategy()`   | Add strategy to engine                    |
| `ate_setState()`      | Change engine state                       |
| `ate_executeBar()`    | Full pipeline: process + route orders     |
| `ate_processBar()`    | Evaluate strategies only (no execution)   |
| `ate_generateOrder()` | Convert recommendation to order           |
| `ate_riskCheck()`     | Pre-trade risk validation                 |
| `ate_routeOrder()`    | Route order to broker                     |
| `ate_getStatus()`     | Engine status summary                     |
| `ate_getTradeLog()`   | Retrieve trade history                    |
| `ate_log()`           | Log event to engine                       |

### Paper Simulation

| Function           | Description                              |
|--------------------|------------------------------------------|
| `psim_fill()`      | Simulate order fill at market price      |
| `psim_portfolio()` | Update portfolio with fill               |
| `psim_pnl()`       | Calculate P&L against current prices     |

### Brokers

| Function    | Description                                   |
|-------------|-----------------------------------------------|
| `broker()`  | Route broker actions to correct adapter       |

### Analytics

| Function                  | Description                          |
|---------------------------|--------------------------------------|
| `pb_backtest()`           | Run strategy backtest                |
| `pb_optimize()`           | Grid search parameter optimization   |
| `pb_efficientFrontier()`  | Compute efficient frontier           |
| `pb_tearsheet()`          | Generate performance report          |
| `pb_exportReport()`       | Export report to CSV/JSON/HTML       |

### Data Providers

| Function           | Description                              |
|--------------------|------------------------------------------|
| `yf_getBars()`     | Get OHLCV bars via Yahoo Finance         |
| `yf_getQuote()`    | Get current quote via Yahoo Finance      |
| `alp_getBars()`    | Get OHLCV bars via Alpaca                |
| `alp_getQuote()`   | Get current quote via Alpaca             |

### UI

| Function                  | Description                          |
|---------------------------|--------------------------------------|
| `ui_createDashboard()`    | Build main trading dashboard         |
| `ui_watchlist()`          | Manage watchlist symbols             |
| `ui_priceChart()`         | Price chart data/config              |
| `ui_orderEntry()`         | Order entry form                     |
| `ui_positionsTable()`     | Positions display with P&L           |
| `ui_equityCurve()`        | Equity curve tracking                |
| `ui_providerSwitch()`     | Switch data provider                 |
| `ui_confirmLive()`        | Live order confirmation dialog       |
| `ui_stopButton()`         | Emergency stop                       |
| `ui_trainerDashboard()`   | Trainer oversight panel              |
| `ui_traineeDashboard()`   | Trainee restricted panel             |
| `ui_learningMode()`       | Learning exercises                   |
| `ui_approvalQueue()`      | Trainer approval queue               |

---

*Generated for MATLAB Trading Platform v1.0 — 214 tests passing across 21 sprints.*
