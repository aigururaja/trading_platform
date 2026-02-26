function signal = tech_sma_cross(indicators, prevIndicators, symbol)
% TECH_SMA_CROSS SMA golden/death cross signal
%
% Description:
%   Detects golden cross (SMA20 crosses above SMA50 = buy) and
%   death cross (SMA20 crosses below SMA50 = sell).
%
% Inputs:
%   indicators     - struct with .sma20, .sma50 (current bar)
%   prevIndicators - struct with .sma20, .sma50 (previous bar)
%   symbol         - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = tech_sma_cross(ind, prevInd, 'AAPL');

    signal = makeSignal('tech_sma_cross', symbol);

    cur20  = indicators.sma20;
    cur50  = indicators.sma50;
    prev20 = prevIndicators.sma20;
    prev50 = prevIndicators.sma50;

    if prev20 <= prev50 && cur20 > cur50
        % Golden cross
        signal.direction  = 'buy';
        signal.strength   = min(1.0, abs(cur20 - cur50) / cur50 * 100);
        signal.confidence = 0.75;
        signal.details.crossType = 'golden';
    elseif prev20 >= prev50 && cur20 < cur50
        % Death cross
        signal.direction  = 'sell';
        signal.strength   = min(1.0, abs(cur50 - cur20) / cur50 * 100);
        signal.confidence = 0.75;
        signal.details.crossType = 'death';
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
        signal.details.crossType = 'none';
    end

    signal.details.sma20 = cur20;
    signal.details.sma50 = cur50;
end
