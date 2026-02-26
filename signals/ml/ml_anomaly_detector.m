function signal = ml_anomaly_detector(indicators, ~, symbol)
% ML_ANOMALY_DETECTOR ML anomaly detection signal
%
% Description:
%   Uses a pre-computed anomaly score. High anomaly score (>0.8)
%   suggests unusual market behavior — caution/sell.
%   Low score (<0.2) = normal behavior, favorable (buy).
%
% Inputs:
%   indicators - struct with .mlAnomalyScore (0-1)
%   ~          - prevIndicators (unused)
%   symbol     - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = ml_anomaly_detector(ind, [], 'AAPL');

    signal = makeSignal('ml_anomaly_detector', symbol);

    score = indicators.mlAnomalyScore;

    if score > 0.8
        signal.direction  = 'sell';
        signal.strength   = min(1.0, (score - 0.5) * 2);
        signal.confidence = 0.6;
    elseif score < 0.2
        signal.direction  = 'buy';
        signal.strength   = min(1.0, (0.5 - score) * 2);
        signal.confidence = 0.55;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.mlAnomalyScore = score;
end
