function signal = fund_pe_ratio(fundamentals, ~, symbol)
% FUND_PE_RATIO Price-to-Earnings ratio signal
%
% Description:
%   Low PE (< sector avg * 0.7) = undervalued (buy).
%   High PE (> sector avg * 1.5) = overvalued (sell).
%   Uses peRatio and sectorPE fields.
%
% Inputs:
%   fundamentals - struct with .peRatio, .sectorPE
%   ~            - prevFundamentals (unused)
%   symbol       - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = fund_pe_ratio(fund, [], 'AAPL');

    signal = makeSignal('fund_pe_ratio', symbol);

    pe = fundamentals.peRatio;
    sectorPE = fundamentals.sectorPE;
    if sectorPE <= 0, sectorPE = 20; end

    peRatio_rel = pe / sectorPE;

    if pe > 0 && peRatio_rel < 0.7
        signal.direction  = 'buy';
        signal.strength   = min(1.0, (0.7 - peRatio_rel) / 0.7);
        signal.confidence = 0.6;
    elseif pe > 0 && peRatio_rel > 1.5
        signal.direction  = 'sell';
        signal.strength   = min(1.0, (peRatio_rel - 1.5) / 2.0);
        signal.confidence = 0.6;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.peRatio = pe;
    signal.details.sectorPE = sectorPE;
    signal.details.peRatio_rel = peRatio_rel;
end
