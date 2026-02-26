function signal = tech_obv(indicators, prevIndicators, symbol)
% TECH_OBV On-Balance Volume signal
%
% Description:
%   Rising OBV with rising price = bullish confirmation (buy).
%   Falling OBV with falling price = bearish confirmation (sell).
%
% Inputs:
%   indicators     - struct with .obv, .sma20 (price proxy)
%   prevIndicators - struct with .obv, .sma20
%   symbol         - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = tech_obv(ind, prevInd, 'AAPL');

    signal = makeSignal('tech_obv', symbol);

    obvCur  = indicators.obv;
    obvPrev = prevIndicators.obv;
    obvDelta = obvCur - obvPrev;

    priceCur  = indicators.sma20;
    pricePrev = prevIndicators.sma20;
    priceDelta = priceCur - pricePrev;

    if obvDelta > 0 && priceDelta > 0
        signal.direction  = 'buy';
        signal.strength   = min(1.0, abs(obvDelta) / (abs(obvPrev) + 1) * 10);
        signal.confidence = 0.6;
    elseif obvDelta < 0 && priceDelta < 0
        signal.direction  = 'sell';
        signal.strength   = min(1.0, abs(obvDelta) / (abs(obvPrev) + 1) * 10);
        signal.confidence = 0.6;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.4;
    end

    signal.details.obv = obvCur;
    signal.details.obvDelta = obvDelta;
end
