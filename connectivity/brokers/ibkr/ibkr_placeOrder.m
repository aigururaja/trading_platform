function result = ibkr_placeOrder(orderSpec, marketPrice, mode, profile)
% IBKR_PLACEORDER Place an order via Interactive Brokers (paper or live)
%
% Description:
%   Places an order through IBKR Client Portal Gateway API.
%   Paper mode simulates fill via psim_fill. Live mode sends to
%   IBKR CP Gateway REST API (localhost:5000).
%
% Inputs:
%   orderSpec   - struct with .symbol, .side, .qty, .type, etc.
%   marketPrice - double, current market price
%   mode        - char, 'paper' or 'live'
%   profile     - struct, user profile
%
% Outputs:
%   result - struct with .orderId, .symbol, .side, .qty, .type,
%            .status, .fillPrice, .fillValue, .timestamp, .mode, .reason
%
% Example:
%   order = struct('symbol','AAPL','side','buy','qty',10,'type','market');
%   r = ibkr_placeOrder(order, 185.50, 'paper', profile);

    persistent paperOrderCounter
    if isempty(paperOrderCounter), paperOrderCounter = 0; end

    validTypes = {'market', 'limit', 'stop', 'stop_limit'};
    if ~ismember(lower(orderSpec.type), validTypes)
        error('ibkr_placeOrder:invalidType', ...
            'Invalid order type ''%s''. Must be: %s', orderSpec.type, strjoin(validTypes, ', '));
    end

    if ~isfield(orderSpec, 'timeInForce'), orderSpec.timeInForce = 'day'; end

    % Risk check
    orderValue = orderSpec.qty * marketPrice;
    [passed, violation] = riskLimits_check(profile, 'max_order_value', orderValue);
    if ~passed
        result = buildResult(orderSpec, 'rejected', 0, 0, mode, violation.message);
        return;
    end

    if strcmp(mode, 'paper')
        result = executePaper(orderSpec, marketPrice, mode);
        paperOrderCounter = paperOrderCounter + 1;
        result.orderId = sprintf('ibkr_paper_%06d', paperOrderCounter);
    else
        result = executeLive(orderSpec);
    end
end


function result = executePaper(orderSpec, marketPrice, mode)
    simOrder = struct('symbol', orderSpec.symbol, 'side', orderSpec.side, ...
        'qty', orderSpec.qty, 'type', '');

    switch lower(orderSpec.type)
        case 'market'
            simOrder.type = 'market';
            fill = psim_fill(simOrder, marketPrice);
        case 'limit'
            simOrder.type = 'limit';
            simOrder.limitPrice = orderSpec.limitPrice;
            fill = psim_fill(simOrder, marketPrice);
        case 'stop'
            simOrder.type = 'market';
            if (strcmpi(orderSpec.side, 'sell') && marketPrice <= orderSpec.stopPrice) || ...
               (strcmpi(orderSpec.side, 'buy')  && marketPrice >= orderSpec.stopPrice)
                fill = psim_fill(simOrder, marketPrice);
            else
                fill = struct('filled', false, 'fillPrice', 0, 'fillValue', 0, ...
                    'symbol', orderSpec.symbol, 'side', orderSpec.side, ...
                    'qty', orderSpec.qty, 'timestamp', datestr(now, 'yyyy-mm-dd HH:MM:SS'), ...
                    'reason', 'Stop not triggered');
            end
        case 'stop_limit'
            if (strcmpi(orderSpec.side, 'sell') && marketPrice <= orderSpec.stopPrice) || ...
               (strcmpi(orderSpec.side, 'buy')  && marketPrice >= orderSpec.stopPrice)
                simOrder.type = 'limit';
                simOrder.limitPrice = orderSpec.limitPrice;
                fill = psim_fill(simOrder, marketPrice);
            else
                fill = struct('filled', false, 'fillPrice', 0, 'fillValue', 0, ...
                    'symbol', orderSpec.symbol, 'side', orderSpec.side, ...
                    'qty', orderSpec.qty, 'timestamp', datestr(now, 'yyyy-mm-dd HH:MM:SS'), ...
                    'reason', 'Stop not triggered');
            end
    end

    if fill.filled
        result = buildResult(orderSpec, 'filled', fill.fillPrice, fill.fillValue, mode, '');
    else
        reason = '';
        if isfield(fill, 'reason'), reason = fill.reason; end
        result = buildResult(orderSpec, 'pending', 0, 0, mode, reason);
    end
end


function result = executeLive(orderSpec)
    try
        creds = credentials();
        accountId = creds.ibkr.accountId;
    catch
        error('ibkr_placeOrder:noCredentials', 'IBKR credentials not found.');
    end

    % IBKR CP Gateway runs on localhost
    sideCode = 'BUY';
    if strcmpi(orderSpec.side, 'sell'), sideCode = 'SELL'; end

    body = struct();
    body.conid       = 0;  % Would need contract lookup in production
    body.orderType   = upper(orderSpec.type);
    body.side        = sideCode;
    body.quantity    = orderSpec.qty;
    body.tif         = upper(orderSpec.timeInForce);

    if isfield(orderSpec, 'limitPrice') && orderSpec.limitPrice > 0
        body.price = orderSpec.limitPrice;
    end
    if isfield(orderSpec, 'stopPrice') && orderSpec.stopPrice > 0
        body.auxPrice = orderSpec.stopPrice;
    end

    url = sprintf('https://localhost:5000/v1/api/iserver/account/%s/orders', accountId);
    hdrs = {'Content-Type', 'application/json'};
    [resp, st] = httpPost(url, body, hdrs);
    if ~st.ok
        error('ibkr_placeOrder:apiError', 'IBKR API error: %s', st.message);
    end

    result = buildResult(orderSpec, 'submitted', 0, 0, 'live', '');
    if isfield(resp, 'order_id')
        result.orderId = resp.order_id;
    end
end


function r = buildResult(orderSpec, status, fillPrice, fillValue, mode, reason)
    r.orderId   = '';
    r.symbol    = orderSpec.symbol;
    r.side      = orderSpec.side;
    r.qty       = orderSpec.qty;
    r.type      = orderSpec.type;
    r.status    = status;
    r.fillPrice = fillPrice;
    r.fillValue = fillValue;
    r.timestamp = datestr(now, 'yyyy-mm-dd HH:MM:SS');
    r.mode      = mode;
    r.reason    = reason;
    r.broker    = 'ibkr';
end
