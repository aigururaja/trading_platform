function signal = stat_zscore(indicators, ~, symbol)
% STAT_ZSCORE Z-score based signal
%
% Description:
%   Computes z-score of current price relative to a distribution
%   described by mean (sma50) and stdDev. Z < -2 = buy (extreme
%   oversold), Z > 2 = sell (extreme overbought).
%
% Inputs:
%   indicators - struct with .sma20 (price), .sma50 (mean), .stdDev
%   ~          - prevIndicators (unused)
%   symbol     - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = stat_zscore(ind, [], 'AAPL');

    signal = makeSignal('stat_zscore', symbol);

    price  = indicators.sma20;
    mu     = indicators.sma50;
    sigma  = indicators.stdDev;
    if sigma <= 0, sigma = 1; end

    z = (price - mu) / sigma;

    if z < -2.0
        signal.direction  = 'buy';
        signal.strength   = min(1.0, abs(z) / 4.0);
        signal.confidence = 0.65;
    elseif z > 2.0
        signal.direction  = 'sell';
        signal.strength   = min(1.0, z / 4.0);
        signal.confidence = 0.65;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.zscore = z;
    signal.details.price = price;
    signal.details.mean = mu;
    signal.details.stdDev = sigma;
end
