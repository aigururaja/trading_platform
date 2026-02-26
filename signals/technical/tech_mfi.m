function signal = tech_mfi(indicators, ~, symbol)
% TECH_MFI Money Flow Index signal
%
% Description:
%   MFI < 20 = oversold (buy), MFI > 80 = overbought (sell).
%   Similar to RSI but volume-weighted.
%
% Inputs:
%   indicators - struct with .mfi14
%   ~          - prevIndicators (unused)
%   symbol     - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = tech_mfi(ind, [], 'AAPL');

    signal = makeSignal('tech_mfi', symbol);
    mfi = indicators.mfi14;

    if mfi < 20
        signal.direction  = 'buy';
        signal.strength   = min(1.0, (20 - mfi) / 20);
        signal.confidence = 0.65;
    elseif mfi > 80
        signal.direction  = 'sell';
        signal.strength   = min(1.0, (mfi - 80) / 20);
        signal.confidence = 0.65;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.mfi14 = mfi;
end
