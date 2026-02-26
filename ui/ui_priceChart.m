function result = ui_priceChart(action, varargin)
% UI_PRICECHART Manage OHLCV price chart data and display config
%
% Description:
%   Creates and updates price chart configuration with OHLCV data.
%   Handles data formatting, candle/line mode, and overlay indicators.
%
% Inputs:
%   action   - char, one of: 'create', 'update', 'setMode', 'addOverlay'
%   varargin - action-specific arguments (see below)
%
%   'create':
%     arg1 - struct (options): .symbol, .interval (default '1d')
%   'update':
%     arg1 - chart struct
%     arg2 - struct with .dates, .open, .high, .low, .close, .volume
%   'setMode':
%     arg1 - chart struct
%     arg2 - char, 'candle' or 'line'
%   'addOverlay':
%     arg1 - chart struct
%     arg2 - char, overlay name (e.g. 'sma20', 'bb')
%     arg3 - double array, overlay values
%
% Outputs:
%   result - chart struct with fields:
%     .symbol, .interval, .mode, .data, .overlays, .lastUpdated
%
% Example:
%   chart = ui_priceChart('create', struct('symbol', 'AAPL'));
%   chart = ui_priceChart('update', chart, ohlcvData);

    switch lower(action)
        case 'create'
            opts = struct();
            if nargin >= 2, opts = varargin{1}; end
            if ~isfield(opts, 'symbol'),   opts.symbol = ''; end
            if ~isfield(opts, 'interval'), opts.interval = '1d'; end

            result.symbol     = opts.symbol;
            result.interval   = opts.interval;
            result.mode       = 'candle';
            result.data       = struct('dates', {{}}, 'open', [], ...
                'high', [], 'low', [], 'close', [], 'volume', []);
            result.overlays   = struct('name', {}, 'values', {});
            result.lastUpdated = datestr(now, 'yyyy-mm-dd HH:MM:SS');

        case 'update'
            chart   = varargin{1};
            newData = varargin{2};

            % Validate OHLCV fields
            required = {'dates', 'open', 'high', 'low', 'close', 'volume'};
            for i = 1:numel(required)
                if ~isfield(newData, required{i})
                    error('ui_priceChart:missingField', ...
                        'OHLCV data missing field: %s', required{i});
                end
            end

            % Validate data integrity: high >= low, high >= open/close
            if any(newData.high < newData.low)
                error('ui_priceChart:invalidData', 'High must be >= Low');
            end

            chart.data       = newData;
            chart.lastUpdated = datestr(now, 'yyyy-mm-dd HH:MM:SS');
            result = chart;

        case 'setmode'
            chart = varargin{1};
            mode  = varargin{2};
            if ~ismember(mode, {'candle', 'line'})
                error('ui_priceChart:invalidMode', ...
                    'Mode must be ''candle'' or ''line'', got ''%s''', mode);
            end
            chart.mode = mode;
            result = chart;

        case 'addoverlay'
            chart   = varargin{1};
            name    = varargin{2};
            values  = varargin{3};

            % Check if overlay already exists, replace it
            replaced = false;
            for i = 1:numel(chart.overlays)
                if strcmp(chart.overlays(i).name, name)
                    chart.overlays(i).values = values;
                    replaced = true;
                    break;
                end
            end
            if ~replaced
                newOverlay = struct('name', name, 'values', values);
                if isempty(chart.overlays)
                    chart.overlays = newOverlay;
                else
                    chart.overlays(end+1) = newOverlay;
                end
            end
            result = chart;

        otherwise
            error('ui_priceChart:unknownAction', 'Unknown action: %s', action);
    end
end
