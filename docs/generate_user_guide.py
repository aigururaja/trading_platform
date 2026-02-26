"""Generate USER_GUIDE.docx for the MATLAB Trading Platform."""

from docx import Document
from docx.shared import Pt, Inches, Cm, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.oxml.ns import qn
import os

doc = Document()

# -- Page setup --
for section in doc.sections:
    section.top_margin = Cm(2)
    section.bottom_margin = Cm(2)
    section.left_margin = Cm(2.5)
    section.right_margin = Cm(2.5)

# -- Style tweaks --
style = doc.styles['Normal']
style.font.name = 'Calibri'
style.font.size = Pt(10.5)
style.paragraph_format.space_after = Pt(4)

for level in range(1, 4):
    hs = doc.styles[f'Heading {level}']
    hs.font.color.rgb = RGBColor(0x1A, 0x3C, 0x6E)

code_style = doc.styles.add_style('CodeBlock', 1)  # paragraph style
code_style.font.name = 'Consolas'
code_style.font.size = Pt(9)
code_style.font.color.rgb = RGBColor(0x1E, 0x1E, 0x1E)
code_style.paragraph_format.space_before = Pt(4)
code_style.paragraph_format.space_after = Pt(4)
code_style.paragraph_format.left_indent = Cm(0.8)


def add_code(text):
    for line in text.strip().split('\n'):
        doc.add_paragraph(line, style='CodeBlock')


def add_table(headers, rows):
    t = doc.add_table(rows=1 + len(rows), cols=len(headers))
    t.style = 'Light Grid Accent 1'
    t.alignment = WD_TABLE_ALIGNMENT.CENTER
    for i, h in enumerate(headers):
        cell = t.rows[0].cells[i]
        cell.text = h
        for p in cell.paragraphs:
            p.runs[0].bold = True
            p.runs[0].font.size = Pt(9.5)
    for ri, row in enumerate(rows):
        for ci, val in enumerate(row):
            cell = t.rows[ri + 1].cells[ci]
            cell.text = str(val)
            for p in cell.paragraphs:
                for r in p.runs:
                    r.font.size = Pt(9.5)
    doc.add_paragraph()  # spacing


# ============================================================
# COVER PAGE
# ============================================================
for _ in range(6):
    doc.add_paragraph()
p = doc.add_paragraph()
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
run = p.add_run('MATLAB Trading Platform')
run.font.size = Pt(28)
run.font.color.rgb = RGBColor(0x1A, 0x3C, 0x6E)
run.bold = True

p = doc.add_paragraph()
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
run = p.add_run('User Guide')
run.font.size = Pt(20)
run.font.color.rgb = RGBColor(0x44, 0x44, 0x44)

doc.add_paragraph()
p = doc.add_paragraph()
p.alignment = WD_ALIGN_PARAGRAPH.CENTER
run = p.add_run('Version 1.0  |  214 Tests  |  21 Sprints')
run.font.size = Pt(11)
run.font.color.rgb = RGBColor(0x66, 0x66, 0x66)

doc.add_page_break()

# ============================================================
# TABLE OF CONTENTS (static)
# ============================================================
doc.add_heading('Table of Contents', level=1)
toc_items = [
    '1. Installation',
    '2. Quick Start',
    '3. Tutorial Scripts',
    '4. User Roles & Permissions',
    '5. Dashboard',
    '6. Data Providers',
    '7. Signals',
    '8. Strategies',
    '9. Automated Trading Engine (ATE)',
    '10. Paper Trading Simulator',
    '11. Broker Connections',
    '12. Portfolio Analytics',
    '13. Trainer & Trainee Workflows',
    '14. Risk Management',
    '15. Testing',
    '16. Troubleshooting',
    '17. Function Reference',
]
for item in toc_items:
    p = doc.add_paragraph(item)
    p.paragraph_format.space_after = Pt(2)
doc.add_page_break()

# ============================================================
# 1. INSTALLATION
# ============================================================
doc.add_heading('1. Installation', level=1)

doc.add_heading('Requirements', level=2)
doc.add_paragraph('MATLAB R2021b or later (R2025b recommended)', style='List Bullet')
doc.add_paragraph('Python 3.8 or later', style='List Bullet')
doc.add_paragraph('Internet connection (for pip install)', style='List Bullet')

doc.add_heading('Steps', level=2)
doc.add_paragraph('Navigate to the project folder in MATLAB and run the installer:')
add_code("""\
cd('C:\\dev\\trading_platform');
install""")

doc.add_paragraph('The installer will:')
doc.add_paragraph('Detect your MATLAB and Python installations automatically', style='List Bullet')
doc.add_paragraph('Create required directories (data/, logs/, profiles/)', style='List Bullet')
doc.add_paragraph('Generate config/local_config.m with your machine-specific paths', style='List Bullet')
doc.add_paragraph('Install Python packages (numpy, pandas, scikit-learn, etc.)', style='List Bullet')
doc.add_paragraph('Configure the MATLAB-Python bridge', style='List Bullet')
doc.add_paragraph('Run a smoke test to verify everything works', style='List Bullet')

doc.add_heading('Verify Installation', level=2)
add_code("install_check    % Runs 12 checks - all should PASS")

doc.add_page_break()

# ============================================================
# 2. QUICK START
# ============================================================
doc.add_heading('2. Quick Start', level=1)

doc.add_heading('Launch the Dashboard', level=2)
add_code("""\
% Create a profile (first time only)
profile = um_createProfile('your_name', 'trainer');

% Open the dashboard
dash = ui_createDashboard(profile, struct( ...
    'headless', false, ...
    'symbols', {{'AAPL', 'MSFT', 'SPY', 'GOOGL'}}));""")

doc.add_heading('Place a Paper Order (command line)', level=2)
add_code("""\
profile = um_createProfile('demo', 'trainer');

oe = ui_orderEntry('create', profile);
oe = ui_orderEntry('setField', oe, 'symbol', 'AAPL');
oe = ui_orderEntry('setField', oe, 'side', 'buy');
oe = ui_orderEntry('setField', oe, 'qty', 50);
order = ui_orderEntry('buildOrder', oe);

fill = psim_fill(order, 185.00);
fprintf('Filled: %d shares of %s @ $%.2f\\n', fill.qty, order.symbol, fill.fillPrice);""")

doc.add_heading('Run a Quick Backtest', level=2)
add_code("""\
strat = strat_createStrategy('rsi_strategy', {'tech_rsi'}, [1.0]);

rng(42);
n = 252;
bars.dates  = cellstr(datestr(datenum(2025,1,1)+(0:n-1)', 'yyyy-mm-dd'));
bars.open   = cumsum(randn(n,1)*0.5) + 100;
bars.high   = bars.open + abs(randn(n,1)*0.5);
bars.low    = bars.open - abs(randn(n,1)*0.5);
bars.close  = bars.open + randn(n,1)*0.3;
bars.volume = ones(n,1) * 1e6;

result = pb_backtest(strat, bars);
fprintf('Return: %.1f%%  Sharpe: %.2f  MaxDD: %.1f%%\\n', ...
    result.totalReturn*100, result.sharpeRatio, result.maxDrawdown*100);""")

doc.add_page_break()

# ============================================================
# 3. TUTORIAL SCRIPTS
# ============================================================
doc.add_heading('3. Tutorial Scripts', level=1)
doc.add_paragraph(
    'The demos/ folder contains 6 step-by-step tutorial scripts. Each script '
    'is self-contained and produces formatted output explaining every step. '
    'Run them in order to learn the platform from the ground up.')
doc.add_paragraph(
    'Before running: Make sure install and install_check pass (see Section 1).')

doc.add_heading('Demo 01 - User Profiles (no internet needed)', level=2)
doc.add_paragraph(
    'Learn about user roles (trainer, trainee, live_trader), permissions, '
    'risk limits, and profile save/load.')
add_code("demo_01_user_profiles")
doc.add_paragraph(
    'Expected output: Permissions comparison table across all 3 roles, risk '
    'limits table, allowed/denied permission checks with reasons, profile '
    'save and load confirmation.')

doc.add_heading('Demo 02 - Market Data & Charts (requires internet)', level=2)
doc.add_paragraph(
    'Fetch live quotes and historical OHLCV bars from Yahoo Finance, then '
    'plot price charts with moving average overlays.')
add_code("demo_02_market_data")
doc.add_paragraph(
    'Expected output: Live quote for AAPL (price, bid, ask, volume), bar '
    'data summary. Figure 1: Closing price line chart with SMA20 and SMA50. '
    'Figure 2: Candlestick chart with color-coded volume bars.')

doc.add_heading('Demo 03 - Indicators & Signals (requires internet)', level=2)
doc.add_paragraph(
    'Compute technical indicators via the Python bridge (RSI, MACD, Bollinger '
    'Bands, etc.), dispatch trading signals, and rank suggestions.')
add_code("demo_03_indicators_signals")
doc.add_paragraph(
    'Expected output: Key indicator values table, 5-signal comparison table '
    '(direction, strength, confidence), ranked suggestions from signal panel, '
    'drill-down on the top signal. Figure: Price chart with Bollinger Bands '
    'and RSI subplot with overbought/oversold lines.')

doc.add_heading('Demo 04 - Strategy & Backtesting (requires internet)', level=2)
doc.add_paragraph(
    'Create 3 strategies from different signal combinations, evaluate them '
    'on current data, then backtest over 1 year of historical data.')
add_code("demo_04_strategy_backtest")
doc.add_paragraph(
    'Expected output: Strategy evaluation results, backtest comparison table '
    '(return, Sharpe ratio, max drawdown, win rate, number of trades). '
    'Figure: Equity curves for all 3 strategies with drawdown comparison subplot.')

doc.add_heading('Demo 05 - Paper Trading (requires internet)', level=2)
doc.add_paragraph(
    'Simulate a complete paper trading session: place buy/sell orders, track '
    'portfolio state, compute P&L per position, and test limit orders.')
add_code("demo_05_paper_trading")
doc.add_paragraph(
    'Expected output: Order fill confirmations with prices, portfolio state '
    'table after each trade, P&L breakdown per position, limit order '
    'rejection with reason, final portfolio summary.')

doc.add_heading('Demo 06 - Automated Trading Engine (requires internet)', level=2)
doc.add_paragraph(
    'Create an ATE engine, add strategies, and process historical bars '
    'automatically with pause/resume and trade log review.')
add_code("demo_06_ate_engine")
doc.add_paragraph(
    'Expected output: Engine status updates every 10 bars, pause/resume '
    'demonstration, final trade log table, emergency stop.')

doc.add_heading('Running All Demos', level=2)
doc.add_paragraph('To run all tutorials in sequence:')
add_code("""\
demo_01_user_profiles
demo_02_market_data
demo_03_indicators_signals
demo_04_strategy_backtest
demo_05_paper_trading
demo_06_ate_engine""")

doc.add_page_break()

# ============================================================
# 4. USER ROLES & PERMISSIONS
# ============================================================
doc.add_heading('4. User Roles & Permissions', level=1)
doc.add_paragraph(
    'The platform has three user roles with different access levels.')

add_table(
    ['Capability', 'Trainer', 'Trainee', 'Live Trader'],
    [
        ['Paper trading',          'Yes', 'Yes', 'Yes'],
        ['Live trading',           'No',  'No',  'Yes'],
        ['View signals',           'Yes', 'Yes', 'Yes'],
        ['Create strategies',      'Yes', 'No',  'Yes'],
        ['Modify strategies',      'Yes', 'No',  'Yes'],
        ['View portfolio',         'Yes', 'Yes', 'Yes'],
        ['View analytics',         'Yes', 'Yes', 'Yes'],
        ['Manage trainees',        'Yes', 'No',  'No'],
        ['Approve trainee trades', 'Yes', 'No',  'No'],
        ['Set risk limits',        'Yes', 'No',  'Yes'],
        ['View all positions',     'Yes', 'No',  'Yes'],
        ['Export reports',         'Yes', 'No',  'Yes'],
        ['Connect broker',         'No',  'No',  'Yes'],
        ['Modify ATE',             'Yes', 'No',  'Yes'],
        ['Delete profiles',        'Yes', 'No',  'No'],
    ])

doc.add_heading('Creating a Profile', level=2)
add_code("""\
% Trainer - paper trading, strategy design, trainee oversight
prof = um_createProfile('alice', 'trainer');

% Trainee - restricted paper trading with trainer oversight
prof = um_createProfile('bob', 'trainee');

% Live Trader - full access including live broker connections
prof = um_createProfile('carol', 'live_trader');

% With custom risk limits
prof = um_createProfile('dave', 'live_trader', struct( ...
    'max_daily_loss', 3000, ...
    'max_position_size', 25000));""")

doc.add_heading('Saving & Loading Profiles', level=2)
add_code("""\
um_saveProfile(profile);                % Saves to profiles/username.mat
loaded = um_loadProfile('alice');       % Loads from disk""")

doc.add_heading('Checking Permissions', level=2)
add_code("""\
[allowed, reason] = um_isAllowed(profile, 'live_trade');
if ~allowed
    fprintf('Denied: %s\\n', reason);
end""")

doc.add_page_break()

# ============================================================
# 5. DASHBOARD
# ============================================================
doc.add_heading('5. Dashboard', level=1)
doc.add_paragraph(
    'The dashboard is a dark-themed trading terminal with five panels: '
    'a header bar with role/user/clock, a price chart with axes, a watchlist '
    'table, an order entry form, a positions table, and a status panel with '
    'an emergency stop button.')

doc.add_heading('Opening the Dashboard', level=2)
add_code("""\
dash = ui_createDashboard(profile, struct( ...
    'headless', false, ...                  % true = no figure (for testing)
    'provider', 'yahooFinance', ...         % or 'alpaca'
    'symbols', {{'AAPL','MSFT','SPY'}}, ... % initial watchlist
    'title', 'My Trading Platform'));       % window title""")

doc.add_heading('Watchlist', level=2)
doc.add_paragraph('Tracks symbols with last price, change, and volume.')
add_code("""\
wl = ui_watchlist('create', {'AAPL', 'MSFT'});
wl = ui_watchlist('add', wl, 'GOOGL');
wl = ui_watchlist('update', wl, 'AAPL', struct( ...
    'price', 185.50, 'change', 2.30, 'changePct', 1.26, 'volume', 5e6));
wl = ui_watchlist('remove', wl, 'MSFT');
symbols = ui_watchlist('list', wl);""")

doc.add_heading('Price Chart', level=2)
doc.add_paragraph('Displays OHLCV candle/line charts with overlays.')
add_code("""\
chart = ui_priceChart('create', struct('symbol', 'AAPL'));
chart = ui_priceChart('update', chart, ohlcvData);
chart = ui_priceChart('setMode', chart, 'line');       % 'candle' or 'line'
chart = ui_priceChart('addOverlay', chart, 'sma20', sma20Values);""")

doc.add_heading('Equity Curve', level=2)
add_code("""\
ec = ui_equityCurve('create', 1000000);
ec = ui_equityCurve('addSnapshot', ec, 1005000);
dd = ui_equityCurve('getDrawdown', ec);
ret = ui_equityCurve('getReturns', ec);""")

doc.add_heading('Provider Switch', level=2)
add_code("""\
ps = ui_providerSwitch('create', 'yahooFinance');
ps = ui_providerSwitch('switch', ps, 'alpaca');
active = ui_providerSwitch('getActive', ps);""")

doc.add_page_break()

# ============================================================
# 6. DATA PROVIDERS
# ============================================================
doc.add_heading('6. Data Providers', level=1)

doc.add_heading('Yahoo Finance (no API key needed)', level=2)
add_code("""\
bars  = yf_getBars('AAPL', '2025-01-01', '2025-12-31', '1d');
quote = yf_getQuote('AAPL');""")

doc.add_heading('Alpaca (requires API key)', level=2)
add_code("""\
bars  = alp_getBars('AAPL', '2025-01-01', '2025-12-31', '1d');
quote = alp_getQuote('AAPL');
sub   = alp_wsSubscribe({'AAPL','MSFT'}, {'trades','quotes'});""")

doc.add_heading('Bar Data Format', level=2)
doc.add_paragraph('All providers return a normalized struct:')
add_table(
    ['Field', 'Type', 'Description'],
    [
        ['.timestamps', 'cell',     'Date strings'],
        ['.open',       'double[]', 'Open prices'],
        ['.high',       'double[]', 'High prices'],
        ['.low',        'double[]', 'Low prices'],
        ['.close',      'double[]', 'Close prices'],
        ['.volume',     'double[]', 'Volume'],
    ])

doc.add_page_break()

# ============================================================
# 7. SIGNALS
# ============================================================
doc.add_heading('7. Signals', level=1)
doc.add_paragraph(
    'The platform includes 30 signal modules across five categories. '
    'Each signal analyzes market data and outputs a recommendation: '
    'buy, sell, or neutral with a strength (0-1) and confidence (0-1).')

doc.add_heading('Signal Output Format', level=2)
add_code("""\
signal.name       = 'tech_rsi';       % signal module name
signal.symbol     = 'AAPL';           % ticker
signal.direction  = 'buy';            % 'buy', 'sell', or 'neutral'
signal.strength   = 0.85;             % 0-1, how strong the signal is
signal.confidence = 0.72;             % 0-1, confidence level
signal.timestamp  = '2026-02-26 ...'; % when generated
signal.details    = struct(...);      % module-specific details""")

doc.add_heading('Dispatching Signals', level=2)
add_code("""\
indicators = pb_indicators(close, high, low, open, volume);
sig = sf_dispatch('tech_rsi', indicators, prevIndicators, 'AAPL');
fprintf('%s: %s (strength=%.2f)\\n', sig.name, sig.direction, sig.strength);""")

doc.add_heading('Technical Signals (10)', level=2)
add_table(
    ['Signal', 'Logic'],
    [
        ['tech_sma_cross',  'Buy on golden cross (SMA20 > SMA50), sell on death cross'],
        ['tech_rsi',        'Buy if RSI14 < 30 (oversold), sell if > 70 (overbought)'],
        ['tech_macd',       'Buy on bullish histogram crossover, sell on bearish'],
        ['tech_bollinger',  'Buy below lower band, sell above upper band'],
        ['tech_stochastic', 'Buy if %K crosses above %D in oversold zone'],
        ['tech_adx',        'Confirms trend strength (ADX > 25 = trending)'],
        ['tech_obv',        'Buy if OBV and price both rising'],
        ['tech_mfi',        'Buy if MFI < 20, sell if MFI > 80'],
        ['tech_atr',        'Buy if volatility low (< 1% of price), sell if high'],
        ['tech_vwap',       'Buy if price above VWAP'],
    ])

doc.add_heading('Statistical Signals (6)', level=2)
add_table(
    ['Signal', 'Logic'],
    [
        ['stat_momentum',       'Buy if SMA momentum > 1%'],
        ['stat_mean_reversion', 'Buy if price > 3% below SMA50'],
        ['stat_zscore',         'Buy if z-score < -2.0, sell if > 2.0'],
        ['stat_beta',           'Buy if high-beta and market rising'],
        ['stat_correlation',    'Buy if high correlation and benchmark rising'],
        ['stat_volatility',     'Buy in low-vol regime, sell in high-vol'],
    ])

doc.add_heading('Fundamental Signals (5)', level=2)
add_table(
    ['Signal', 'Logic'],
    [
        ['fund_pe_ratio',       'Buy if P/E < 0.7x sector average'],
        ['fund_earnings',       'Buy if EPS growth > 10%'],
        ['fund_dividend',       'Buy if yield > 4% with positive growth'],
        ['fund_book_value',     'Buy if P/B < 1.0'],
        ['fund_revenue_growth', 'Buy if revenue growth > 15%'],
    ])

doc.add_heading('Machine Learning Signals (5)', level=2)
add_table(
    ['Signal', 'Logic'],
    [
        ['ml_trend_classifier',    'Buy if trend probability > 0.65'],
        ['ml_volatility_regime',   'Buy in regime 1 (low vol), sell in regime 3'],
        ['ml_mean_reversion_prob', 'Buy if reversion probability > 0.7'],
        ['ml_sentiment',           'Buy if NLP sentiment > 0.3'],
        ['ml_anomaly_detector',    'Sell if anomaly score > 0.8'],
    ])

doc.add_heading('Macro Signals (4)', level=2)
add_table(
    ['Signal', 'Logic'],
    [
        ['macro_interest_rate', 'Buy if rates falling, sell if rising > 0.25%'],
        ['macro_inflation',     'Buy if CPI < 2%, sell if > 4%'],
        ['macro_gdp_growth',    'Buy if GDP growth > 3%, sell if < 0%'],
        ['macro_unemployment',  'Buy if unemployment < 4%, sell if > 7%'],
    ])

doc.add_heading('Computing Indicators', level=2)
add_code("""\
ind = pb_indicators(close, high, low, open, volume);
% Returns struct with: sma20, sma50, rsi14, macd_hist, bb_upper,
%   bb_lower, bb_middle, stoch_k, stoch_d, adx14, obv, mfi14,
%   atr14, vwap, and more.""")

doc.add_page_break()

# ============================================================
# 8. STRATEGIES
# ============================================================
doc.add_heading('8. Strategies', level=1)
doc.add_paragraph(
    'A strategy combines one or more signals with weights to produce '
    'a single recommendation.')

doc.add_heading('Creating a Strategy', level=2)
add_code("""\
% Single-signal strategy
strat = strat_createStrategy('simple_rsi', {'tech_rsi'}, [1.0]);

% Multi-signal strategy with custom weights
strat = strat_createStrategy('multi_signal', ...
    {'tech_rsi', 'tech_macd', 'stat_momentum', 'macro_gdp_growth'}, ...
    [0.35, 0.25, 0.25, 0.15]);
% Weights are automatically normalized to sum to 1.0""")

doc.add_heading('Evaluating a Strategy', level=2)
add_code("""\
rec = strat_evaluate(strat, indicators, prevIndicators, 'AAPL');
fprintf('Direction: %s  Score: %.2f  Confidence: %.2f\\n', ...
    rec.direction, rec.score, rec.avgConfidence);""")

doc.add_heading('Filtering Signals', level=2)
add_code("""\
filtered = strat_filterSignals(signals, struct( ...
    'minConfidence', 0.5, ...
    'minStrength', 0.3, ...
    'direction', 'buy'));""")

doc.add_page_break()

# ============================================================
# 9. ATE
# ============================================================
doc.add_heading('9. Automated Trading Engine (ATE)', level=1)
doc.add_paragraph(
    'The ATE automates the full loop: evaluate strategies, generate '
    'orders, check risk, and route to broker.')

doc.add_heading('Setup', level=2)
add_code("""\
profile = um_createProfile('algo_trader', 'live_trader');

eng = ate_create('my_engine', profile, struct( ...
    'maxOpenPositions', 10, ...
    'defaultQty', 100, ...
    'minScore', 0.1, ...
    'cooldownBars', 1));

strat1 = strat_createStrategy('rsi_macd', ...
    {'tech_rsi', 'tech_macd'}, [0.6, 0.4]);
eng = ate_addStrategy(eng, strat1);""")

doc.add_heading('Running', level=2)
add_code("""\
eng = ate_setState(eng, 'running');

for i = 2:nBars
    indicators     = pb_indicators(close(1:i), high(1:i), ...
        low(1:i), open(1:i), volume(1:i));
    prevIndicators = pb_indicators(close(1:i-1), high(1:i-1), ...
        low(1:i-1), open(1:i-1), volume(1:i-1));

    [eng, results] = ate_executeBar(eng, indicators, ...
        prevIndicators, 'AAPL', close(i));
end""")

doc.add_heading('Engine States', level=2)
add_table(
    ['State', 'Description'],
    [
        ['idle',    'Created but not started'],
        ['running', 'Actively processing bars and trading'],
        ['paused',  'Temporarily stopped, can resume'],
        ['stopped', 'Fully stopped (e.g., by emergency stop)'],
    ])

add_code("""\
eng = ate_setState(eng, 'paused');    % Pause
eng = ate_setState(eng, 'running');   % Resume
eng = ate_setState(eng, 'stopped');   % Full stop""")

doc.add_heading('Monitoring', level=2)
add_code("""\
status = ate_getStatus(eng);
fprintf('State: %s  Strategies: %d  Trades: %d\\n', ...
    status.state, status.numStrategies, status.numTrades);

tradeLog = ate_getTradeLog(eng);""")

doc.add_heading('ATE Pipeline (per bar)', level=2)
doc.add_paragraph('pb_indicators()  -  compute all technical indicators', style='List Number')
doc.add_paragraph('strat_evaluate()  -  evaluate each strategy', style='List Number')
doc.add_paragraph('ate_generateOrder()  -  convert recommendations to orders', style='List Number')
doc.add_paragraph('ate_riskCheck()  -  validate against profile risk limits', style='List Number')
doc.add_paragraph('ate_routeOrder()  -  send to broker (paper or live)', style='List Number')
doc.add_paragraph('ate_log()  -  record trade in log', style='List Number')

doc.add_heading('Emergency Stop', level=2)
add_code("""\
sb = ui_stopButton('create');
[sb, eng] = ui_stopButton('trigger', sb, eng);
% eng.state is now 'stopped'""")

doc.add_page_break()

# ============================================================
# 10. PAPER TRADING SIMULATOR
# ============================================================
doc.add_heading('10. Paper Trading Simulator', level=1)
doc.add_paragraph(
    'All users start in paper mode. The simulator fills orders at '
    'realistic prices without risking real money.')

doc.add_heading('Simulating a Fill', level=2)
add_code("""\
order = struct('symbol', 'AAPL', 'side', 'buy', 'qty', 100, ...
    'type', 'market', 'limitPrice', 0);
fill = psim_fill(order, 185.00);
% fill.filled = true, fill.fillPrice = 185.00""")

doc.add_heading('Tracking a Portfolio', level=2)
add_code("""\
portfolio = struct('cash', 1000000, 'positions', struct( ...
    'symbol', {}, 'qty', {}, 'avgCost', {}), 'history', {{}});

portfolio = psim_portfolio(portfolio, fill);

prices = struct('AAPL', 187.50);
pnl = psim_pnl(portfolio, prices);
fprintf('Unrealized P&L: $%.2f\\n', pnl.unrealized);""")

doc.add_heading('Order Types', level=2)
add_table(
    ['Type', 'Behavior'],
    [
        ['market',        'Fills immediately at market price'],
        ['limit',         'Fills only if price reaches limit'],
        ['stop',          'Triggers market order when stop price hit'],
        ['stop_limit',    'Triggers limit order when stop price hit'],
        ['trailing_stop', 'Stop follows price by a percentage'],
    ])

doc.add_page_break()

# ============================================================
# 11. BROKER CONNECTIONS
# ============================================================
doc.add_heading('11. Broker Connections', level=1)
doc.add_paragraph(
    'Five brokers are supported. All default to paper mode. '
    'Only live_trader profiles can use live mode.')

add_table(
    ['Broker', 'Auth Method', 'Paper', 'Live'],
    [
        ['Alpaca',  'API Key + Secret',  'Yes', 'Yes'],
        ['Schwab',  'OAuth 2.0',         'Yes', 'Yes'],
        ['IBKR',    'Client Portal',     'Yes', 'Yes'],
        ['Tradier', 'Bearer Token',      'Yes', 'Yes'],
        ['E*TRADE', 'OAuth 1.0a',        'Yes', 'Yes'],
    ])

doc.add_heading('Using the Broker Router', level=2)
add_code("""\
% Paper mode (default for all roles)
result = broker('placeOrder', 'alpaca', orderSpec, ...
    marketPrice, 'paper', profile);

% Get account info
acct = broker('getAccount', 'alpaca', 'paper', profile);
fprintf('Cash: $%.2f  Equity: $%.2f\\n', acct.cash, acct.equity);""")

doc.add_heading('Live Trading Safety', level=2)
doc.add_paragraph('Trainers and trainees are blocked from live mode at the code level', style='List Bullet')
doc.add_paragraph('Live orders require explicit confirmation via ui_confirmLive', style='List Bullet')
doc.add_paragraph('The ATE defaults to paper mode unless explicitly configured for live', style='List Bullet')
doc.add_paragraph('Emergency stop instantly halts all ATE activity', style='List Bullet')

doc.add_page_break()

# ============================================================
# 12. PORTFOLIO ANALYTICS
# ============================================================
doc.add_heading('12. Portfolio Analytics', level=1)

doc.add_heading('Backtesting', level=2)
add_code("""\
strat = strat_createStrategy('my_strat', ...
    {'tech_rsi', 'tech_macd'}, [0.5, 0.5]);
result = pb_backtest(strat, bars);

fprintf('Total Return:  %.1f%%\\n', result.totalReturn * 100);
fprintf('Sharpe Ratio:  %.2f\\n',   result.sharpeRatio);
fprintf('Max Drawdown:  %.1f%%\\n', result.maxDrawdown * 100);
fprintf('Win Rate:      %.1f%%\\n', result.winRate * 100);
fprintf('Total Trades:  %d\\n',     result.numTrades);""")

doc.add_heading('Parameter Optimization', level=2)
add_code("""\
paramGrid = struct( ...
    'minScore', [0.05, 0.10, 0.15], ...
    'defaultQty', [50, 100, 150]);

optResult = pb_optimize(strat, bars, paramGrid);
fprintf('Best params: minScore=%.2f, qty=%d\\n', ...
    optResult.bestParams.minScore, ...
    optResult.bestParams.defaultQty);""")

doc.add_heading('Efficient Frontier', level=2)
add_code("""\
% returns = T x N matrix of daily returns for N assets
result = pb_efficientFrontier(returns);
fprintf('Best Sharpe: %.2f\\n', result.bestSharpe);""")

doc.add_heading('Performance Tearsheet', level=2)
add_code("""\
report = pb_tearsheet(backtestResult, struct( ...
    'format', 'html', 'title', 'RSI Strategy'));""")

doc.add_heading('Export Reports', level=2)
add_code("""\
pb_exportReport(data, 'csv', 'output/report.csv');
pb_exportReport(data, 'json', 'output/report.json');
pb_exportReport(data, 'html', 'output/report.html');""")

doc.add_page_break()

# ============================================================
# 13. TRAINER & TRAINEE WORKFLOWS
# ============================================================
doc.add_heading('13. Trainer & Trainee Workflows', level=1)

doc.add_heading('Trainer Workflow', level=2)
doc.add_paragraph(
    'Trainers oversee trainees, manage their risk limits, and approve trades.')
add_code("""\
trainer = um_createProfile('head_trainer', 'trainer');
dash = ui_createDashboard(trainer, struct('headless', false));
td = ui_trainerDashboard('create', trainer);

% Add trainees
trainee1 = um_createProfile('student_1', 'trainee');
td = ui_trainerDashboard('addTrainee', td, trainee1);

% Set custom risk limits for a trainee
td = ui_trainerDashboard('setTraineeLimit', td, ...
    'student_1', 'max_daily_loss', 500);

% View trainee list
trainees = ui_trainerDashboard('getTrainees', td);""")

doc.add_heading('Trainee Workflow', level=2)
doc.add_paragraph(
    'Trainees practice paper trading under supervision.')
add_code("""\
trainee = um_createProfile('student_1', 'trainee');
dash = ui_createDashboard(trainee, struct('headless', false));
trd = ui_traineeDashboard('create', trainee);

% View restrictions
restrictions = ui_traineeDashboard('getRestrictions', trd);

% Submit order for trainer approval
orderSpec = struct('symbol', 'AAPL', 'side', 'buy', 'qty', 10);
trd = ui_traineeDashboard('submitForApproval', trd, orderSpec, 'order');

% Track learning progress
progress = ui_traineeDashboard('getLearningProgress', trd);""")

doc.add_page_break()

# ============================================================
# 14. RISK MANAGEMENT
# ============================================================
doc.add_heading('14. Risk Management', level=1)

doc.add_heading('Default Risk Limits by Role', level=2)
add_table(
    ['Limit', 'Trainer', 'Trainee', 'Live Trader'],
    [
        ['Max position size',  '$100,000', '$10,000', '$50,000'],
        ['Max daily loss',     '$10,000',  '$1,000',  '$5,000'],
        ['Max total exposure', '$500,000', '$25,000', '$200,000'],
        ['Max order value',    '$50,000',  '$5,000',  '$25,000'],
        ['Max trades per day', '100',      '20',      '50'],
        ['Max drawdown %',     '20%',      '10%',     '15%'],
    ])

doc.add_heading('Checking Risk Before a Trade', level=2)
add_code("""\
[passed, violation] = riskLimits_check(profile, 'max_order_value', 30000);
if ~passed
    fprintf('Blocked: %s\\n', violation);
end""")

doc.add_heading('ATE Built-in Risk Checks', level=2)
doc.add_paragraph(
    'The ATE automatically runs ate_riskCheck before every order:')
add_code("""\
[passed, reason] = ate_riskCheck(eng, order);
% Checks: position limits, daily loss, exposure, order value""")

doc.add_page_break()

# ============================================================
# 15. TESTING
# ============================================================
doc.add_heading('15. Testing', level=1)

doc.add_heading('Run Individual Sprint Tests', level=2)
add_code("""\
run_test('S01')    % Python bridge
run_test('S05')    % Technical signals
run_test('S09')    % ATE core
run_test('S12')    % Dashboard
run_test('S21')    % Acceptance tests""")

doc.add_heading('Run All Tests', level=2)
add_code("run_test('all')    % Runs all 214 tests across 21 sprints")

doc.add_heading('Sprint Test Map', level=2)
add_table(
    ['Sprint', 'Area', 'Tests'],
    [
        ['S01', 'Python bridge',               '12'],
        ['S02', 'Data layer',                  '16'],
        ['S03', 'User management & paper sim', '22'],
        ['S04', 'Broker (Alpaca)',             '8'],
        ['S05', 'Technical signals',           '12'],
        ['S06', 'Statistical & fundamental',   '15'],
        ['S07', 'ML & macro signals',          '12'],
        ['S08', 'Strategy combiner',           '10'],
        ['S09', 'ATE core',                    '12'],
        ['S10', 'ATE routing',                 '8'],
        ['S11', 'ATE integration',             '5'],
        ['S12', 'Core dashboard',              '6'],
        ['S13', 'Order & position UI',         '8'],
        ['S14', 'Signal & suggestion panel',   '8'],
        ['S15', 'Trainer & trainee UI',        '8'],
        ['S16', 'Schwab & IBKR brokers',       '6'],
        ['S17', 'Tradier & E*TRADE brokers',   '6'],
        ['S18', 'Portfolio analytics',         '8'],
        ['S19', 'Full integration',            '12'],
        ['S20', 'Performance benchmarks',      '10'],
        ['S21', 'Acceptance & security',       '12'],
    ])

doc.add_page_break()

# ============================================================
# 16. TROUBLESHOOTING
# ============================================================
doc.add_heading('16. Troubleshooting', level=1)

doc.add_heading('Python not found', level=2)
add_code("""\
pyenv                                           % Check what MATLAB sees
pyenv('Version', 'C:\\path\\to\\python.exe');    % Point manually
install                                         % Re-run installer""")

doc.add_heading('Module not found (Python)', level=2)
add_code("""\
cfg = config();
system(sprintf('"%s" -m pip install -r requirements.txt', cfg.pythonPath));
r = pySetup(true);     % Verify""")

doc.add_heading('pyenv cannot be changed', level=2)
doc.add_paragraph(
    'This happens if Python was already loaded in the session. '
    'Restart MATLAB and run:')
add_code("""\
pyenv('Version', 'C:\\path\\to\\python.exe', ...
    'ExecutionMode', 'OutOfProcess');""")

doc.add_heading('Dashboard shows blank', level=2)
doc.add_paragraph("Make sure you pass 'headless', false:")
add_code("dash = ui_createDashboard(profile, struct('headless', false));")

doc.add_heading('Permission denied errors', level=2)
add_code("""\
[ok, reason] = um_isAllowed(profile, 'live_trade');
fprintf('%s\\n', reason);""")

doc.add_page_break()

# ============================================================
# 17. FUNCTION REFERENCE
# ============================================================
doc.add_heading('17. Function Reference', level=1)

doc.add_heading('Core Configuration', level=2)
add_table(['Function', 'Description'], [
    ['config()',        'Returns project configuration struct'],
    ['pySetup()',       'Verify/install Python packages'],
    ['pb_indicators()', 'Compute all technical indicators via Python'],
])

doc.add_heading('User Management', level=2)
add_table(['Function', 'Description'], [
    ['um_createProfile()', 'Create user profile with role'],
    ['um_saveProfile()',   'Save profile to disk'],
    ['um_loadProfile()',   'Load profile from disk'],
    ['um_isAllowed()',     'Check permission for action'],
    ['riskLimits_check()', 'Validate value against risk limit'],
])

doc.add_heading('Signals', level=2)
add_table(['Function', 'Description'], [
    ['sf_dispatch()', 'Route signal name to correct module'],
    ['makeSignal()',  'Create standardized signal struct'],
])

doc.add_heading('Strategy', level=2)
add_table(['Function', 'Description'], [
    ['strat_createStrategy()',  'Define a named strategy'],
    ['strat_evaluate()',        'Evaluate strategy on current data'],
    ['strat_combineSignals()',  'Combine signals into recommendation'],
    ['strat_filterSignals()',   'Filter signals by criteria'],
])

doc.add_heading('ATE', level=2)
add_table(['Function', 'Description'], [
    ['ate_create()',        'Create ATE engine instance'],
    ['ate_addStrategy()',   'Add strategy to engine'],
    ['ate_setState()',      'Change engine state'],
    ['ate_executeBar()',    'Full pipeline: process + route orders'],
    ['ate_processBar()',    'Evaluate strategies only (no execution)'],
    ['ate_generateOrder()', 'Convert recommendation to order'],
    ['ate_riskCheck()',     'Pre-trade risk validation'],
    ['ate_routeOrder()',    'Route order to broker'],
    ['ate_getStatus()',     'Engine status summary'],
    ['ate_getTradeLog()',   'Retrieve trade history'],
    ['ate_log()',           'Log event to engine'],
])

doc.add_heading('Paper Simulation', level=2)
add_table(['Function', 'Description'], [
    ['psim_fill()',      'Simulate order fill at market price'],
    ['psim_portfolio()', 'Update portfolio with fill'],
    ['psim_pnl()',       'Calculate P&L against current prices'],
])

doc.add_heading('Brokers', level=2)
add_table(['Function', 'Description'], [
    ['broker()', 'Route broker actions to correct adapter'],
])

doc.add_heading('Analytics', level=2)
add_table(['Function', 'Description'], [
    ['pb_backtest()',          'Run strategy backtest'],
    ['pb_optimize()',          'Grid search parameter optimization'],
    ['pb_efficientFrontier()', 'Compute efficient frontier'],
    ['pb_tearsheet()',         'Generate performance report'],
    ['pb_exportReport()',      'Export report to CSV/JSON/HTML'],
])

doc.add_heading('Data Providers', level=2)
add_table(['Function', 'Description'], [
    ['yf_getBars()',  'Get OHLCV bars via Yahoo Finance'],
    ['yf_getQuote()', 'Get current quote via Yahoo Finance'],
    ['alp_getBars()', 'Get OHLCV bars via Alpaca'],
    ['alp_getQuote()', 'Get current quote via Alpaca'],
])

doc.add_heading('UI Components', level=2)
add_table(['Function', 'Description'], [
    ['ui_createDashboard()',  'Build main trading dashboard'],
    ['ui_watchlist()',        'Manage watchlist symbols'],
    ['ui_priceChart()',       'Price chart data/config'],
    ['ui_orderEntry()',       'Order entry form'],
    ['ui_positionsTable()',   'Positions display with P&L'],
    ['ui_equityCurve()',      'Equity curve tracking'],
    ['ui_providerSwitch()',   'Switch data provider'],
    ['ui_confirmLive()',      'Live order confirmation dialog'],
    ['ui_stopButton()',       'Emergency stop'],
    ['ui_trainerDashboard()', 'Trainer oversight panel'],
    ['ui_traineeDashboard()', 'Trainee restricted panel'],
    ['ui_learningMode()',     'Learning exercises'],
    ['ui_approvalQueue()',    'Trainer approval queue'],
])

# ============================================================
# SAVE
# ============================================================
out_path = os.path.join(os.path.dirname(__file__), 'USER_GUIDE.docx')
doc.save(out_path)
print(f'Saved: {out_path}')
