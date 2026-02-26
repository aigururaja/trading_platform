function signal = tech_atr(indicators, ~, symbol)
% TECH_ATR ATR volatility signal
%
% Description:
%   High ATR relative to price = high volatility (caution/reduce).
%   Low ATR = low volatility (opportunity). ATR > 2% of price = sell,
%   ATR < 1% = buy (low vol environment favorable).
%
% Inputs:
%   indicators - struct with .atr14, .sma20 (price proxy)
%   ~          - prevIndicators (unused)
%   symbol     - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = tech_atr(ind, [], 'AAPL');

    signal = makeSignal('tech_atr', symbol);

    atr = indicators.atr14;
    price = indicators.sma20;
    if price <= 0, price = 1; end
    atrPct = atr / price * 100;

    if atrPct < 1.0
        signal.direction  = 'buy';
        signal.strength   = min(1.0, (1.0 - atrPct));
        signal.confidence = 0.55;
    elseif atrPct > 2.0
        signal.direction  = 'sell';
        signal.strength   = min(1.0, (atrPct - 2.0) / 2.0);
        signal.confidence = 0.55;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.atr14 = atr;
    signal.details.atrPct = atrPct;
end
