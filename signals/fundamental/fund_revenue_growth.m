function signal = fund_revenue_growth(fundamentals, ~, symbol)
% FUND_REVENUE_GROWTH Revenue growth signal
%
% Description:
%   Strong revenue growth (> 15%) = bullish (buy).
%   Revenue decline (< -5%) = bearish (sell).
%   Uses revenueGrowth (percentage YoY).
%
% Inputs:
%   fundamentals - struct with .revenueGrowth (percentage)
%   ~            - prevFundamentals (unused)
%   symbol       - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = fund_revenue_growth(fund, [], 'AAPL');

    signal = makeSignal('fund_revenue_growth', symbol);

    revGrowth = fundamentals.revenueGrowth;

    if revGrowth > 15
        signal.direction  = 'buy';
        signal.strength   = min(1.0, revGrowth / 50);
        signal.confidence = 0.6;
    elseif revGrowth < -5
        signal.direction  = 'sell';
        signal.strength   = min(1.0, abs(revGrowth) / 30);
        signal.confidence = 0.6;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.revenueGrowth = revGrowth;
end
