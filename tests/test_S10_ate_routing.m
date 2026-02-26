function test_S10_ate_routing()
% TEST_S10_ATE_ROUTING Sprint S10 test: ATE Order Routing
%
% 8 sub-tests: order routing to broker, full executeBar pipeline,
% trade log retrieval/filtering, engine status reporting.
% All tests use paper mode.

    fprintf('=== SPRINT S10 TEST: ATE Routing ===\n');
    fprintf('Sprint: S10\n');
    fprintf('File: tests/test_S10_ate_routing.m\n');
    fprintf('Date: %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

    p = 0; f = 0;

    profile = um_createProfile('test_s10', 'trainer');
    mktPrice = 185.50;

    % ---- [T01] ate_routeOrder - routes buy order to paper broker ----
    try
        eng = ate_create('route_test', profile);
        order.symbol = 'AAPL'; order.side = 'buy'; order.qty = 10;
        order.type = 'market'; order.score = 0.5; order.strategyName = 'test';
        result = ate_routeOrder(eng, order, mktPrice);
        if strcmp(result.status, 'filled') && strcmp(result.mode, 'paper') && ...
                strcmp(result.symbol, 'AAPL') && result.fillPrice == mktPrice && ...
                result.ateScore == 0.5
            [p, f] = pr('T01', 'ate_routeOrder - routes buy to paper broker', 'PASS', '', p, f);
        else
            [p, f] = pr('T01', 'ate_routeOrder - routes buy to paper broker', 'FAIL', ...
                sprintf('status=%s mode=%s', result.status, result.mode), p, f);
        end
    catch ME
        [p, f] = pr('T01', 'ate_routeOrder - routes buy to paper broker', 'FAIL', ME.message, p, f);
    end

    % ---- [T02] ate_routeOrder - routes sell order ----
    try
        eng = ate_create('route_test', profile);
        order.symbol = 'TSLA'; order.side = 'sell'; order.qty = 5;
        order.type = 'market'; order.score = -0.3; order.strategyName = 'test';
        result = ate_routeOrder(eng, order, 250.00);
        if strcmp(result.status, 'filled') && strcmp(result.symbol, 'TSLA') && ...
                result.fillPrice == 250.00
            [p, f] = pr('T02', 'ate_routeOrder - routes sell order', 'PASS', '', p, f);
        else
            [p, f] = pr('T02', 'ate_routeOrder - routes sell order', 'FAIL', ...
                sprintf('status=%s', result.status), p, f);
        end
    catch ME
        [p, f] = pr('T02', 'ate_routeOrder - routes sell order', 'FAIL', ME.message, p, f);
    end

    % ---- [T03] ate_executeBar - full pipeline produces filled result ----
    try
        eng = ate_create('exec_test', profile);
        strat = strat_createStrategy('rsi_only', {'tech_rsi'}, [1]);
        eng = ate_addStrategy(eng, strat);
        eng = ate_setState(eng, 'running');

        ind.rsi14 = 22;  % oversold -> buy
        [eng, results] = ate_executeBar(eng, ind, [], 'AAPL', mktPrice);
        if numel(results) == 1 && strcmp(results{1}.status, 'filled') && ...
                strcmp(results{1}.mode, 'paper') && results{1}.fillPrice == mktPrice
            [p, f] = pr('T03', 'ate_executeBar - full pipeline filled', 'PASS', '', p, f);
        else
            [p, f] = pr('T03', 'ate_executeBar - full pipeline filled', 'FAIL', ...
                sprintf('nRes=%d', numel(results)), p, f);
        end
    catch ME
        [p, f] = pr('T03', 'ate_executeBar - full pipeline filled', 'FAIL', ME.message, p, f);
    end

    % ---- [T04] ate_executeBar - neutral signal produces no result ----
    try
        eng = ate_create('exec_test', profile);
        strat = strat_createStrategy('rsi_only', {'tech_rsi'}, [1]);
        eng = ate_addStrategy(eng, strat);
        eng = ate_setState(eng, 'running');

        ind.rsi14 = 50;  % neutral zone
        [eng, results] = ate_executeBar(eng, ind, [], 'AAPL', mktPrice);
        if isempty(results)
            [p, f] = pr('T04', 'ate_executeBar - neutral produces nothing', 'PASS', '', p, f);
        else
            [p, f] = pr('T04', 'ate_executeBar - neutral produces nothing', 'FAIL', ...
                sprintf('nRes=%d', numel(results)), p, f);
        end
    catch ME
        [p, f] = pr('T04', 'ate_executeBar - neutral produces nothing', 'FAIL', ME.message, p, f);
    end

    % ---- [T05] ate_getTradeLog - returns all trades ----
    try
        eng = ate_create('log_test', profile);
        strat = strat_createStrategy('rsi_only', {'tech_rsi'}, [1]);
        eng = ate_addStrategy(eng, strat);
        eng = ate_setState(eng, 'running');

        ind1.rsi14 = 22;  % buy
        [eng, ~] = ate_executeBar(eng, ind1, [], 'AAPL', 185);
        ind2.rsi14 = 85;  % sell
        [eng, ~] = ate_executeBar(eng, ind2, [], 'TSLA', 250);

        log = ate_getTradeLog(eng);
        if numel(log) == 2 && strcmp(log{1}.symbol, 'AAPL') && strcmp(log{2}.symbol, 'TSLA')
            [p, f] = pr('T05', 'ate_getTradeLog - returns all trades', 'PASS', '', p, f);
        else
            [p, f] = pr('T05', 'ate_getTradeLog - returns all trades', 'FAIL', ...
                sprintf('count=%d', numel(log)), p, f);
        end
    catch ME
        [p, f] = pr('T05', 'ate_getTradeLog - returns all trades', 'FAIL', ME.message, p, f);
    end

    % ---- [T06] ate_getTradeLog - filters by symbol ----
    try
        % reuse eng from T05
        log = ate_getTradeLog(eng, struct('symbol', 'AAPL'));
        if numel(log) == 1 && strcmp(log{1}.symbol, 'AAPL')
            [p, f] = pr('T06', 'ate_getTradeLog - filters by symbol', 'PASS', '', p, f);
        else
            [p, f] = pr('T06', 'ate_getTradeLog - filters by symbol', 'FAIL', ...
                sprintf('count=%d', numel(log)), p, f);
        end
    catch ME
        [p, f] = pr('T06', 'ate_getTradeLog - filters by symbol', 'FAIL', ME.message, p, f);
    end

    % ---- [T07] ate_getStatus - returns engine summary ----
    try
        st = ate_getStatus(eng);
        if strcmp(st.name, 'log_test') && strcmp(st.state, 'running') && ...
                st.numStrategies == 1 && st.numTrades == 2 && ...
                st.barCount == 2 && ischar(st.lastUpdated)
            [p, f] = pr('T07', 'ate_getStatus - returns engine summary', 'PASS', '', p, f);
        else
            [p, f] = pr('T07', 'ate_getStatus - returns engine summary', 'FAIL', ...
                sprintf('trades=%d bars=%d', st.numTrades, st.barCount), p, f);
        end
    catch ME
        [p, f] = pr('T07', 'ate_getStatus - returns engine summary', 'FAIL', ME.message, p, f);
    end

    % ---- [T08] ate_getStatus - tracks buy/sell counts ----
    try
        if st.numBuyTrades == 1 && st.numSellTrades == 1
            [p, f] = pr('T08', 'ate_getStatus - buy/sell trade counts', 'PASS', '', p, f);
        else
            [p, f] = pr('T08', 'ate_getStatus - buy/sell trade counts', 'FAIL', ...
                sprintf('buy=%d sell=%d', st.numBuyTrades, st.numSellTrades), p, f);
        end
    catch ME
        [p, f] = pr('T08', 'ate_getStatus - buy/sell trade counts', 'FAIL', ME.message, p, f);
    end

    % ---- Summary ----
    fprintf('\n=== RESULTS: %d PASS, %d FAIL ===\n', p, f);
    if f == 0
        fprintf('=== SPRINT S10: COMPLETE ===\n');
    else
        fprintf('=== SPRINT S10: INCOMPLETE - fix failures then re-run ===\n');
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
