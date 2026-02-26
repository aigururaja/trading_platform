function signal = fund_dividend(fundamentals, ~, symbol)
% FUND_DIVIDEND Dividend yield signal
%
% Description:
%   High dividend yield (> 4%) = income buy.
%   Very low yield (< 0.5%) with negative growth = sell.
%   Uses divYield (percentage) and divGrowth.
%
% Inputs:
%   fundamentals - struct with .divYield, .divGrowth
%   ~            - prevFundamentals (unused)
%   symbol       - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = fund_dividend(fund, [], 'AAPL');

    signal = makeSignal('fund_dividend', symbol);

    divYield  = fundamentals.divYield;
    divGrowth = fundamentals.divGrowth;

    if divYield > 4.0 && divGrowth >= 0
        signal.direction  = 'buy';
        signal.strength   = min(1.0, divYield / 8.0);
        signal.confidence = 0.6;
    elseif divYield < 0.5 && divGrowth < 0
        signal.direction  = 'sell';
        signal.strength   = min(1.0, abs(divGrowth) / 50);
        signal.confidence = 0.55;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.divYield = divYield;
    signal.details.divGrowth = divGrowth;
end
