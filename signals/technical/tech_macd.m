function signal = tech_macd(indicators, prevIndicators, symbol)
% TECH_MACD MACD histogram crossover signal
%
% Description:
%   Detects MACD histogram crossing zero: positive cross = buy,
%   negative cross = sell.
%
% Inputs:
%   indicators     - struct with .macd_hist
%   prevIndicators - struct with .macd_hist
%   symbol         - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = tech_macd(ind, prevInd, 'AAPL');

    signal = makeSignal('tech_macd', symbol);

    curHist  = indicators.macd_hist;
    prevHist = prevIndicators.macd_hist;

    if prevHist <= 0 && curHist > 0
        signal.direction  = 'buy';
        signal.strength   = min(1.0, abs(curHist) * 10);
        signal.confidence = 0.7;
        signal.details.crossType = 'bullish';
    elseif prevHist >= 0 && curHist < 0
        signal.direction  = 'sell';
        signal.strength   = min(1.0, abs(curHist) * 10);
        signal.confidence = 0.7;
        signal.details.crossType = 'bearish';
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
        signal.details.crossType = 'none';
    end

    signal.details.macd_hist = curHist;
end
