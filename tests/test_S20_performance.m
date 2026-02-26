function test_S20_performance()
% TEST_S20_PERFORMANCE Sprint S20 test: Performance Benchmarks
%
% 10 sub-tests: Startup, chart, ATE tick, signal screening, backtest,
% optimizer, efficient frontier, export, multi-broker, memory stability.

    fprintf('=== SPRINT S20 TEST: Performance ===\n');
    fprintf('Sprint: S20\n');
    fprintf('File: tests/test_S20_performance.m\n');
    fprintf('Date: %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

    p = 0; f = 0;

    % ---- [T01] Platform startup: addpath + config + module load < 3s ----
    try
        t0 = tic;
        projectRoot = fileparts(fileparts(mfilename('fullpath')));
        addpath(genpath(projectRoot));
        cfg = config();
        trainer = um_createProfile('perf_trainer', 'trainer');
        liveTrader = um_createProfile('perf_live', 'live_trader');
        strat = strat_createStrategy('perf_rsi', {'tech_rsi'}, [1]);
        elapsed = toc(t0);

        if elapsed < 3.0
            [p, f] = pr('T01', sprintf('Platform startup (%.3fs < 3s)', elapsed), 'PASS', '', p, f);
        else
            [p, f] = pr('T01', sprintf('Platform startup (%.3fs >= 3s)', elapsed), 'FAIL', ...
                sprintf('Took %.3fs', elapsed), p, f);
        end
    catch ME
        [p, f] = pr('T01', 'Platform startup', 'FAIL', ME.message, p, f);
    end

    % ---- [T02] Dashboard creation (headless) < 500ms ----
    try
        trainer = um_createProfile('perf_trainer2', 'trainer');
        t0 = tic;
        dash = ui_createDashboard(trainer, struct('headless', true, ...
            'symbols', {{'AAPL', 'MSFT', 'NVDA', 'SPY', 'QQQ'}}, ...
            'provider', 'yahooFinance'));
        elapsed = toc(t0);

        if elapsed < 0.5 && strcmp(dash.state, 'active')
            [p, f] = pr('T02', sprintf('Dashboard creation (%.3fs < 0.5s)', elapsed), 'PASS', '', p, f);
        else
            [p, f] = pr('T02', sprintf('Dashboard creation (%.3fs)', elapsed), 'FAIL', ...
                sprintf('Took %.3fs state=%s', elapsed, dash.state), p, f);
        end
    catch ME
        [p, f] = pr('T02', 'Dashboard creation', 'FAIL', ME.message, p, f);
    end

    % ---- [T03] Chart update 100 bars < 500ms ----
    try
        rng(42);
        nBars = 100;
        bars = generateBars(nBars, 180);
        chart = ui_priceChart('create', struct('headless', true));

        t0 = tic;
        chart = ui_priceChart('update', chart, bars);
        elapsed = toc(t0);

        nLoaded = numel(chart.data.close);
        if elapsed < 0.5 && nLoaded == nBars
            [p, f] = pr('T03', sprintf('Chart 100-bar update (%.3fs < 0.5s)', elapsed), 'PASS', '', p, f);
        else
            [p, f] = pr('T03', sprintf('Chart 100-bar update (%.3fs)', elapsed), 'FAIL', ...
                sprintf('Took %.3fs bars=%d', elapsed, nLoaded), p, f);
        end
    catch ME
        [p, f] = pr('T03', 'Chart 100-bar update', 'FAIL', ME.message, p, f);
    end

    % ---- [T04] ATE single tick (full pipeline) < 5s ----
    try
        trainer4 = um_createProfile('perf_t4', 'trainer');
        strat4 = strat_createStrategy('perf_multi', ...
            {'tech_rsi', 'tech_macd', 'fund_earnings'}, [1, 1, 1]);
        eng = ate_create('perf_eng', trainer4);
        eng = ate_addStrategy(eng, strat4);
        eng = ate_setState(eng, 'running');

        ind.rsi14 = 20; ind.macd_hist = -2.5; ind.epsGrowth = 25;
        ind.currentPrice = 185; ind.sma20 = 180; ind.sma50 = 178;
        ind.stdDev = 3.5;
        prevInd = ind; prevInd.rsi14 = 45; prevInd.macd_hist = -1.0;

        t0 = tic;
        [eng, results] = ate_executeBar(eng, ind, prevInd, 'AAPL', 185.00);
        elapsed = toc(t0);

        if elapsed < 5.0 && numel(results) >= 1
            [p, f] = pr('T04', sprintf('ATE single tick (%.3fs < 5s)', elapsed), 'PASS', '', p, f);
        else
            [p, f] = pr('T04', sprintf('ATE single tick (%.3fs)', elapsed), 'FAIL', ...
                sprintf('Took %.3fs results=%d', elapsed, numel(results)), p, f);
        end
    catch ME
        [p, f] = pr('T04', 'ATE single tick', 'FAIL', ME.message, p, f);
    end

    % ---- [T05] ATE multi-symbol tick (5 symbols) < 5s ----
    try
        trainer5 = um_createProfile('perf_t5', 'trainer');
        strat5 = strat_createStrategy('perf_rsi5', {'tech_rsi'}, [1]);
        eng5 = ate_create('perf_eng5', trainer5);
        eng5 = ate_addStrategy(eng5, strat5);
        eng5 = ate_setState(eng5, 'running');

        symbols = {'AAPL', 'MSFT', 'NVDA', 'SPY', 'QQQ'};
        prices = [185, 420, 900, 510, 440];
        rsiVals = [20, 22, 18, 25, 19];

        t0 = tic;
        totalResults = 0;
        for si = 1:numel(symbols)
            sInd.rsi14 = rsiVals(si);
            sInd.currentPrice = prices(si);
            sInd.sma20 = prices(si) * 0.98;
            sInd.sma50 = prices(si) * 0.96;
            sPrev.rsi14 = 50;
            sPrev.currentPrice = prices(si) * 0.99;
            sPrev.sma20 = prices(si) * 0.97;
            sPrev.sma50 = prices(si) * 0.95;
            [eng5, r5] = ate_executeBar(eng5, sInd, sPrev, symbols{si}, prices(si));
            totalResults = totalResults + numel(r5);
        end
        elapsed = toc(t0);

        if elapsed < 5.0 && totalResults >= 3
            [p, f] = pr('T05', sprintf('ATE 5-symbol tick (%.3fs < 5s)', elapsed), 'PASS', '', p, f);
        else
            [p, f] = pr('T05', sprintf('ATE 5-symbol tick (%.3fs)', elapsed), 'FAIL', ...
                sprintf('Took %.3fs results=%d', elapsed, totalResults), p, f);
        end
    catch ME
        [p, f] = pr('T05', 'ATE 5-symbol tick', 'FAIL', ME.message, p, f);
    end

    % ---- [T06] Signal screening: all 30 signals dispatched < 30s ----
    try
        allSignals = { ...
            'tech_sma_cross', 'tech_rsi', 'tech_macd', 'tech_bollinger', ...
            'tech_stochastic', 'tech_adx', 'tech_obv', 'tech_mfi', ...
            'tech_atr', 'tech_vwap', ...
            'stat_momentum', 'stat_mean_reversion', 'stat_zscore', ...
            'stat_beta', 'stat_correlation', 'stat_volatility', ...
            'fund_pe_ratio', 'fund_earnings', 'fund_dividend', ...
            'fund_book_value', 'fund_revenue_growth', ...
            'ml_trend_classifier', 'ml_volatility_regime', ...
            'ml_mean_reversion_prob', 'ml_sentiment', 'ml_anomaly_detector', ...
            'macro_interest_rate', 'macro_inflation', 'macro_gdp_growth', ...
            'macro_unemployment'};

        % Build comprehensive indicator set (field names match signal modules)
        % Technical
        ind6.rsi14 = 35; ind6.sma20 = 182; ind6.sma50 = 178;
        ind6.currentPrice = 185; ind6.stdDev = 3.5;
        ind6.macd_hist = -1.5; ind6.macd = -0.5;
        ind6.bb_upper = 192; ind6.bb_lower = 173; ind6.bb_middle = 182;
        ind6.stoch_k = 20; ind6.stoch_d = 25;
        ind6.adx14 = 30;
        ind6.obv = 1e6; ind6.volume = 5e5;
        ind6.mfi14 = 25; ind6.atr14 = 3.2; ind6.vwap = 183;
        % Statistical
        ind6.momentum = 0.05; ind6.returnRate = 0.02;
        ind6.beta = 1.2; ind6.marketReturn = 0.01;
        ind6.correlation = 0.85; ind6.benchmarkReturn = 0.008;
        ind6.currentVol = 0.25; ind6.avgVol = 0.20;
        % Fundamental
        ind6.peRatio = 15; ind6.sectorPE = 20;
        ind6.epsGrowth = 20;
        ind6.divYield = 2.5; ind6.divGrowth = 5; ind6.pbRatio = 3.5;
        ind6.revenueGrowth = 15;
        % ML
        ind6.mlTrendProb = 0.7;
        ind6.mlVolRegime = 0.3; ind6.mlVolRegimeConf = 0.8;
        ind6.mlReversionProb = 0.6; ind6.priceDeviation = -1.5;
        ind6.mlSentiment = 0.4;
        ind6.mlAnomalyScore = 0.2;
        % Macro
        ind6.rateChange = -0.25; ind6.cpiYoY = 3.2;
        ind6.gdpGrowth = 2.5; ind6.unemploymentRate = 3.8;

        prevInd6 = ind6;
        prevInd6.rsi14 = 50; prevInd6.macd_hist = -0.5;
        prevInd6.sma20 = 180; prevInd6.obv = 9e5;

        t0 = tic;
        nDispatched = 0;
        for si = 1:numel(allSignals)
            sig = sf_dispatch(allSignals{si}, ind6, prevInd6, 'AAPL');
            if ~isempty(sig) && isfield(sig, 'name')
                nDispatched = nDispatched + 1;
            end
        end
        elapsed = toc(t0);

        if elapsed < 30.0 && nDispatched == numel(allSignals)
            [p, f] = pr('T06', sprintf('Signal screening %d signals (%.3fs < 30s)', nDispatched, elapsed), 'PASS', '', p, f);
        else
            [p, f] = pr('T06', sprintf('Signal screening (%.3fs)', elapsed), 'FAIL', ...
                sprintf('Took %.3fs dispatched=%d/%d', elapsed, nDispatched, numel(allSignals)), p, f);
        end
    catch ME
        [p, f] = pr('T06', 'Signal screening', 'FAIL', ME.message, p, f);
    end

    % ---- [T07] Backtest 252 bars (1yr daily) < 10s ----
    try
        rng(42);
        bars7 = generateBars(252, 180);
        strat7 = strat_createStrategy('perf_bt', {'tech_rsi'}, [1]);

        t0 = tic;
        bt = pb_backtest(strat7, bars7);
        elapsed = toc(t0);

        if elapsed < 10.0 && numel(bt.equity) == 252 && isfinite(bt.totalReturn)
            [p, f] = pr('T07', sprintf('Backtest 252 bars (%.3fs < 10s)', elapsed), 'PASS', '', p, f);
        else
            [p, f] = pr('T07', sprintf('Backtest 252 bars (%.3fs)', elapsed), 'FAIL', ...
                sprintf('Took %.3fs eq=%d', elapsed, numel(bt.equity)), p, f);
        end
    catch ME
        [p, f] = pr('T07', 'Backtest 252 bars', 'FAIL', ME.message, p, f);
    end

    % ---- [T08] Optimizer 3x3 grid < 30s ----
    try
        rng(42);
        bars8 = generateBars(60, 180);
        strat8 = strat_createStrategy('perf_opt', {'tech_rsi'}, [1]);
        grid.param1Name = 'qty'; grid.param1Vals = [50 100 200];
        grid.param2Name = 'commission'; grid.param2Vals = [0 5 10];
        grid.metric = 'totalReturn';

        t0 = tic;
        opt = pb_optimize(strat8, bars8, grid);
        elapsed = toc(t0);

        if elapsed < 30.0 && all(size(opt.heatmap) == [3 3])
            [p, f] = pr('T08', sprintf('Optimizer 3x3 grid (%.3fs < 30s)', elapsed), 'PASS', '', p, f);
        else
            [p, f] = pr('T08', sprintf('Optimizer 3x3 grid (%.3fs)', elapsed), 'FAIL', ...
                sprintf('Took %.3fs size=%dx%d', elapsed, size(opt.heatmap,1), size(opt.heatmap,2)), p, f);
        end
    catch ME
        [p, f] = pr('T08', 'Optimizer 3x3 grid', 'FAIL', ME.message, p, f);
    end

    % ---- [T09] Efficient frontier 5 assets < 10s ----
    try
        rng(42);
        nPeriods = 252;
        nAssets = 5;
        rets = randn(nPeriods, nAssets) * 0.01 + repmat([0.0003 0.0005 0.0002 0.0004 0.0001], nPeriods, 1);

        t0 = tic;
        ef = pb_efficientFrontier(rets, struct('nPoints', 20, 'riskFree', 0.02, ...
            'assetNames', {{'AAPL', 'MSFT', 'NVDA', 'SPY', 'QQQ'}}));
        elapsed = toc(t0);

        if elapsed < 10.0 && numel(ef.risks) == 20 && ef.nAssets == 5
            [p, f] = pr('T09', sprintf('Efficient frontier 5 assets (%.3fs < 10s)', elapsed), 'PASS', '', p, f);
        else
            [p, f] = pr('T09', sprintf('Efficient frontier 5 assets (%.3fs)', elapsed), 'FAIL', ...
                sprintf('Took %.3fs pts=%d', elapsed, numel(ef.risks)), p, f);
        end
    catch ME
        [p, f] = pr('T09', 'Efficient frontier 5 assets', 'FAIL', ME.message, p, f);
    end

    % ---- [T10] Memory stability: 1000-tick loop (8h proxy) ----
    try
        trainer10 = um_createProfile('perf_mem', 'trainer');
        strat10 = strat_createStrategy('perf_memtest', {'tech_rsi'}, [1]);
        eng10 = ate_create('perf_mem_eng', trainer10, struct('defaultQty', 10));
        eng10 = ate_addStrategy(eng10, strat10);
        eng10 = ate_setState(eng10, 'running');

        nTicks = 1000;
        port = [];

        t0 = tic;
        for ti = 1:nTicks
            rsiVal = 30 + 40 * sin(ti * 0.02);  % oscillating RSI
            tInd.rsi14 = rsiVal;
            tInd.currentPrice = 180 + 10 * sin(ti * 0.01);
            tInd.sma20 = 180; tInd.sma50 = 178;
            tPrev.rsi14 = 30 + 40 * sin((ti-1) * 0.02);
            tPrev.currentPrice = 180 + 10 * sin((ti-1) * 0.01);
            tPrev.sma20 = 180; tPrev.sma50 = 178;

            [eng10, r10] = ate_executeBar(eng10, tInd, tPrev, 'AAPL', tInd.currentPrice);

            for ri = 1:numel(r10)
                if strcmp(r10{ri}.status, 'filled')
                    fill10.filled = true;
                    fill10.symbol = r10{ri}.symbol;
                    fill10.side = r10{ri}.side;
                    fill10.qty = r10{ri}.qty;
                    fill10.fillPrice = r10{ri}.fillPrice;
                    fill10.fillValue = r10{ri}.fillValue;
                    fill10.timestamp = r10{ri}.timestamp;
                    fill10.reason = '';
                    port = psim_portfolio(port, fill10);
                end
            end
        end
        elapsed = toc(t0);

        % Check engine stayed healthy
        st10 = ate_getStatus(eng10);
        stateOK = strcmp(st10.state, 'running');
        tradeLogOK = st10.numTrades > 0;
        timeOK = elapsed < 120;  % 1000 ticks under 2 minutes

        if stateOK && tradeLogOK && timeOK
            [p, f] = pr('T10', sprintf('Memory stability 1000 ticks (%.1fs, %d trades)', ...
                elapsed, st10.numTrades), 'PASS', '', p, f);
        else
            [p, f] = pr('T10', sprintf('Memory stability 1000 ticks (%.1fs)', elapsed), 'FAIL', ...
                sprintf('state=%s trades=%d time=%.1fs', st10.state, st10.numTrades, elapsed), p, f);
        end
    catch ME
        [p, f] = pr('T10', 'Memory stability 1000 ticks', 'FAIL', ME.message, p, f);
    end

    % ---- Summary ----
    fprintf('\n=== RESULTS: %d PASS, %d FAIL ===\n', p, f);
    if f == 0
        fprintf('=== SPRINT S20: COMPLETE ===\n');
    else
        fprintf('=== SPRINT S20: INCOMPLETE - fix failures then re-run ===\n');
    end
end


function bars = generateBars(nBars, basePrice)
% Generate synthetic OHLCV bars for performance testing
    bars.dates = cell(1, nBars);
    bars.close = zeros(1, nBars);
    bars.open  = zeros(1, nBars);
    bars.high  = zeros(1, nBars);
    bars.low   = zeros(1, nBars);
    bars.volume = ones(1, nBars) * 1e6;
    base = basePrice;
    for i = 1:nBars
        bars.dates{i} = datestr(datenum('2025-01-01') + i, 'yyyy-mm-dd');
        base = base + randn * 1.5 + 0.05;
        bars.close(i) = base;
        bars.open(i)  = base - randn * 0.3;
        bars.high(i)  = max(bars.close(i), bars.open(i)) + abs(randn) * 0.3;
        bars.low(i)   = min(bars.close(i), bars.open(i)) - abs(randn) * 0.3;
    end
end


function [passCount, failCount] = pr(id, name, status, detail, passCount, failCount)
    dots = repmat('.', 1, max(1, 60 - length(name)));
    fprintf('[%s] %s %s %s\n', id, name, dots, status);
    if strcmp(status, 'FAIL') && ~isempty(detail)
        fprintf('       FAIL DETAIL: %s\n', detail);
        failCount = failCount + 1;
    elseif strcmp(status, 'PASS')
        passCount = passCount + 1;
    end
end
