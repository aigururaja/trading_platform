function result = schwab_placeOrder(orderSpec, marketPrice, mode, profile)
% SCHWAB_PLACEORDER Place an order via Charles Schwab (paper or live)
%
% Description:
%   Places an order through Schwab. In paper mode, simulates fill
%   via psim_fill. In live mode, sends to Schwab OAuth 2.0 API.
%   Supports market, limit, stop, stop_limit order types.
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
%   r = schwab_placeOrder(order, 185.50, 'paper', profile);

    persistent paperOrderCounter
    if isempty(paperOrderCounter), paperOrderCounter = 0; end

    validTypes = {'market', 'limit', 'stop', 'stop_limit'};
    if ~ismember(lower(orderSpec.type), validTypes)
        error('schwab_placeOrder:invalidType', ...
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
        result.orderId = sprintf('schwab_paper_%06d', paperOrderCounter);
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
        token = creds.schwab.accessToken;
        accountId = creds.schwab.accountId;
    catch
        error('schwab_placeOrder:noCredentials', 'Schwab credentials not found.');
    end

    body = struct();
    body.orderType       = upper(orderSpec.type);
    body.session         = 'NORMAL';
    body.duration        = upper(orderSpec.timeInForce);
    body.orderLegCollection = struct('instrument', ...
        struct('symbol', orderSpec.symbol, 'assetType', 'EQUITY'), ...
        'instruction', upper(orderSpec.side), ...
        'quantity', orderSpec.qty);

    if isfield(orderSpec, 'limitPrice') && orderSpec.limitPrice > 0
        body.price = orderSpec.limitPrice;
    end
    if isfield(orderSpec, 'stopPrice') && orderSpec.stopPrice > 0
        body.stopPrice = orderSpec.stopPrice;
    end

    url = sprintf('https://api.schwabapi.com/trader/v1/accounts/%s/orders', accountId);
    hdrs = {'Authorization', ['Bearer ' token]; 'Content-Type', 'application/json'};
    [resp, st] = httpPost(url, body, hdrs);
    if ~st.ok
        error('schwab_placeOrder:apiError', 'Schwab API error: %s', st.message);
    end

    result = buildResult(orderSpec, 'submitted', 0, 0, 'live', '');
    if isfield(resp, 'orderId')
        result.orderId = resp.orderId;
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
    r.broker    = 'schwab';
end
