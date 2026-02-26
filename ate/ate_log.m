function ate_log(engine, eventType, symbol, message)
% ATE_LOG Log an ATE event to console
%
% Description:
%   Prints a formatted log message for ATE events.
%   Used for debugging and audit trail.
%
% Inputs:
%   engine    - struct, ATE instance (uses .name)
%   eventType - char, event type (e.g. 'TRADE', 'RISK_BLOCK', 'INFO')
%   symbol    - char, ticker symbol
%   message   - char, descriptive message
%
% Example:
%   ate_log(engine, 'TRADE', 'AAPL', 'Buy 100 shares');

    fprintf('[ATE:%s] [%s] %s - %s\n', engine.name, eventType, symbol, message);
end
