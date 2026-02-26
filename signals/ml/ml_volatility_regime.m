function signal = ml_volatility_regime(indicators, ~, symbol)
% ML_VOLATILITY_REGIME ML-based volatility regime signal
%
% Description:
%   Uses a pre-computed regime label from a clustering model.
%   regime 1 = low vol (buy), regime 3 = high vol (sell),
%   regime 2 = normal (neutral). Also uses regime confidence.
%
% Inputs:
%   indicators - struct with .mlVolRegime (1,2,3), .mlVolRegimeConf (0-1)
%   ~          - prevIndicators (unused)
%   symbol     - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct
%
% Example:
%   s = ml_volatility_regime(ind, [], 'AAPL');

    signal = makeSignal('ml_volatility_regime', symbol);

    regime = indicators.mlVolRegime;
    conf   = indicators.mlVolRegimeConf;

    if regime == 1
        signal.direction  = 'buy';
        signal.strength   = min(1.0, conf);
        signal.confidence = 0.5 + conf * 0.2;
    elseif regime == 3
        signal.direction  = 'sell';
        signal.strength   = min(1.0, conf);
        signal.confidence = 0.5 + conf * 0.2;
    else
        signal.direction  = 'neutral';
        signal.strength   = 0;
        signal.confidence = 0.5;
    end

    signal.details.mlVolRegime = regime;
    signal.details.mlVolRegimeConf = conf;
end
