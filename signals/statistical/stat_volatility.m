function signal = stat_volatility(indicators, ~, symbol)
% STAT_VOLATILITY Historical volatility signal
%
% Description:
%   Compares current realized volatility to historical average.
%   Low vol (volRatio < 0.7) = favorable environment (buy).
%   High vol (volRatio > 1.5) = risky environment (sell/reduce).
%   volRatio = currentVol / avgVol.
%
% Inputs:
%   indicators - struct with .currentVol, .avgVol
%   ~          - prevIndicators (unused)
%   symbol     - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = stat_volatility(ind, [], 'AAPL');

    signal = makeSignal('stat_volatility', symbol);

    curVol = indicators.currentVol;
    avgVol = indicators.avgVol;
    if avgVol <= 0, avgVol = 1; end

    volRatio = curVol / avgVol;

    if volRatio < 0.7
        signal.direction  = 'buy';
        signal.strength   = min(1.0, (0.7 - volRatio) / 0.7);
        signal.confidence = 0.55;
    elseif volRatio > 1.5
        signal.direction  = 'sell';
        signal.strength   = min(1.0, (volRatio - 1.5) / 2.0);
        signal.confidence = 0.55;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.currentVol = curVol;
    signal.details.avgVol = avgVol;
    signal.details.volRatio = volRatio;
end
