function result = tradier_placeOrder(orderSpec, marketPrice, mode, profile)
% TRADIER_PLACEORDER Place an order via Tradier (paper or live)
%
% Description:
%   Places an order through Tradier sandbox/live API. Paper mode
%   simulates fill via psim_fill. Live mode sends to Tradier REST API.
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
%   r = tradier_placeOrder(order, 185.50, 'paper', profile);

    persistent paperOrderCounter
    if isempty(paperOrderCounter), paperOrderCounter = 0; end

    validTypes = {'market', 'limit', 'stop', 'stop_limit'};
    if ~ismember(lower(orderSpec.type), validTypes)
        error('tradier_placeOrder:invalidType', ...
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
        result.orderId = sprintf('tradier_paper_%06d', paperOrderCounter);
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
        token = creds.tradier.accessToken;
        accountId = creds.tradier.accountId;
    catch
        error('tradier_placeOrder:noCredentials', 'Tradier credentials not found.');
    end

    body = struct();
    body.class    = 'equity';
    body.symbol   = orderSpec.symbol;
    body.side     = orderSpec.side;
    body.quantity = num2str(orderSpec.qty);
    body.type     = orderSpec.type;
    body.duration = orderSpec.timeInForce;

    if isfield(orderSpec, 'limitPrice') && orderSpec.limitPrice > 0
        body.price = num2str(orderSpec.limitPrice);
    end
    if isfield(orderSpec, 'stopPrice') && orderSpec.stopPrice > 0
        body.stop = num2str(orderSpec.stopPrice);
    end

    url = sprintf('https://api.tradier.com/v1/accounts/%s/orders', accountId);
    hdrs = {'Authorization', ['Bearer ' token]; 'Accept', 'application/json'};
    [resp, st] = httpPost(url, body, hdrs);
    if ~st.ok
        error('tradier_placeOrder:apiError', 'Tradier API error: %s', st.message);
    end

    result = buildResult(orderSpec, 'submitted', 0, 0, 'live', '');
    if isfield(resp, 'order') && isfield(resp.order, 'id')
        result.orderId = num2str(resp.order.id);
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
    r.broker    = 'tradier';
end
