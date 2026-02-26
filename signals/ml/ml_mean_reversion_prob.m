function signal = ml_mean_reversion_prob(indicators, ~, symbol)
% ML_MEAN_REVERSION_PROB ML mean reversion probability signal
%
% Description:
%   Uses a pre-computed probability of mean reversion occurring.
%   High reversion prob (>0.7) combined with current deviation
%   direction determines buy/sell.
%
% Inputs:
%   indicators - struct with .mlReversionProb (0-1), .priceDeviation
%                (negative = below mean, positive = above mean)
%   ~          - prevIndicators (unused)
%   symbol     - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = ml_mean_reversion_prob(ind, [], 'AAPL');

    signal = makeSignal('ml_mean_reversion_prob', symbol);

    revProb = indicators.mlReversionProb;
    dev     = indicators.priceDeviation;

    if revProb > 0.7 && dev < 0
        signal.direction  = 'buy';
        signal.strength   = min(1.0, revProb * abs(dev) / 5);
        signal.confidence = 0.5 + revProb * 0.2;
    elseif revProb > 0.7 && dev > 0
        signal.direction  = 'sell';
        signal.strength   = min(1.0, revProb * abs(dev) / 5);
        signal.confidence = 0.5 + revProb * 0.2;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.mlReversionProb = revProb;
    signal.details.priceDeviation = dev;
end
