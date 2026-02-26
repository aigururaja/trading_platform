function signal = fund_book_value(fundamentals, ~, symbol)
% FUND_BOOK_VALUE Price-to-Book ratio signal
%
% Description:
%   Low P/B (< 1.0) = potentially undervalued (buy).
%   High P/B (> 5.0) = potentially overvalued (sell).
%   Uses pbRatio field.
%
% Inputs:
%   fundamentals - struct with .pbRatio
%   ~            - prevFundamentals (unused)
%   symbol       - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = fund_book_value(fund, [], 'AAPL');

    signal = makeSignal('fund_book_value', symbol);

    pb = fundamentals.pbRatio;

    if pb > 0 && pb < 1.0
        signal.direction  = 'buy';
        signal.strength   = min(1.0, (1.0 - pb));
        signal.confidence = 0.6;
    elseif pb > 5.0
        signal.direction  = 'sell';
        signal.strength   = min(1.0, (pb - 5.0) / 10.0);
        signal.confidence = 0.55;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.pbRatio = pb;
end
