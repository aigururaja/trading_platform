function signal = stat_correlation(indicators, ~, symbol)
% STAT_CORRELATION Cross-asset correlation signal
%
% Description:
%   Measures correlation between asset and its benchmark.
%   High positive correlation (>0.8) with rising benchmark = buy.
%   High positive correlation with falling benchmark = sell.
%   Low/negative correlation = neutral (decoupled).
%
% Inputs:
%   indicators - struct with .correlation, .benchmarkReturn
%   ~          - prevIndicators (unused)
%   symbol     - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = stat_correlation(ind, [], 'AAPL');

    signal = makeSignal('stat_correlation', symbol);

    corr    = indicators.correlation;
    bkRet   = indicators.benchmarkReturn;

    if corr > 0.8 && bkRet > 0
        signal.direction  = 'buy';
        signal.strength   = min(1.0, corr * abs(bkRet) * 10);
        signal.confidence = 0.55;
    elseif corr > 0.8 && bkRet < 0
        signal.direction  = 'sell';
        signal.strength   = min(1.0, corr * abs(bkRet) * 10);
        signal.confidence = 0.55;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.4;
    end

    signal.details.correlation = corr;
    signal.details.benchmarkReturn = bkRet;
end
