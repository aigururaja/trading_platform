function signal = macro_interest_rate(indicators, ~, symbol)
% MACRO_INTEREST_RATE Interest rate environment signal
%
% Description:
%   Rising rates (rateChange > 0.25) = bearish for equities (sell).
%   Falling rates (rateChange < -0.25) = bullish (buy).
%   Uses change in 10Y Treasury yield.
%
% Inputs:
%   indicators - struct with .rateChange (change in yield, percentage points)
%   ~          - prevIndicators (unused)
%   symbol     - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = macro_interest_rate(ind, [], 'AAPL');

    signal = makeSignal('macro_interest_rate', symbol);

    rateChg = indicators.rateChange;

    if rateChg < -0.25
        signal.direction  = 'buy';
        signal.strength   = min(1.0, abs(rateChg) / 1.0);
        signal.confidence = 0.55;
    elseif rateChg > 0.25
        signal.direction  = 'sell';
        signal.strength   = min(1.0, rateChg / 1.0);
        signal.confidence = 0.55;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.rateChange = rateChg;
end
