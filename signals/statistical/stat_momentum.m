function signal = stat_momentum(indicators, prevIndicators, symbol)
% STAT_MOMENTUM Price momentum (Rate of Change) signal
%
% Description:
%   Measures price momentum as percentage change over a lookback period.
%   Positive momentum > threshold = buy, negative momentum = sell.
%   Uses sma20 as price proxy and computes ROC.
%
% Inputs:
%   indicators     - struct with .sma20 (current price proxy)
%   prevIndicators - struct with .sma20 (previous price proxy)
%   symbol         - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = stat_momentum(ind, prevInd, 'AAPL');

    signal = makeSignal('stat_momentum', symbol);

    priceCur  = indicators.sma20;
    pricePrev = prevIndicators.sma20;
    if pricePrev <= 0, pricePrev = 1; end

    roc = (priceCur - pricePrev) / pricePrev * 100;

    if roc > 1.0
        signal.direction  = 'buy';
        signal.strength   = min(1.0, roc / 5.0);
        signal.confidence = 0.6;
    elseif roc < -1.0
        signal.direction  = 'sell';
        signal.strength   = min(1.0, abs(roc) / 5.0);
        signal.confidence = 0.6;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.roc = roc;
    signal.details.priceCur = priceCur;
    signal.details.pricePrev = pricePrev;
end
