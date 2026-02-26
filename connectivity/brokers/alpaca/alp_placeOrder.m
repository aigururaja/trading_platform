function result = alp_placeOrder(orderSpec, marketPrice, mode, profile)
% ALP_PLACEORDER Place an order via Alpaca (paper or live)
%
% Description:
%   Places an order through Alpaca. In paper mode, simulates the fill
%   via psim_fill. In live mode, sends to Alpaca REST API.
%   Supports 5 order types: market, limit, stop, stop_limit, trailing_stop.
%
% Inputs:
%   orderSpec   - struct with fields:
%     .symbol       - char, ticker symbol
%     .side         - char, 'buy' or 'sell'
%     .qty          - double, number of shares
%     .type         - char: 'market','limit','stop','stop_limit','trailing_stop'
%     .limitPrice   - double (required for limit, stop_limit)
%     .stopPrice    - double (required for stop, stop_limit)
%     .trailPercent - double (required for trailing_stop)
%     .timeInForce  - char (optional, default 'day')
%   marketPrice - double, current market price
%   mode        - char, 'paper' or 'live'
%   profile     - struct, user profile (for risk checks)
%
% Outputs:
%   result - struct with fields:
%     .orderId, .symbol, .side, .qty, .type, .status,
%     .fillPrice, .fillValue, .timestamp, .mode
%
% Example:
%   order = struct('symbol','AAPL','side','buy','qty',10,'type','market');
%   r = alp_placeOrder(order, 185.50, 'paper', profile);

    persistent paperOrderCounter
    if isempty(paperOrderCounter), paperOrderCounter = 0; end

    % Validate order type
    validTypes = {'market', 'limit', 'stop', 'stop_limit', 'trailing_stop'};
    if ~ismember(lower(orderSpec.type), validTypes)
        error('alp_placeOrder:invalidType', ...
            'Invalid order type ''%s''. Must be: %s', orderSpec.type, strjoin(validTypes, ', '));
    end

    % Set defaults
    if ~isfield(orderSpec, 'timeInForce'), orderSpec.timeInForce = 'day'; end

    % Risk check: max_order_value
    orderValue = orderSpec.qty * marketPrice;
    [passed, violation] = riskLimits_check(profile, 'max_order_value', orderValue);
    if ~passed
        result = buildResult(orderSpec, 'rejected', 0, 0, mode, '');
        result.reason = violation.message;
        return;
    end

    if strcmp(mode, 'paper')
        result = executePaper(orderSpec, marketPrice, mode);
        paperOrderCounter = paperOrderCounter + 1;
        result.orderId = sprintf('paper_%06d', paperOrderCounter);
    else
        result = executeLive(orderSpec);
    end
end


function result = executePaper(orderSpec, marketPrice, mode)
% Simulate order execution in paper mode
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
            % Stop order triggers when market reaches stop price
            simOrder.type = 'market';
            if (strcmpi(orderSpec.side, 'sell') && marketPrice <= orderSpec.stopPrice) || ...
               (strcmpi(orderSpec.side, 'buy')  && marketPrice >= orderSpec.stopPrice)
                fill = psim_fill(simOrder, marketPrice);
            else
                fill = struct('filled', false, 'fillPrice', 0, 'fillValue', 0, ...
                    'symbol', orderSpec.symbol, 'side', orderSpec.side, ...
                    'qty', orderSpec.qty, 'timestamp', datestr(now, 'yyyy-mm-dd HH:MM:SS'), ...
                    'reason', sprintf('Stop not triggered: market=%.2f stop=%.2f', ...
                    marketPrice, orderSpec.stopPrice));
            end

        case 'stop_limit'
            % Stop-limit: triggers at stop price, fills at limit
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

        case 'trailing_stop'
            % Trailing stop: triggers when price drops trailPercent from peak
            trailPrice = marketPrice * (1 - orderSpec.trailPercent / 100);
            simOrder.type = 'market';
            % In simulation, always fill (trailing stop is for ongoing monitoring)
            fill = psim_fill(simOrder, marketPrice);
            fill.trailPrice = trailPrice;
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
% Execute order via Alpaca REST API (live mode)
    try
        creds = credentials();
        apiKey    = creds.alpaca.apiKey;
        apiSecret = creds.alpaca.apiSecret;
    catch
        error('alp_placeOrder:noCredentials', 'Alpaca credentials not found.');
    end

    body = struct();
    body.symbol      = orderSpec.symbol;
    body.side        = orderSpec.side;
    body.qty         = num2str(orderSpec.qty);
    body.type        = orderSpec.type;
    body.time_in_force = orderSpec.timeInForce;

    if isfield(orderSpec, 'limitPrice') && ~isempty(orderSpec.limitPrice)
        body.limit_price = num2str(orderSpec.limitPrice);
    end
    if isfield(orderSpec, 'stopPrice') && ~isempty(orderSpec.stopPrice)
        body.stop_price = num2str(orderSpec.stopPrice);
    end
    if isfield(orderSpec, 'trailPercent') && ~isempty(orderSpec.trailPercent)
        body.trail_percent = num2str(orderSpec.trailPercent);
    end

    hdrs = {'APCA-API-KEY-ID', apiKey; 'APCA-API-SECRET-KEY', apiSecret};
    [resp, st] = httpPost('https://paper-api.alpaca.markets/v2/orders', body, hdrs);
    if ~st.ok
        error('alp_placeOrder:apiError', 'Alpaca API error: %s', st.message);
    end

    result = buildResult(orderSpec, resp.status, 0, 0, 'live', '');
    result.orderId = resp.id;
end


function r = buildResult(orderSpec, status, fillPrice, fillValue, mode, reason)
    r = struct();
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
end
