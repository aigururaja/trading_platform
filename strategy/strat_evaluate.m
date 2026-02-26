function recommendation = strat_evaluate(strat, indicators, prevIndicators, symbol)
% STRAT_EVALUATE Evaluate a strategy against current market data
%
% Description:
%   Runs each signal module defined in the strategy, then combines
%   the results using the strategy's weights.
%
% Inputs:
%   strat          - struct from strat_createStrategy
%   indicators     - struct, current indicator/fundamental/macro values
%   prevIndicators - struct, previous values (can be [])
%   symbol         - char, ticker symbol
%
% Outputs:
%   recommendation - struct from strat_combineSignals, plus
%                    .strategyName and .signals fields
%
% Example:
%   rec = strat_evaluate(myStrat, ind, prevInd, 'AAPL');

    n = numel(strat.signalNames);
    signals = [];

    for i = 1:n
        sig = sf_dispatch(strat.signalNames{i}, indicators, prevIndicators, symbol);
        if isempty(signals)
            signals = sig;
        else
            signals(end+1) = sig; %#ok<AGROW>
        end
    end

    recommendation = strat_combineSignals(signals, strat.weights);
    recommendation.strategyName = strat.name;
    recommendation.symbol       = symbol;
    recommendation.signals      = signals;
    recommendation.timestamp    = datestr(now, 'yyyy-mm-dd HH:MM:SS');
end
