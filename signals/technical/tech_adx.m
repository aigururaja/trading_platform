function signal = tech_adx(indicators, ~, symbol)
% TECH_ADX ADX trend strength signal
%
% Description:
%   ADX > 25 indicates a strong trend. Combined with MACD direction
%   to determine buy/sell.
%
% Inputs:
%   indicators - struct with .adx14, .macd
%   ~          - prevIndicators (unused)
%   symbol     - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = tech_adx(ind, [], 'AAPL');

    signal = makeSignal('tech_adx', symbol);

    adx = indicators.adx14;

    if adx > 25
        if isfield(indicators, 'macd') && indicators.macd > 0
            signal.direction = 'buy';
        elseif isfield(indicators, 'macd') && indicators.macd < 0
            signal.direction = 'sell';
        else
            signal.direction = 'neutral';
        end
        signal.strength   = min(1.0, (adx - 25) / 50);
        signal.confidence = 0.6;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.4;
    end

    signal.details.adx14 = adx;
end
