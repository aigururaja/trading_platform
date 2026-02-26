function fill = psim_fill(order, marketPrice)
% PSIM_FILL Simulate an order fill in the paper trading simulator
%
% Description:
%   Simulates execution of a market or limit order. Market orders fill
%   at the current market price. Limit orders fill only if the limit
%   price condition is met.
%
% Inputs:
%   order       - struct with fields:
%     .symbol    - char, ticker symbol
%     .side      - char, 'buy' or 'sell'
%     .qty       - double, number of shares
%     .type      - char, 'market' or 'limit'
%     .limitPrice - (required if type='limit') double, limit price
%   marketPrice - double, current market price of the symbol
%
% Outputs:
%   fill - struct with fields:
%     .filled    - logical, whether the order was filled
%     .symbol    - char, ticker symbol
%     .side      - char, 'buy' or 'sell'
%     .qty       - double, shares filled
%     .fillPrice - double, execution price
%     .fillValue - double, total fill value (qty * fillPrice)
%     .timestamp - char, fill time
%     .reason    - char, reason if not filled
%
% Example:
%   order = struct('symbol','AAPL','side','buy','qty',10,'type','market');
%   f = psim_fill(order, 185.50);

    fill = struct();
    fill.symbol    = order.symbol;
    fill.side      = order.side;
    fill.qty       = order.qty;
    fill.timestamp = datestr(now, 'yyyy-mm-dd HH:MM:SS');
    fill.reason    = '';

    switch lower(order.type)
        case 'market'
            fill.filled    = true;
            fill.fillPrice = marketPrice;
            fill.fillValue = order.qty * marketPrice;

        case 'limit'
            if ~isfield(order, 'limitPrice')
                fill.filled    = false;
                fill.fillPrice = 0;
                fill.fillValue = 0;
                fill.reason    = 'Limit order missing limitPrice field';
                return;
            end

            limitOk = false;
            if strcmpi(order.side, 'buy') && marketPrice <= order.limitPrice
                limitOk = true;
            elseif strcmpi(order.side, 'sell') && marketPrice >= order.limitPrice
                limitOk = true;
            end

            if limitOk
                fill.filled    = true;
                fill.fillPrice = marketPrice;
                fill.fillValue = order.qty * marketPrice;
            else
                fill.filled    = false;
                fill.fillPrice = 0;
                fill.fillValue = 0;
                fill.reason    = sprintf('Limit not met: %s limit=%.2f market=%.2f', ...
                    order.side, order.limitPrice, marketPrice);
            end

        otherwise
            fill.filled    = false;
            fill.fillPrice = 0;
            fill.fillValue = 0;
            fill.reason    = sprintf('Unknown order type: %s', order.type);
    end
end
