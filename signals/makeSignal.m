function signal = makeSignal(name, symbol)
% MAKESIGNAL Create a standardized signal struct with default values
%
% Inputs:
%   name   - char, signal module name (e.g. 'tech_rsi')
%   symbol - char, ticker symbol (e.g. 'AAPL')
%
% Outputs:
%   signal - struct with fields: name, symbol, direction, strength,
%            confidence, timestamp, details

    signal.name       = name;
    signal.symbol     = symbol;
    signal.direction  = 'neutral';
    signal.strength   = 0;
    signal.confidence = 0.5;
    signal.timestamp  = datestr(now, 'yyyy-mm-dd HH:MM:SS');
    signal.details    = struct();
end
