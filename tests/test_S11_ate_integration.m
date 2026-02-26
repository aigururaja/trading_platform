function test_S11_ate_integration()
% TEST_S11_ATE_INTEGRATION Sprint S11 test: ATE End-to-End Integration
%
% 5 sub-tests: multi-bar simulation, multi-strategy engine, portfolio
% tracking after trades, P&L calculation, full pipeline from signals
% through broker execution to portfolio state. All paper mode.

    fprintf('=== SPRINT S11 TEST: ATE Integration ===\n');
    fprintf('Sprint: S11\n');
    fprintf('File: tests/test_S11_ate_integration.m\n');
    fprintf('Date: %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

    p = 0; f = 0;

    profile = um_createProfile('test_s11', 'trainer');

    % ---- [T01] Multi-bar simulation: 5 bars with varying signals ----
    try
        eng = ate_create('integ_test', profile, struct('cooldownBars', 1));
        strat = strat_createStrategy('rsi_mfi', {'tech_rsi', 'tech_mfi'}, [1, 1]);
        eng = ate_addStrategy(eng, strat);
        eng = ate_setState(eng, 'running');

        % Bar 1: strong buy (RSI=20, MFI=15)
        ind1.rsi14 = 20; ind1.mfi14 = 15;
        [eng, r1] = ate_executeBar(eng, ind1, [], 'AAPL', 180.00);
        % Bar 2: neutral (RSI=50, MFI=50) - cooldown anyway
        ind2.rsi14 = 50; ind2.mfi14 = 50;
        [eng, r2] = ate_executeBar(eng, ind2, [], 'AAPL', 182.00);
        % Bar 3: sell signal (RSI=78, MFI=85)
        ind3.rsi14 = 78; ind3.mfi14 = 85;
        [eng, r3] = ate_executeBar(eng, ind3, [], 'AAPL', 190.00);
        % Bar 4: neutral
        ind4.rsi14 = 55; ind4.mfi14 = 45;
        [eng, r4] = ate_executeBar(eng, ind4, [], 'AAPL', 188.00);
        % Bar 5: buy on different symbol
        ind5.rsi14 = 18; ind5.mfi14 = 12;
        [eng, r5] = ate_executeBar(eng, ind5, [], 'MSFT', 420.00);

        nTrades = numel(eng.tradeLog);
        % Expect: bar1=buy AAPL, bar2=nothing, bar3=sell AAPL, bar4=nothing, bar5=buy MSFT
        if eng.barCount == 5 && nTrades >= 2 && ...
                numel(r1) == 1 && isempty(r2) && numel(r5) == 1
            [p, f] = pr('T01', 'Multi-bar simulation (5 bars, mixed signals)', 'PASS', '', p, f);
        else
            [p, f] = pr('T01', 'Multi-bar simulation (5 bars, mixed signals)', 'FAIL', ...
                sprintf('bars=%d trades=%d r1=%d r2=%d r5=%d', ...
                eng.barCount, nTrades, numel(r1), numel(r2), numel(r5)), p, f);
        end
    catch ME
        [p, f] = pr('T01', 'Multi-bar simulation (5 bars, mixed signals)', 'FAIL', ME.message, p, f);
    end

    % ---- [T02] Multi-strategy engine: two strategies on same data ----
    try
        eng2 = ate_create('multi_strat', profile);
        strat1 = strat_createStrategy('tech_combo', {'tech_rsi'}, [1]);
        strat2 = strat_createStrategy('macro_combo', {'macro_gdp_growth'}, [1]);
        eng2 = ate_addStrategy(eng2, strat1);
        eng2 = ate_addStrategy(eng2, strat2);
        eng2 = ate_setState(eng2, 'running');

        % Both strategies should fire: RSI=22(buy) + GDP=4.5(buy)
        ind.rsi14 = 22; ind.gdpGrowth = 4.5;
        [eng2, results] = ate_executeBar(eng2, ind, [], 'SPY', 500.00);

        st = ate_getStatus(eng2);
        if st.numStrategies == 2 && numel(results) == 1 && ...
                strcmp(results{1}.status, 'filled')
            [p, f] = pr('T02', 'Multi-strategy engine (2 strategies)', 'PASS', '', p, f);
        else
            [p, f] = pr('T02', 'Multi-strategy engine (2 strategies)', 'FAIL', ...
                sprintf('strats=%d results=%d', st.numStrategies, numel(results)), p, f);
        end
    catch ME
        [p, f] = pr('T02', 'Multi-strategy engine (2 strategies)', 'FAIL', ME.message, p, f);
    end

    % ---- [T03] Portfolio tracking after ATE trades ----
    try
        eng3 = ate_create('portfolio_test', profile);
        strat = strat_createStrategy('rsi_only', {'tech_rsi'}, [1]);
        eng3 = ate_addStrategy(eng3, strat);
        eng3 = ate_setState(eng3, 'running');

        % Execute a buy trade
        ind.rsi14 = 20;
        [eng3, r] = ate_executeBar(eng3, ind, [], 'AAPL', 180.00);

        % Verify trade executed and result has portfolio-relevant data
        if numel(r) == 1 && strcmp(r{1}.status, 'filled') && ...
                r{1}.fillPrice == 180.00 && r{1}.qty > 0 && ...
                r{1}.fillValue > 0
            % Convert broker result to psim_fill-compatible struct
            fill.filled    = true;
            fill.symbol    = r{1}.symbol;
            fill.side      = r{1}.side;
            fill.qty       = r{1}.qty;
            fill.fillPrice = r{1}.fillPrice;
            fill.fillValue = r{1}.fillValue;
            fill.timestamp = r{1}.timestamp;
            fill.reason    = '';
            % Verify portfolio can track this fill
            port = psim_portfolio([], fill);
            if isstruct(port) && isfield(port, 'cash') && port.cash < 1000000 && ...
                    numel(port.positions) == 1 && strcmp(port.positions(1).symbol, 'AAPL')
                [p, f] = pr('T03', 'Portfolio tracking after ATE trades', 'PASS', '', p, f);
            else
                [p, f] = pr('T03', 'Portfolio tracking after ATE trades', 'FAIL', ...
                    'Portfolio not updated correctly', p, f);
            end
        else
            [p, f] = pr('T03', 'Portfolio tracking after ATE trades', 'FAIL', ...
                sprintf('nRes=%d', numel(r)), p, f);
        end
    catch ME
        [p, f] = pr('T03', 'Portfolio tracking after ATE trades', 'FAIL', ME.message, p, f);
    end

    % ---- [T04] Trade log integrity across full pipeline ----
    try
        % Use eng from T01 which ran 5 bars
        log = ate_getTradeLog(eng);
        allValid = true;
        for i = 1:numel(log)
            entry = log{i};
            if ~isfield(entry, 'bar') || ~isfield(entry, 'symbol') || ...
                    ~isfield(entry, 'direction') || ~isfield(entry, 'qty') || ...
                    ~isfield(entry, 'score') || ~isfield(entry, 'strategy') || ...
                    ~isfield(entry, 'timestamp')
                allValid = false;
                break;
            end
        end
        if allValid && numel(log) >= 2
            [p, f] = pr('T04', 'Trade log integrity (all fields present)', 'PASS', '', p, f);
        else
            [p, f] = pr('T04', 'Trade log integrity (all fields present)', 'FAIL', ...
                sprintf('valid=%d count=%d', allValid, numel(log)), p, f);
        end
    catch ME
        [p, f] = pr('T04', 'Trade log integrity (all fields present)', 'FAIL', ME.message, p, f);
    end

    % ---- [T05] Cross-category signal pipeline through ATE ----
    try
        eng5 = ate_create('cross_cat', profile);
        strat = strat_createStrategy('full_mix', ...
            {'tech_rsi', 'fund_earnings', 'ml_sentiment', 'macro_gdp_growth'}, ...
            [1, 1, 1, 1]);
        eng5 = ate_addStrategy(eng5, strat);
        eng5 = ate_setState(eng5, 'running');

        % All signals bullish
        ind.rsi14 = 22; ind.epsGrowth = 25;
        ind.mlSentiment = 0.7; ind.gdpGrowth = 4.0;
        [eng5, results] = ate_executeBar(eng5, ind, [], 'NVDA', 900.00);

        if numel(results) == 1 && strcmp(results{1}.status, 'filled') && ...
                strcmp(results{1}.mode, 'paper')
            log5 = ate_getTradeLog(eng5);
            if numel(log5) == 1 && strcmp(log5{1}.strategy, 'full_mix')
                [p, f] = pr('T05', 'Cross-category signal pipeline through ATE', 'PASS', '', p, f);
            else
                [p, f] = pr('T05', 'Cross-category signal pipeline through ATE', 'FAIL', ...
                    sprintf('logCount=%d', numel(log5)), p, f);
            end
        else
            [p, f] = pr('T05', 'Cross-category signal pipeline through ATE', 'FAIL', ...
                sprintf('nRes=%d', numel(results)), p, f);
        end
    catch ME
        [p, f] = pr('T05', 'Cross-category signal pipeline through ATE', 'FAIL', ME.message, p, f);
    end

    % ---- Summary ----
    fprintf('\n=== RESULTS: %d PASS, %d FAIL ===\n', p, f);
    if f == 0
        fprintf('=== SPRINT S11: COMPLETE ===\n');
    else
        fprintf('=== SPRINT S11: INCOMPLETE - fix failures then re-run ===\n');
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
