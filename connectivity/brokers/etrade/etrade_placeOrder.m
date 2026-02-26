function result = etrade_placeOrder(orderSpec, marketPrice, mode, profile)
% ETRADE_PLACEORDER Place an order via E*TRADE (paper or live)
%
% Description:
%   Places an order through E*TRADE OAuth 1.0a API. Paper mode
%   simulates fill via psim_fill. Live mode sends to E*TRADE REST API.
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
%            .status, .fillPrice, .fillValue, .timestamp, .mode, .reason, .broker
%
% Example:
%   order = struct('symbol','AAPL','side','buy','qty',10,'type','market');
%   r = etrade_placeOrder(order, 185.50, 'paper', profile);

    persistent paperOrderCounter
    if isempty(paperOrderCounter), paperOrderCounter = 0; end

    validTypes = {'market', 'limit', 'stop', 'stop_limit'};
    if ~ismember(lower(orderSpec.type), validTypes)
        error('etrade_placeOrder:invalidType', ...
            'Invalid order type ''%s''. Must be: %s', orderSpec.type, strjoin(validTypes, ', '));
    end

    if ~isfield(orderSpec, 'timeInForce'), orderSpec.timeInForce = 'day'; end

    orderValue = orderSpec.qty * marketPrice;
    [passed, violation] = riskLimits_check(profile, 'max_order_value', orderValue);
    if ~passed
        result = buildResult(orderSpec, 'rejected', 0, 0, mode, violation.message);
        return;
    end

    if strcmp(mode, 'paper')
        result = executePaper(orderSpec, marketPrice, mode);
        paperOrderCounter = paperOrderCounter + 1;
        result.orderId = sprintf('etrade_paper_%06d', paperOrderCounter);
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
        consumerKey = creds.etrade.consumerKey;
        accountIdKey = creds.etrade.accountIdKey;
    catch
        error('etrade_placeOrder:noCredentials', 'E*TRADE credentials not found.');
    end

    sideCode = 'BUY';
    if strcmpi(orderSpec.side, 'sell'), sideCode = 'SELL'; end

    body = struct();
    body.orderType      = upper(orderSpec.type);
    body.clientOrderId  = sprintf('et_%d', round(now * 1e6));
    body.order = struct('allOrNone', 'false', ...
        'priceType', upper(orderSpec.type), ...
        'orderTerm', upper(orderSpec.timeInForce), ...
        'marketSession', 'REGULAR', ...
        'instrument', struct('product', struct('securityType', 'EQ', ...
        'symbol', orderSpec.symbol), ...
        'orderAction', sideCode, ...
        'quantityType', 'QUANTITY', ...
        'quantity', orderSpec.qty));

    if isfield(orderSpec, 'limitPrice') && orderSpec.limitPrice > 0
        body.order.limitPrice = orderSpec.limitPrice;
    end
    if isfield(orderSpec, 'stopPrice') && orderSpec.stopPrice > 0
        body.order.stopPrice = orderSpec.stopPrice;
    end

    url = sprintf('https://api.etrade.com/v1/accounts/%s/orders/place', accountIdKey);
    hdrs = {'Content-Type', 'application/json'; ...
            'consumerKey', consumerKey};
    [resp, st] = httpPost(url, body, hdrs);
    if ~st.ok
        error('etrade_placeOrder:apiError', 'E*TRADE API error: %s', st.message);
    end

    result = buildResult(orderSpec, 'submitted', 0, 0, 'live', '');
    if isfield(resp, 'PlaceOrderResponse') && isfield(resp.PlaceOrderResponse, 'OrderId')
        result.orderId = num2str(resp.PlaceOrderResponse.OrderId);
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
    r.broker    = 'etrade';
end
