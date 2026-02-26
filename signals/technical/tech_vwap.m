function signal = tech_vwap(indicators, ~, symbol)
% TECH_VWAP VWAP cross signal
%
% Description:
%   Price above VWAP = bullish (buy), below VWAP = bearish (sell).
%   Strength proportional to distance from VWAP.
%
% Inputs:
%   indicators - struct with .vwap, .sma20 (price proxy)
%   ~          - prevIndicators (unused)
%   symbol     - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = tech_vwap(ind, [], 'AAPL');

    signal = makeSignal('tech_vwap', symbol);

    vwap = indicators.vwap;
    if isfield(indicators, 'close')
        price = indicators.close;
    else
        price = indicators.sma20;
    end

    if vwap <= 0, vwap = 1; end
    pctDiff = (price - vwap) / vwap * 100;

    if pctDiff > 0
        signal.direction  = 'buy';
        signal.strength   = min(1.0, pctDiff / 2.0);
        signal.confidence = 0.6;
    elseif pctDiff < 0
        signal.direction  = 'sell';
        signal.strength   = min(1.0, abs(pctDiff) / 2.0);
        signal.confidence = 0.6;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.vwap = vwap;
    signal.details.price = price;
    signal.details.pctDiff = pctDiff;
end
