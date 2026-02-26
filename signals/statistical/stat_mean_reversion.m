function signal = stat_mean_reversion(indicators, ~, symbol)
% STAT_MEAN_REVERSION Mean reversion signal
%
% Description:
%   Compares current price to its moving average (SMA50).
%   Price far below SMA50 = oversold (buy on reversion).
%   Price far above SMA50 = overbought (sell on reversion).
%   Threshold: > 3% deviation triggers signal.
%
% Inputs:
%   indicators - struct with .sma20 (price proxy), .sma50 (mean)
%   ~          - prevIndicators (unused)
%   symbol     - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = stat_mean_reversion(ind, [], 'AAPL');

    signal = makeSignal('stat_mean_reversion', symbol);

    price = indicators.sma20;
    mean  = indicators.sma50;
    if mean <= 0, mean = 1; end

    deviation = (price - mean) / mean * 100;

    if deviation < -3.0
        signal.direction  = 'buy';
        signal.strength   = min(1.0, abs(deviation) / 10.0);
        signal.confidence = 0.6;
    elseif deviation > 3.0
        signal.direction  = 'sell';
        signal.strength   = min(1.0, deviation / 10.0);
        signal.confidence = 0.6;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.deviation = deviation;
    signal.details.price = price;
    signal.details.mean = mean;
end
