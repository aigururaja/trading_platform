function signal = tech_stochastic(indicators, prevIndicators, symbol)
% TECH_STOCHASTIC Stochastic %K/%D crossover signal
%
% Description:
%   %K crossing above %D in oversold zone = buy.
%   %K crossing below %D in overbought zone = sell.
%
% Inputs:
%   indicators     - struct with .stoch_k, .stoch_d
%   prevIndicators - struct with .stoch_k, .stoch_d
%   symbol         - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = tech_stochastic(ind, prevInd, 'AAPL');

    signal = makeSignal('tech_stochastic', symbol);

    k = indicators.stoch_k;
    d = indicators.stoch_d;
    pk = prevIndicators.stoch_k;
    pd = prevIndicators.stoch_d;

    if pk <= pd && k > d && k < 20
        signal.direction  = 'buy';
        signal.strength   = min(1.0, (20 - k) / 20);
        signal.confidence = 0.65;
    elseif pk >= pd && k < d && k > 80
        signal.direction  = 'sell';
        signal.strength   = min(1.0, (k - 80) / 20);
        signal.confidence = 0.65;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.stoch_k = k;
    signal.details.stoch_d = d;
end
