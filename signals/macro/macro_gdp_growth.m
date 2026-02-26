function signal = macro_gdp_growth(indicators, ~, symbol)
% MACRO_GDP_GROWTH GDP growth signal
%
% Description:
%   Strong GDP growth (> 3%) = bullish (buy).
%   Negative GDP (< 0%) = recession risk (sell).
%   Uses gdpGrowth (annualized quarterly percentage).
%
% Inputs:
%   indicators - struct with .gdpGrowth (percentage)
%   ~          - prevIndicators (unused)
%   symbol     - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = macro_gdp_growth(ind, [], 'AAPL');

    signal = makeSignal('macro_gdp_growth', symbol);

    gdp = indicators.gdpGrowth;

    if gdp > 3.0
        signal.direction  = 'buy';
        signal.strength   = min(1.0, gdp / 6.0);
        signal.confidence = 0.6;
    elseif gdp < 0
        signal.direction  = 'sell';
        signal.strength   = min(1.0, abs(gdp) / 4.0);
        signal.confidence = 0.6;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.gdpGrowth = gdp;
end
