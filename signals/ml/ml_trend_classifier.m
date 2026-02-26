function signal = ml_trend_classifier(indicators, ~, symbol)
% ML_TREND_CLASSIFIER ML-based trend classification signal
%
% Description:
%   Uses a pre-computed trend probability from a classifier model.
%   probUp > 0.65 = buy, probUp < 0.35 = sell.
%   Strength proportional to distance from 0.5.
%
% Inputs:
%   indicators - struct with .mlTrendProb (0-1, probability of uptrend)
%   ~          - prevIndicators (unused)
%   symbol     - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = ml_trend_classifier(ind, [], 'AAPL');

    signal = makeSignal('ml_trend_classifier', symbol);

    prob = indicators.mlTrendProb;

    if prob > 0.65
        signal.direction  = 'buy';
        signal.strength   = min(1.0, (prob - 0.5) * 2);
        signal.confidence = min(0.8, 0.5 + prob * 0.3);
    elseif prob < 0.35
        signal.direction  = 'sell';
        signal.strength   = min(1.0, (0.5 - prob) * 2);
        signal.confidence = min(0.8, 0.5 + (1 - prob) * 0.3);
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.mlTrendProb = prob;
end
