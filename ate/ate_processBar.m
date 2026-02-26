function [engine, orders] = ate_processBar(engine, indicators, prevIndicators, symbol)
% ATE_PROCESSBAR Process one bar of data through the ATE pipeline
%
% Description:
%   Core ATE loop: evaluates all strategies against current indicators,
%   picks the best recommendation, applies risk checks, and generates
%   an order if conditions are met.
%
% Inputs:
%   engine         - struct, ATE instance
%   indicators     - struct, current bar indicator values
%   prevIndicators - struct, previous bar values (can be [])
%   symbol         - char, ticker symbol
%
% Outputs:
%   engine - updated ATE instance (barCount, tradeLog, lastTradeBar)
%   orders - cell array of order structs (usually 0 or 1 orders)
%
% Example:
%   [eng, ords] = ate_processBar(eng, ind, prevInd, 'AAPL');

    orders = {};
    engine.barCount = engine.barCount + 1;

    if ~strcmp(engine.state, 'running')
        return;
    end

    if isempty(engine.strategies)
        return;
    end

    % Evaluate all strategies
    bestRec = [];
    bestScore = 0;

    for i = 1:numel(engine.strategies)
        strat = engine.strategies{i};
        try
            rec = strat_evaluate(strat, indicators, prevIndicators, symbol);
            if abs(rec.score) > abs(bestScore)
                bestScore = rec.score;
                bestRec = rec;
            end
        catch
            % Skip failed strategy evaluations
        end
    end

    if isempty(bestRec)
        return;
    end

    % Check minimum score threshold
    if abs(bestRec.score) < engine.options.minScore
        return;
    end

    % Check cooldown
    if isfield(engine.lastTradeBar, symbol)
        barsSinceLast = engine.barCount - engine.lastTradeBar.(symbol);
        if barsSinceLast < engine.options.cooldownBars
            return;
        end
    end

    % Generate order
    order = ate_generateOrder(bestRec, engine.options.defaultQty);

    % Risk check
    [passed, violation] = ate_riskCheck(engine, order);
    if ~passed
        ate_log(engine, 'RISK_BLOCK', symbol, sprintf('Blocked: %s', violation));
        return;
    end

    % Record trade
    orders{end+1} = order;
    engine.lastTradeBar.(symbol) = engine.barCount;

    logEntry.bar       = engine.barCount;
    logEntry.symbol    = symbol;
    logEntry.direction = order.side;
    logEntry.qty       = order.qty;
    logEntry.score     = bestRec.score;
    logEntry.strategy  = bestRec.strategyName;
    logEntry.timestamp = datestr(now, 'yyyy-mm-dd HH:MM:SS');
    engine.tradeLog{end+1} = logEntry;
end
