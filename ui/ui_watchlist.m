function result = ui_watchlist(action, varargin)
% UI_WATCHLIST Manage the watchlist panel data
%
% Description:
%   Creates and manages a watchlist of symbols with last price,
%   change, and volume data. Supports add, remove, update, and list.
%
% Inputs:
%   action   - char, one of: 'create', 'add', 'remove', 'update', 'list', 'getSelected'
%   varargin - action-specific arguments (see below)
%
%   'create':
%     arg1 - cell array of initial symbols (default {})
%   'add':
%     arg1 - watchlist struct
%     arg2 - char, symbol to add
%   'remove':
%     arg1 - watchlist struct
%     arg2 - char, symbol to remove
%   'update':
%     arg1 - watchlist struct
%     arg2 - char, symbol
%     arg3 - struct with .price, .change, .changePct, .volume
%   'list':
%     arg1 - watchlist struct
%   'getSelected':
%     arg1 - watchlist struct
%
% Outputs:
%   result - watchlist struct or cell array (for 'list')
%
% Example:
%   wl = ui_watchlist('create', {'AAPL', 'MSFT'});
%   wl = ui_watchlist('add', wl, 'GOOGL');

    switch lower(action)
        case 'create'
            symbols = {};
            if nargin >= 2, symbols = varargin{1}; end

            result.symbols  = {};
            result.data     = struct('symbol', {}, 'price', {}, ...
                'change', {}, 'changePct', {}, 'volume', {});
            result.selected = '';
            result.maxSymbols = 20;

            % Add initial symbols
            for i = 1:numel(symbols)
                result = ui_watchlist('add', result, symbols{i});
            end

        case 'add'
            wl     = varargin{1};
            symbol = upper(varargin{2});

            % Check duplicate
            for i = 1:numel(wl.symbols)
                if strcmp(wl.symbols{i}, symbol)
                    result = wl;
                    return;
                end
            end

            % Check max
            if numel(wl.symbols) >= wl.maxSymbols
                error('ui_watchlist:maxReached', ...
                    'Watchlist full (max %d symbols)', wl.maxSymbols);
            end

            wl.symbols{end+1} = symbol;
            newEntry = struct('symbol', symbol, 'price', 0, ...
                'change', 0, 'changePct', 0, 'volume', 0);
            if isempty(wl.data)
                wl.data = newEntry;
            else
                wl.data(end+1) = newEntry;
            end

            % Auto-select first symbol
            if isempty(wl.selected)
                wl.selected = symbol;
            end
            result = wl;

        case 'remove'
            wl     = varargin{1};
            symbol = upper(varargin{2});

            idx = 0;
            for i = 1:numel(wl.symbols)
                if strcmp(wl.symbols{i}, symbol)
                    idx = i;
                    break;
                end
            end

            if idx > 0
                wl.symbols(idx) = [];
                wl.data(idx)    = [];
                if strcmp(wl.selected, symbol)
                    if ~isempty(wl.symbols)
                        wl.selected = wl.symbols{1};
                    else
                        wl.selected = '';
                    end
                end
            end
            result = wl;

        case 'update'
            wl     = varargin{1};
            symbol = upper(varargin{2});
            quote  = varargin{3};

            for i = 1:numel(wl.data)
                if strcmp(wl.data(i).symbol, symbol)
                    if isfield(quote, 'price'),     wl.data(i).price = quote.price; end
                    if isfield(quote, 'change'),    wl.data(i).change = quote.change; end
                    if isfield(quote, 'changePct'), wl.data(i).changePct = quote.changePct; end
                    if isfield(quote, 'volume'),    wl.data(i).volume = quote.volume; end
                    break;
                end
            end
            result = wl;

        case 'list'
            wl = varargin{1};
            result = wl.symbols;

        case 'getselected'
            wl = varargin{1};
            result = wl.selected;

        otherwise
            error('ui_watchlist:unknownAction', 'Unknown action: %s', action);
    end
end
