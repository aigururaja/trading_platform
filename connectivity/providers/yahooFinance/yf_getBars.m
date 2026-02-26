function bars = yf_getBars(symbol, startDate, endDate, interval, fixtureData)
% YF_GETBARS Get OHLCV bars from Yahoo Finance via Python yfinance
%
% Description:
%   Downloads historical OHLCV data using the yfinance Python library.
%   For testing, pass fixtureData to skip the live API call.
%
% Inputs:
%   symbol      - char, ticker symbol (e.g. 'AAPL')
%   startDate   - char, start date 'YYYY-MM-DD'
%   endDate     - char, end date 'YYYY-MM-DD'
%   interval    - char, bar interval (default: '1d')
%   fixtureData - (optional) struct with raw data for testing
%
% Outputs:
%   bars - struct with fields:
%     .symbol, .provider, .interval
%     .timestamps (datetime), .open, .high, .low, .close, .volume (double)
%
% Example:
%   bars = yf_getBars('AAPL', '2024-01-01', '2024-01-10', '1d');

    if nargin < 4 || isempty(interval), interval = '1d'; end
    if nargin < 5, fixtureData = []; end

    if ~isempty(fixtureData)
        rawData = fixtureData;
    else
        % Live API call via Python yfinance
        pySetup();
        bridgePyDir = fullfile(fileparts(fileparts(mfilename('fullpath'))), ...
            '..', 'bridge', 'python');
        bridgePyDir = strrep(bridgePyDir, '\', '/');
        if count(py.sys.path, bridgePyDir) == 0
            insert(py.sys.path, int64(0), bridgePyDir);
        end

        try
            yf = py.importlib.import_module('yfinance');
            ticker = yf.Ticker(symbol);
            pyDf = ticker.history(pyargs('start', startDate, 'end', endDate, ...
                'interval', interval));

            % Convert Python DataFrame to MATLAB struct
            % Use to_numpy() to avoid brace indexing on DataFrame
            % Column order from yfinance history(): Open, High, Low, Close, Volume, ...
            rawData = struct();
            rawData.dates = cellfun(@char, cell(py.list(pyDf.index.strftime('%Y-%m-%d'))), ...
                'UniformOutput', false);
            npData = double(pyDf.to_numpy());
            rawData.open   = npData(:, 1);
            rawData.high   = npData(:, 2);
            rawData.low    = npData(:, 3);
            rawData.close  = npData(:, 4);
            rawData.volume = npData(:, 5);
        catch ME
            error('yf_getBars:fetchError', 'Yahoo Finance fetch error: %s', ME.message);
        end
    end

    % Normalize to standard bars struct
    bars = struct();
    bars.symbol   = symbol;
    bars.provider = 'yahooFinance';
    bars.interval = interval;

    if isfield(rawData, 'dates') && iscell(rawData.dates)
        bars.timestamps = datetime(rawData.dates, 'InputFormat', 'yyyy-MM-dd');
    elseif isfield(rawData, 'dates') && ischar(rawData.dates)
        bars.timestamps = datetime({rawData.dates}, 'InputFormat', 'yyyy-MM-dd');
    else
        bars.timestamps = datetime.empty;
    end

    bars.open   = rawData.open(:);
    bars.high   = rawData.high(:);
    bars.low    = rawData.low(:);
    bars.close  = rawData.close(:);
    bars.volume = rawData.volume(:);
end
