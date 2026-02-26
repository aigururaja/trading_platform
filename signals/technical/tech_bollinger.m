function signal = tech_bollinger(indicators, ~, symbol)
% TECH_BOLLINGER Bollinger Band breakout/mean reversion signal
%
% Description:
%   Price below lower band = oversold (buy), above upper band =
%   overbought (sell). Uses close relative to bands.
%
% Inputs:
%   indicators - struct with .bb_upper, .bb_lower, .bb_middle and
%                a .close field (or uses bb_middle as proxy)
%   ~          - prevIndicators (unused)
%   symbol     - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = tech_bollinger(ind, [], 'AAPL');

    signal = makeSignal('tech_bollinger', symbol);

    upper  = indicators.bb_upper;
    lower  = indicators.bb_lower;
    middle = indicators.bb_middle;
    % Use sma20 as close proxy if no close field
    if isfield(indicators, 'close')
        price = indicators.close;
    else
        price = indicators.sma20;
    end

    bandWidth = upper - lower;
    if bandWidth <= 0, bandWidth = 1; end

    if price <= lower
        signal.direction  = 'buy';
        signal.strength   = min(1.0, (lower - price) / bandWidth * 2);
        signal.confidence = 0.65;
    elseif price >= upper
        signal.direction  = 'sell';
        signal.strength   = min(1.0, (price - upper) / bandWidth * 2);
        signal.confidence = 0.65;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.bb_upper = upper;
    signal.details.bb_lower = lower;
    signal.details.price = price;
end
