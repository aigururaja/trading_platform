function result = ate_routeOrder(engine, order, marketPrice)
% ATE_ROUTEORDER Route an ATE-generated order to the broker layer
%
% Description:
%   Sends an order through the broker dispatcher for execution.
%   Automatically determines paper/live mode from engine profile.
%   Returns the broker execution result.
%
% Inputs:
%   engine      - struct, ATE instance (uses .profile)
%   order       - struct, order from ate_generateOrder
%   marketPrice - double, current market price for paper fills
%
% Outputs:
%   result - struct from broker('placeOrder', ...) with execution details
%
% Example:
%   res = ate_routeOrder(engine, order, 185.50);

    brokerOrder.symbol = order.symbol;
    brokerOrder.side   = order.side;
    brokerOrder.qty    = order.qty;
    brokerOrder.type   = order.type;

    result = broker('placeOrder', 'alpaca', engine.profile, brokerOrder, marketPrice);
    result.ateScore        = order.score;
    result.ateStrategyName = order.strategyName;
end
