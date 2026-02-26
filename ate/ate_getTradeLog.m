function log = ate_getTradeLog(engine, options)
% ATE_GETTRADELOG Retrieve and optionally filter the ATE trade log
%
% Description:
%   Returns the engine's trade log, optionally filtered by symbol
%   or direction.
%
% Inputs:
%   engine  - struct, ATE instance
%   options - struct (optional) with fields:
%     .symbol    - char, filter by symbol (default '')
%     .direction - char, filter by direction 'buy'/'sell' (default '')
%
% Outputs:
%   log - cell array of trade log entries
%
% Example:
%   log = ate_getTradeLog(engine, struct('symbol', 'AAPL'));

    if nargin < 2, options = struct(); end
    if ~isfield(options, 'symbol'),    options.symbol = ''; end
    if ~isfield(options, 'direction'), options.direction = ''; end

    log = {};
    for i = 1:numel(engine.tradeLog)
        entry = engine.tradeLog{i};
        if ~isempty(options.symbol) && ~strcmp(entry.symbol, options.symbol)
            continue;
        end
        if ~isempty(options.direction) && ~strcmp(entry.direction, options.direction)
            continue;
        end
        log{end+1} = entry; %#ok<AGROW>
    end
end
