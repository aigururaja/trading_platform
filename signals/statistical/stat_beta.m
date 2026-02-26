function signal = stat_beta(indicators, ~, symbol)
% STAT_BETA Market beta signal
%
% Description:
%   Beta > 1.5 = high beta (aggressive, buy in bull), sell in bear.
%   Beta < 0.5 = low beta (defensive). Combines beta with market
%   trend (marketReturn) to determine direction.
%
% Inputs:
%   indicators - struct with .beta, .marketReturn
%   ~          - prevIndicators (unused)
%   symbol     - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = stat_beta(ind, [], 'AAPL');

    signal = makeSignal('stat_beta', symbol);

    beta = indicators.beta;
    mktRet = indicators.marketReturn;

    if beta > 1.5 && mktRet > 0
        signal.direction  = 'buy';
        signal.strength   = min(1.0, (beta - 1.0) / 2.0);
        signal.confidence = 0.55;
    elseif beta > 1.5 && mktRet < 0
        signal.direction  = 'sell';
        signal.strength   = min(1.0, (beta - 1.0) / 2.0);
        signal.confidence = 0.55;
    elseif beta < 0.5
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.6;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.beta = beta;
    signal.details.marketReturn = mktRet;
end
