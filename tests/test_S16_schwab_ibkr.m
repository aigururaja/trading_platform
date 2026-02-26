function test_S16_schwab_ibkr()
% TEST_S16_SCHWAB_IBKR Sprint S16 test: Schwab & IBKR Broker Adapters
%
% 6 sub-tests: Schwab paper order, IBKR paper order, broker dispatcher
% routing, account queries, order types, risk check enforcement.

    fprintf('=== SPRINT S16 TEST: Schwab & IBKR Brokers ===\n');
    fprintf('Sprint: S16\n');
    fprintf('File: tests/test_S16_schwab_ibkr.m\n');
    fprintf('Date: %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

    p = 0; f = 0;

    profile = um_createProfile('test_s16', 'trainer');
    liveProfile = um_createProfile('live_s16', 'live_trader');

    % ---- [T01] Schwab paper market order ----
    try
        order = struct('symbol', 'AAPL', 'side', 'buy', 'qty', 10, 'type', 'market');
        r = schwab_placeOrder(order, 185.00, 'paper', profile);

        filledOK = strcmp(r.status, 'filled') && r.fillPrice == 185.00;
        fieldsOK = strcmp(r.symbol, 'AAPL') && strcmp(r.side, 'buy') && ...
            r.qty == 10 && strcmp(r.mode, 'paper') && strcmp(r.broker, 'schwab');
        idOK = ~isempty(r.orderId) && contains(r.orderId, 'schwab_paper');
        valueOK = r.fillValue == 1850.00;

        if filledOK && fieldsOK && idOK && valueOK
            [p, f] = pr('T01', 'Schwab paper market order', 'PASS', '', p, f);
        else
            [p, f] = pr('T01', 'Schwab paper market order', 'FAIL', ...
                sprintf('filled=%d fields=%d id=%d val=%d', filledOK, fieldsOK, idOK, valueOK), p, f);
        end
    catch ME
        [p, f] = pr('T01', 'Schwab paper market order', 'FAIL', ME.message, p, f);
    end

    % ---- [T02] IBKR paper market order ----
    try
        order = struct('symbol', 'MSFT', 'side', 'sell', 'qty', 20, 'type', 'market');
        r = ibkr_placeOrder(order, 420.00, 'paper', profile);

        filledOK = strcmp(r.status, 'filled') && r.fillPrice == 420.00;
        fieldsOK = strcmp(r.symbol, 'MSFT') && strcmp(r.side, 'sell') && ...
            r.qty == 20 && strcmp(r.mode, 'paper') && strcmp(r.broker, 'ibkr');
        idOK = ~isempty(r.orderId) && contains(r.orderId, 'ibkr_paper');
        valueOK = r.fillValue == 8400.00;

        if filledOK && fieldsOK && idOK && valueOK
            [p, f] = pr('T02', 'IBKR paper market order', 'PASS', '', p, f);
        else
            [p, f] = pr('T02', 'IBKR paper market order', 'FAIL', ...
                sprintf('filled=%d fields=%d id=%d val=%d', filledOK, fieldsOK, idOK, valueOK), p, f);
        end
    catch ME
        [p, f] = pr('T02', 'IBKR paper market order', 'FAIL', ME.message, p, f);
    end

    % ---- [T03] Broker dispatcher routes to Schwab and IBKR ----
    try
        order = struct('symbol', 'SPY', 'side', 'buy', 'qty', 5, 'type', 'market');

        rSchwab = broker('placeOrder', 'schwab', profile, order, 500.00);
        schwabOK = strcmp(rSchwab.status, 'filled') && strcmp(rSchwab.broker, 'schwab');

        rIbkr = broker('placeOrder', 'ibkr', profile, order, 500.00);
        ibkrOK = strcmp(rIbkr.status, 'filled') && strcmp(rIbkr.broker, 'ibkr');

        % Alpaca still works
        rAlp = broker('placeOrder', 'alpaca', profile, order, 500.00);
        alpOK = strcmp(rAlp.status, 'filled');

        if schwabOK && ibkrOK && alpOK
            [p, f] = pr('T03', 'Broker dispatcher routes to Schwab and IBKR', 'PASS', '', p, f);
        else
            [p, f] = pr('T03', 'Broker dispatcher routes to Schwab and IBKR', 'FAIL', ...
                sprintf('schwab=%d ibkr=%d alp=%d', schwabOK, ibkrOK, alpOK), p, f);
        end
    catch ME
        [p, f] = pr('T03', 'Broker dispatcher routes to Schwab and IBKR', 'FAIL', ME.message, p, f);
    end

    % ---- [T04] Account queries for both brokers ----
    try
        acctSchwab = broker('getAccount', 'schwab', profile);
        schwabOK = strcmp(acctSchwab.broker, 'schwab') && acctSchwab.equity == 1000000 && ...
            strcmp(acctSchwab.status, 'active') && strcmp(acctSchwab.mode, 'paper');

        acctIbkr = broker('getAccount', 'ibkr', profile);
        ibkrOK = strcmp(acctIbkr.broker, 'ibkr') && acctIbkr.equity == 1000000 && ...
            strcmp(acctIbkr.status, 'active') && strcmp(acctIbkr.mode, 'paper');

        if schwabOK && ibkrOK
            [p, f] = pr('T04', 'Account queries for both brokers', 'PASS', '', p, f);
        else
            [p, f] = pr('T04', 'Account queries for both brokers', 'FAIL', ...
                sprintf('schwab=%d ibkr=%d', schwabOK, ibkrOK), p, f);
        end
    catch ME
        [p, f] = pr('T04', 'Account queries for both brokers', 'FAIL', ME.message, p, f);
    end

    % ---- [T05] Limit and stop orders on Schwab & IBKR ----
    try
        % Schwab limit order (fills: buy limit 190 when market 185)
        limOrder = struct('symbol', 'AAPL', 'side', 'buy', 'qty', 10, ...
            'type', 'limit', 'limitPrice', 190);
        rLim = schwab_placeOrder(limOrder, 185.00, 'paper', profile);
        limOK = strcmp(rLim.status, 'filled') && rLim.fillPrice == 185.00;

        % IBKR stop order (triggers: sell stop 180 when market 175)
        stopOrder = struct('symbol', 'AAPL', 'side', 'sell', 'qty', 10, ...
            'type', 'stop', 'stopPrice', 180);
        rStop = ibkr_placeOrder(stopOrder, 175.00, 'paper', profile);
        stopOK = strcmp(rStop.status, 'filled');

        % IBKR stop order (does not trigger: sell stop 170 when market 175)
        stopOrder2 = struct('symbol', 'AAPL', 'side', 'sell', 'qty', 10, ...
            'type', 'stop', 'stopPrice', 170);
        rStop2 = ibkr_placeOrder(stopOrder2, 175.00, 'paper', profile);
        noTrigOK = strcmp(rStop2.status, 'pending');

        if limOK && stopOK && noTrigOK
            [p, f] = pr('T05', 'Limit and stop orders on Schwab & IBKR', 'PASS', '', p, f);
        else
            [p, f] = pr('T05', 'Limit and stop orders on Schwab & IBKR', 'FAIL', ...
                sprintf('lim=%d stop=%d noTrig=%d', limOK, stopOK, noTrigOK), p, f);
        end
    catch ME
        [p, f] = pr('T05', 'Limit and stop orders on Schwab & IBKR', 'FAIL', ME.message, p, f);
    end

    % ---- [T06] Risk check enforcement on new brokers ----
    try
        % Create profile with low order value limit
        restrictedProfile = um_createProfile('restricted', 'trainer', ...
            struct('max_order_value', 1000));

        % Order exceeds limit on Schwab
        bigOrder = struct('symbol', 'AAPL', 'side', 'buy', 'qty', 100, 'type', 'market');
        rSchwab = schwab_placeOrder(bigOrder, 185.00, 'paper', restrictedProfile);
        schwabRejOK = strcmp(rSchwab.status, 'rejected');

        % Order exceeds limit on IBKR
        rIbkr = ibkr_placeOrder(bigOrder, 185.00, 'paper', restrictedProfile);
        ibkrRejOK = strcmp(rIbkr.status, 'rejected');

        % Small order passes
        smallOrder = struct('symbol', 'AAPL', 'side', 'buy', 'qty', 5, 'type', 'market');
        rSmall = schwab_placeOrder(smallOrder, 185.00, 'paper', restrictedProfile);
        smallOK = strcmp(rSmall.status, 'filled');

        if schwabRejOK && ibkrRejOK && smallOK
            [p, f] = pr('T06', 'Risk check enforcement on new brokers', 'PASS', '', p, f);
        else
            [p, f] = pr('T06', 'Risk check enforcement on new brokers', 'FAIL', ...
                sprintf('schwabRej=%d ibkrRej=%d small=%d', schwabRejOK, ibkrRejOK, smallOK), p, f);
        end
    catch ME
        [p, f] = pr('T06', 'Risk check enforcement on new brokers', 'FAIL', ME.message, p, f);
    end

    % ---- Summary ----
    fprintf('\n=== RESULTS: %d PASS, %d FAIL ===\n', p, f);
    if f == 0
        fprintf('=== SPRINT S16: COMPLETE ===\n');
    else
        fprintf('=== SPRINT S16: INCOMPLETE - fix failures then re-run ===\n');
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
