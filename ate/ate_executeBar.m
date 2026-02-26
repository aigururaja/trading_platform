function [engine, results] = ate_executeBar(engine, indicators, prevIndicators, symbol, marketPrice)
% ATE_EXECUTEBAR Full ATE pipeline: process bar + route orders
%
% Description:
%   Combines ate_processBar and ate_routeOrder into a single call.
%   Processes indicators through strategies, generates orders,
%   and routes them to the broker for execution.
%
% Inputs:
%   engine         - struct, ATE instance
%   indicators     - struct, current bar indicator values
%   prevIndicators - struct, previous bar values (can be [])
%   symbol         - char, ticker symbol
%   marketPrice    - double, current market price
%
% Outputs:
%   engine  - updated ATE instance
%   results - cell array of broker execution results
%
% Example:
%   [eng, res] = ate_executeBar(eng, ind, prevInd, 'AAPL', 185.50);

    results = {};

    [engine, orders] = ate_processBar(engine, indicators, prevIndicators, symbol);

    for i = 1:numel(orders)
        try
            result = ate_routeOrder(engine, orders{i}, marketPrice);
            results{end+1} = result; %#ok<AGROW>
            ate_log(engine, 'EXECUTED', symbol, ...
                sprintf('%s %d @ %.2f (%s)', ...
                orders{i}.side, orders{i}.qty, marketPrice, result.status));
        catch ME
            ate_log(engine, 'ROUTE_ERROR', symbol, ME.message);
        end
    end
end
