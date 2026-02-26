function signal = ml_sentiment(indicators, ~, symbol)
% ML_SENTIMENT ML-based sentiment analysis signal
%
% Description:
%   Uses a pre-computed sentiment score from NLP analysis.
%   sentimentScore > 0.3 = bullish (buy), < -0.3 = bearish (sell).
%   Score range: -1 to +1.
%
% Inputs:
%   indicators - struct with .mlSentiment (-1 to 1)
%   ~          - prevIndicators (unused)
%   symbol     - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = ml_sentiment(ind, [], 'AAPL');

    signal = makeSignal('ml_sentiment', symbol);

    sent = indicators.mlSentiment;

    if sent > 0.3
        signal.direction  = 'buy';
        signal.strength   = min(1.0, sent);
        signal.confidence = 0.55;
    elseif sent < -0.3
        signal.direction  = 'sell';
        signal.strength   = min(1.0, abs(sent));
        signal.confidence = 0.55;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.mlSentiment = sent;
end
