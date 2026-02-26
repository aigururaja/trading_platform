function signal = sf_dispatch(signalName, indicators, prevIndicators, symbol)
% SF_DISPATCH Signal factory dispatcher
%
% Description:
%   Routes a signal name to the correct tech_* module function.
%
% Inputs:
%   signalName     - char, one of the supported signal names
%   indicators     - struct, current indicator values
%   prevIndicators - struct, previous indicator values (can be [])
%   symbol         - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct from the dispatched module
%
% Example:
%   s = sf_dispatch('tech_rsi', ind, [], 'AAPL');

    switch signalName
        case 'tech_sma_cross'
            signal = tech_sma_cross(indicators, prevIndicators, symbol);
        case 'tech_rsi'
            signal = tech_rsi(indicators, prevIndicators, symbol);
        case 'tech_macd'
            signal = tech_macd(indicators, prevIndicators, symbol);
        case 'tech_bollinger'
            signal = tech_bollinger(indicators, prevIndicators, symbol);
        case 'tech_stochastic'
            signal = tech_stochastic(indicators, prevIndicators, symbol);
        case 'tech_adx'
            signal = tech_adx(indicators, prevIndicators, symbol);
        case 'tech_obv'
            signal = tech_obv(indicators, prevIndicators, symbol);
        case 'tech_mfi'
            signal = tech_mfi(indicators, prevIndicators, symbol);
        case 'tech_atr'
            signal = tech_atr(indicators, prevIndicators, symbol);
        case 'tech_vwap'
            signal = tech_vwap(indicators, prevIndicators, symbol);
        otherwise
            error('sf_dispatch:unknownSignal', ...
                  'Unknown signal name: %s', signalName);
    end
end
