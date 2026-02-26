function test_S04_broker_alpaca()
% TEST_S04_BROKER_ALPACA Sprint S04 test: Alpaca Broker Adapter
%
% 8 sub-tests: broker dispatcher, 5 order types (paper), cancel, account.
% All tests use paper mode — no live API calls.

    fprintf('=== SPRINT S04 TEST: Broker Alpaca ===\n');
    fprintf('Sprint: S04\n');
    fprintf('File: tests/test_S04_broker_alpaca.m\n');
    fprintf('Date: %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

    p = 0; f = 0;

    % Create test profiles
    trainerProf = um_createProfile('test_s04_trainer', 'trainer');
    liveProf    = um_createProfile('test_s04_live', 'live_trader');
    mktPrice    = 185.50;

    % ---- [T01] broker.m dispatches to Alpaca adapter ----
    try
        order = struct('symbol','AAPL','side','buy','qty',10,'type','market');
        result = broker('placeOrder', 'alpaca', trainerProf, order, mktPrice);
        if isstruct(result) && strcmp(result.mode, 'paper') && strcmp(result.symbol, 'AAPL')
            [p, f] = pr('T01', 'broker.m - dispatches to Alpaca adapter', 'PASS', '', p, f);
        else
            [p, f] = pr('T01', 'broker.m - dispatches to Alpaca adapter', 'FAIL', ...
                'Wrong mode or symbol', p, f);
        end
    catch ME
        [p, f] = pr('T01', 'broker.m - dispatches to Alpaca adapter', 'FAIL', ME.message, p, f);
    end

    % ---- [T02] alp_placeOrder - market order (paper) ----
    try
        order = struct('symbol','AAPL','side','buy','qty',10,'type','market');
        r = alp_placeOrder(order, mktPrice, 'paper', trainerProf);
        if strcmp(r.status, 'filled') && r.fillPrice == mktPrice && r.fillValue == 10 * mktPrice
            [p, f] = pr('T02', 'alp_placeOrder - market order (paper)', 'PASS', '', p, f);
        else
            [p, f] = pr('T02', 'alp_placeOrder - market order (paper)', 'FAIL', ...
                sprintf('status=%s price=%.2f', r.status, r.fillPrice), p, f);
        end
    catch ME
        [p, f] = pr('T02', 'alp_placeOrder - market order (paper)', 'FAIL', ME.message, p, f);
    end

    % ---- [T03] alp_placeOrder - limit order (paper) ----
    try
        order = struct('symbol','AAPL','side','buy','qty',10,'type','limit','limitPrice',186.00);
        r = alp_placeOrder(order, mktPrice, 'paper', trainerProf);
        % market 185.50 <= limit 186.00, should fill
        if strcmp(r.status, 'filled') && r.fillPrice == mktPrice
            [p, f] = pr('T03', 'alp_placeOrder - limit order (paper)', 'PASS', '', p, f);
        else
            [p, f] = pr('T03', 'alp_placeOrder - limit order (paper)', 'FAIL', ...
                sprintf('status=%s price=%.2f', r.status, r.fillPrice), p, f);
        end
    catch ME
        [p, f] = pr('T03', 'alp_placeOrder - limit order (paper)', 'FAIL', ME.message, p, f);
    end

    % ---- [T04] alp_placeOrder - stop order (paper) ----
    try
        % Sell stop at 184.00, market is 185.50 — stop NOT triggered
        order = struct('symbol','AAPL','side','sell','qty',10,'type','stop','stopPrice',184.00);
        rNo = alp_placeOrder(order, 185.50, 'paper', trainerProf);

        % Sell stop at 186.00, market is 185.50 — stop triggered (market <= stop)
        order2 = struct('symbol','AAPL','side','sell','qty',10,'type','stop','stopPrice',186.00);
        rYes = alp_placeOrder(order2, 185.50, 'paper', trainerProf);

        if strcmp(rNo.status, 'pending') && strcmp(rYes.status, 'filled')
            [p, f] = pr('T04', 'alp_placeOrder - stop order (paper)', 'PASS', '', p, f);
        else
            [p, f] = pr('T04', 'alp_placeOrder - stop order (paper)', 'FAIL', ...
                sprintf('noTrigger=%s triggered=%s', rNo.status, rYes.status), p, f);
        end
    catch ME
        [p, f] = pr('T04', 'alp_placeOrder - stop order (paper)', 'FAIL', ME.message, p, f);
    end

    % ---- [T05] alp_placeOrder - stop_limit order (paper) ----
    try
        % Stop triggers at 186, limit at 185 — market is 185.50
        % Stop triggered (sell, market <= stop), then limit sell at 185 — market 185.50 >= 185 = fill
        order = struct('symbol','AAPL','side','sell','qty',10,'type','stop_limit', ...
            'stopPrice',186.00,'limitPrice',185.00);
        r = alp_placeOrder(order, 185.50, 'paper', trainerProf);
        if strcmp(r.status, 'filled')
            [p, f] = pr('T05', 'alp_placeOrder - stop_limit order (paper)', 'PASS', '', p, f);
        else
            [p, f] = pr('T05', 'alp_placeOrder - stop_limit order (paper)', 'FAIL', ...
                sprintf('status=%s', r.status), p, f);
        end
    catch ME
        [p, f] = pr('T05', 'alp_placeOrder - stop_limit order (paper)', 'FAIL', ME.message, p, f);
    end

    % ---- [T06] alp_placeOrder - trailing_stop order (paper) ----
    try
        order = struct('symbol','AAPL','side','sell','qty',10,'type','trailing_stop', ...
            'trailPercent',2.0);
        r = alp_placeOrder(order, mktPrice, 'paper', trainerProf);
        if strcmp(r.status, 'filled') && r.fillPrice == mktPrice
            [p, f] = pr('T06', 'alp_placeOrder - trailing_stop order (paper)', 'PASS', '', p, f);
        else
            [p, f] = pr('T06', 'alp_placeOrder - trailing_stop order (paper)', 'FAIL', ...
                sprintf('status=%s', r.status), p, f);
        end
    catch ME
        [p, f] = pr('T06', 'alp_placeOrder - trailing_stop order (paper)', 'FAIL', ME.message, p, f);
    end

    % ---- [T07] alp_cancelOrder - cancels paper order ----
    try
        r = alp_cancelOrder('paper_000001', 'paper');
        if strcmp(r.status, 'cancelled') && strcmp(r.orderId, 'paper_000001')
            [p, f] = pr('T07', 'alp_cancelOrder - cancels paper order', 'PASS', '', p, f);
        else
            [p, f] = pr('T07', 'alp_cancelOrder - cancels paper order', 'FAIL', ...
                sprintf('status=%s', r.status), p, f);
        end
    catch ME
        [p, f] = pr('T07', 'alp_cancelOrder - cancels paper order', 'FAIL', ME.message, p, f);
    end

    % ---- [T08] alp_getAccount - returns account info (paper) ----
    try
        acct = alp_getAccount('paper', trainerProf);
        if isstruct(acct) && strcmp(acct.mode, 'paper') && strcmp(acct.status, 'ACTIVE') && ...
                acct.equity > 0 && acct.buyingPower > 0 && acct.cash > 0
            [p, f] = pr('T08', 'alp_getAccount - returns account info (paper)', 'PASS', '', p, f);
        else
            [p, f] = pr('T08', 'alp_getAccount - returns account info (paper)', 'FAIL', ...
                'Missing or invalid account fields', p, f);
        end
    catch ME
        [p, f] = pr('T08', 'alp_getAccount - returns account info (paper)', 'FAIL', ME.message, p, f);
    end

    % ---- Summary ----
    fprintf('\n=== RESULTS: %d PASS, %d FAIL ===\n', p, f);
    if f == 0
        fprintf('=== SPRINT S04: COMPLETE ===\n');
    else
        fprintf('=== SPRINT S04: INCOMPLETE - fix failures then re-run ===\n');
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
