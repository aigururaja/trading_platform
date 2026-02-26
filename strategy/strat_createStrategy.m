function strat = strat_createStrategy(name, signalNames, weights)
% STRAT_CREATESTRATEGY Create a named strategy definition
%
% Description:
%   Defines a strategy as a named collection of signal modules with
%   associated weights. Weights are normalized to sum to 1.
%
% Inputs:
%   name        - char, strategy name (e.g. 'momentum_combo')
%   signalNames - cell array of char, signal module names
%   weights     - numeric array, relative weights (auto-normalized)
%
% Outputs:
%   strat - struct with fields: name, signalNames, weights, created
%
% Example:
%   s = strat_createStrategy('my_strat', {'tech_rsi','tech_macd'}, [2,1]);

    if numel(signalNames) ~= numel(weights)
        error('strat_createStrategy:mismatch', ...
              'signalNames and weights must have same length');
    end

    wSum = sum(weights);
    if wSum <= 0
        error('strat_createStrategy:zeroWeights', ...
              'Weights must sum to a positive value');
    end

    strat.name        = name;
    strat.signalNames = signalNames;
    strat.weights     = weights / wSum;
    strat.created     = datestr(now, 'yyyy-mm-dd HH:MM:SS');
end
