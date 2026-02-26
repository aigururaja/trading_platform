function signal = fund_earnings(fundamentals, ~, symbol)
% FUND_EARNINGS Earnings growth signal
%
% Description:
%   Positive EPS growth > 10% = bullish (buy).
%   Negative EPS growth < -10% = bearish (sell).
%   Uses epsGrowth (percentage year-over-year).
%
% Inputs:
%   fundamentals - struct with .epsGrowth (percentage, e.g. 15 = 15%)
%   ~            - prevFundamentals (unused)
%   symbol       - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = fund_earnings(fund, [], 'AAPL');

    signal = makeSignal('fund_earnings', symbol);

    epsGrowth = fundamentals.epsGrowth;

    if epsGrowth > 10
        signal.direction  = 'buy';
        signal.strength   = min(1.0, epsGrowth / 50);
        signal.confidence = 0.65;
    elseif epsGrowth < -10
        signal.direction  = 'sell';
        signal.strength   = min(1.0, abs(epsGrowth) / 50);
        signal.confidence = 0.65;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.epsGrowth = epsGrowth;
end
