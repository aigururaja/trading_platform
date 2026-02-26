function order = ate_generateOrder(recommendation, defaultQty)
% ATE_GENERATEORDER Convert a strategy recommendation into an order struct
%
% Description:
%   Translates a recommendation's direction and strength into a
%   market order. Quantity can be scaled by strength.
%
% Inputs:
%   recommendation - struct from strat_evaluate/strat_combineSignals
%   defaultQty     - int, base order quantity
%
% Outputs:
%   order - struct with: symbol, side, qty, type, score, strategyName
%
% Example:
%   ord = ate_generateOrder(rec, 100);

    if nargin < 2, defaultQty = 100; end

    order.symbol = recommendation.symbol;

    if strcmp(recommendation.direction, 'buy')
        order.side = 'buy';
    elseif strcmp(recommendation.direction, 'sell')
        order.side = 'sell';
    else
        order.side = 'neutral';
    end

    % Scale quantity by strength (min 1 share)
    scaledQty = round(defaultQty * recommendation.strength);
    order.qty = max(1, scaledQty);

    order.type         = 'market';
    order.score        = recommendation.score;
    order.strategyName = recommendation.strategyName;
    order.timestamp    = datestr(now, 'yyyy-mm-dd HH:MM:SS');
end
