function signal = macro_unemployment(indicators, ~, symbol)
% MACRO_UNEMPLOYMENT Unemployment rate signal
%
% Description:
%   Low unemployment (< 4%) = strong economy (buy).
%   High unemployment (> 7%) = weak economy (sell).
%   Uses unemploymentRate (percentage).
%
% Inputs:
%   indicators - struct with .unemploymentRate (percentage)
%   ~          - prevIndicators (unused)
%   symbol     - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = macro_unemployment(ind, [], 'AAPL');

    signal = makeSignal('macro_unemployment', symbol);

    unemp = indicators.unemploymentRate;

    if unemp < 4.0
        signal.direction  = 'buy';
        signal.strength   = min(1.0, (4.0 - unemp) / 4.0);
        signal.confidence = 0.55;
    elseif unemp > 7.0
        signal.direction  = 'sell';
        signal.strength   = min(1.0, (unemp - 7.0) / 5.0);
        signal.confidence = 0.55;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.unemploymentRate = unemp;
end
