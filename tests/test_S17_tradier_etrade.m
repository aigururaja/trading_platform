function test_S17_tradier_etrade()
% TEST_S17_TRADIER_ETRADE Sprint S17 test: Tradier & E*TRADE Brokers
%
% 6 sub-tests: Tradier paper order, E*TRADE paper order, dispatcher
% routing, account queries, all 5-broker compliance, order types.

    fprintf('=== SPRINT S17 TEST: Tradier & E*TRADE Brokers ===\n');
    fprintf('Sprint: S17\n');
    fprintf('File: tests/test_S17_tradier_etrade.m\n');
    fprintf('Date: %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

    p = 0; f = 0;

    profile = um_createProfile('test_s17', 'trainer');

    % ---- [T01] Tradier paper market order ----
    try
        order = struct('symbol', 'AAPL', 'side', 'buy', 'qty', 15, 'type', 'market');
        r = tradier_placeOrder(order, 190.00, 'paper', profile);

        filledOK = strcmp(r.status, 'filled') && r.fillPrice == 190.00;
        fieldsOK = strcmp(r.symbol, 'AAPL') && strcmp(r.side, 'buy') && ...
            r.qty == 15 && strcmp(r.mode, 'paper') && strcmp(r.broker, 'tradier');
        idOK = ~isempty(r.orderId) && contains(r.orderId, 'tradier_paper');
        valueOK = r.fillValue == 2850.00;

        if filledOK && fieldsOK && idOK && valueOK
            [p, f] = pr('T01', 'Tradier paper market order', 'PASS', '', p, f);
        else
            [p, f] = pr('T01', 'Tradier paper market order', 'FAIL', ...
                sprintf('filled=%d fields=%d id=%d val=%d', filledOK, fieldsOK, idOK, valueOK), p, f);
        end
    catch ME
        [p, f] = pr('T01', 'Tradier paper market order', 'FAIL', ME.message, p, f);
    end

    % ---- [T02] E*TRADE paper market order ----
    try
        order = struct('symbol', 'GOOGL', 'side', 'sell', 'qty', 8, 'type', 'market');
        r = etrade_placeOrder(order, 175.00, 'paper', profile);

        filledOK = strcmp(r.status, 'filled') && r.fillPrice == 175.00;
        fieldsOK = strcmp(r.symbol, 'GOOGL') && strcmp(r.side, 'sell') && ...
            r.qty == 8 && strcmp(r.mode, 'paper') && strcmp(r.broker, 'etrade');
        idOK = ~isempty(r.orderId) && contains(r.orderId, 'etrade_paper');
        valueOK = r.fillValue == 1400.00;

        if filledOK && fieldsOK && idOK && valueOK
            [p, f] = pr('T02', 'E*TRADE paper market order', 'PASS', '', p, f);
        else
            [p, f] = pr('T02', 'E*TRADE paper market order', 'FAIL', ...
                sprintf('filled=%d fields=%d id=%d val=%d', filledOK, fieldsOK, idOK, valueOK), p, f);
        end
    catch ME
        [p, f] = pr('T02', 'E*TRADE paper market order', 'FAIL', ME.message, p, f);
    end

    % ---- [T03] Broker dispatcher routes to Tradier & E*TRADE ----
    try
        order = struct('symbol', 'SPY', 'side', 'buy', 'qty', 5, 'type', 'market');

        rTradier = broker('placeOrder', 'tradier', profile, order, 500.00);
        tradierOK = strcmp(rTradier.status, 'filled') && strcmp(rTradier.broker, 'tradier');

        rEtrade = broker('placeOrder', 'etrade', profile, order, 500.00);
        etradeOK = strcmp(rEtrade.status, 'filled') && strcmp(rEtrade.broker, 'etrade');

        if tradierOK && etradeOK
            [p, f] = pr('T03', 'Broker dispatcher routes to Tradier & E*TRADE', 'PASS', '', p, f);
        else
            [p, f] = pr('T03', 'Broker dispatcher routes to Tradier & E*TRADE', 'FAIL', ...
                sprintf('tradier=%d etrade=%d', tradierOK, etradeOK), p, f);
        end
    catch ME
        [p, f] = pr('T03', 'Broker dispatcher routes to Tradier & E*TRADE', 'FAIL', ME.message, p, f);
    end

    % ---- [T04] Account queries for Tradier & E*TRADE ----
    try
        acctT = broker('getAccount', 'tradier', profile);
        tradierOK = strcmp(acctT.broker, 'tradier') && acctT.equity == 1000000 && ...
            strcmp(acctT.status, 'active') && strcmp(acctT.mode, 'paper');

        acctE = broker('getAccount', 'etrade', profile);
        etradeOK = strcmp(acctE.broker, 'etrade') && acctE.equity == 1000000 && ...
            strcmp(acctE.status, 'active') && strcmp(acctE.mode, 'paper');

        if tradierOK && etradeOK
            [p, f] = pr('T04', 'Account queries for Tradier & E*TRADE', 'PASS', '', p, f);
        else
            [p, f] = pr('T04', 'Account queries for Tradier & E*TRADE', 'FAIL', ...
                sprintf('tradier=%d etrade=%d', tradierOK, etradeOK), p, f);
        end
    catch ME
        [p, f] = pr('T04', 'Account queries for Tradier & E*TRADE', 'FAIL', ME.message, p, f);
    end

    % ---- [T05] All 5-broker compliance: paper order on each ----
    try
        order = struct('symbol', 'TSLA', 'side', 'buy', 'qty', 3, 'type', 'market');
        brokers = {'alpaca', 'schwab', 'ibkr', 'tradier', 'etrade'};
        allOK = true;

        for i = 1:numel(brokers)
            r = broker('placeOrder', brokers{i}, profile, order, 250.00);
            if ~strcmp(r.status, 'filled') || r.fillPrice ~= 250.00
                allOK = false;
                break;
            end
        end

        % Cancel on each
        cancelOK = true;
        for i = 1:numel(brokers)
            rc = broker('cancelOrder', brokers{i}, profile, 'test_order_123');
            if ~strcmp(rc.status, 'cancelled')
                cancelOK = false;
                break;
            end
        end

        if allOK && cancelOK
            [p, f] = pr('T05', 'All 5-broker compliance (paper order + cancel)', 'PASS', '', p, f);
        else
            [p, f] = pr('T05', 'All 5-broker compliance (paper order + cancel)', 'FAIL', ...
                sprintf('orders=%d cancel=%d', allOK, cancelOK), p, f);
        end
    catch ME
        [p, f] = pr('T05', 'All 5-broker compliance (paper order + cancel)', 'FAIL', ME.message, p, f);
    end

    % ---- [T06] Limit orders on Tradier & E*TRADE ----
    try
        % Tradier limit buy (fills: limit 200 when market 190)
        limOrder = struct('symbol', 'AAPL', 'side', 'buy', 'qty', 10, ...
            'type', 'limit', 'limitPrice', 200);
        rLim = tradier_placeOrder(limOrder, 190.00, 'paper', profile);
        tradierLimOK = strcmp(rLim.status, 'filled') && rLim.fillPrice == 190.00;

        % E*TRADE stop order (triggers: sell stop 180 when market 175)
        stopOrder = struct('symbol', 'AAPL', 'side', 'sell', 'qty', 10, ...
            'type', 'stop', 'stopPrice', 180);
        rStop = etrade_placeOrder(stopOrder, 175.00, 'paper', profile);
        etradeStopOK = strcmp(rStop.status, 'filled');

        % Risk check: order too large
        restrictedProfile = um_createProfile('restricted17', 'trainer', ...
            struct('max_order_value', 500));
        bigOrder = struct('symbol', 'AAPL', 'side', 'buy', 'qty', 100, 'type', 'market');
        rRejT = tradier_placeOrder(bigOrder, 190.00, 'paper', restrictedProfile);
        rRejE = etrade_placeOrder(bigOrder, 190.00, 'paper', restrictedProfile);
        riskOK = strcmp(rRejT.status, 'rejected') && strcmp(rRejE.status, 'rejected');

        if tradierLimOK && etradeStopOK && riskOK
            [p, f] = pr('T06', 'Limit/stop orders and risk checks', 'PASS', '', p, f);
        else
            [p, f] = pr('T06', 'Limit/stop orders and risk checks', 'FAIL', ...
                sprintf('lim=%d stop=%d risk=%d', tradierLimOK, etradeStopOK, riskOK), p, f);
        end
    catch ME
        [p, f] = pr('T06', 'Limit/stop orders and risk checks', 'FAIL', ME.message, p, f);
    end

    % ---- Summary ----
    fprintf('\n=== RESULTS: %d PASS, %d FAIL ===\n', p, f);
    if f == 0
        fprintf('=== SPRINT S17: COMPLETE ===\n');
    else
        fprintf('=== SPRINT S17: INCOMPLETE - fix failures then re-run ===\n');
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
