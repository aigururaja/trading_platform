function signal = macro_inflation(indicators, ~, symbol)
% MACRO_INFLATION Inflation environment signal
%
% Description:
%   High inflation (CPI > 4%) = bearish (sell), erodes purchasing power.
%   Low/moderate inflation (CPI < 2%) = goldilocks (buy).
%   Uses cpiYoY (year-over-year CPI percentage).
%
% Inputs:
%   indicators - struct with .cpiYoY (percentage, e.g. 3.5 = 3.5%)
%   ~          - prevIndicators (unused)
%   symbol     - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = macro_inflation(ind, [], 'AAPL');

    signal = makeSignal('macro_inflation', symbol);

    cpi = indicators.cpiYoY;

    if cpi < 2.0
        signal.direction  = 'buy';
        signal.strength   = min(1.0, (2.0 - cpi) / 2.0);
        signal.confidence = 0.55;
    elseif cpi > 4.0
        signal.direction  = 'sell';
        signal.strength   = min(1.0, (cpi - 4.0) / 4.0);
        signal.confidence = 0.55;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.cpiYoY = cpi;
end
