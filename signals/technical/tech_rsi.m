function signal = tech_rsi(indicators, ~, symbol)
% TECH_RSI RSI oversold/overbought signal
%
% Description:
%   RSI < 30 = oversold (buy), RSI > 70 = overbought (sell).
%   Strength proportional to distance from threshold.
%
% Inputs:
%   indicators - struct with .rsi14
%   ~          - prevIndicators (unused)
%   symbol     - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = tech_rsi(ind, [], 'AAPL');

    signal = makeSignal('tech_rsi', symbol);
    rsi = indicators.rsi14;

    if rsi < 30
        signal.direction  = 'buy';
        signal.strength   = min(1.0, (30 - rsi) / 30);
        signal.confidence = 0.7;
    elseif rsi > 70
        signal.direction  = 'sell';
        signal.strength   = min(1.0, (rsi - 70) / 30);
        signal.confidence = 0.7;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.rsi14 = rsi;
end
