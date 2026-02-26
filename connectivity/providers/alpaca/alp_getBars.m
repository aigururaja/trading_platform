function bars = alp_getBars(symbol, startDate, endDate, interval, fixtureData)
% ALP_GETBARS Get OHLCV bars from Alpaca Markets REST API
%
% Description:
%   Downloads historical OHLCV data from the Alpaca data API.
%   For testing, pass fixtureData to skip the live API call.
%
% Inputs:
%   symbol      - char, ticker symbol (e.g. 'AAPL')
%   startDate   - char, start date 'YYYY-MM-DD'
%   endDate     - char, end date 'YYYY-MM-DD'
%   interval    - char, bar timeframe (default: '1Day')
%   fixtureData - (optional) struct with raw Alpaca response for testing
%
% Outputs:
%   bars - struct with fields:
%     .symbol, .provider, .interval
%     .timestamps (datetime), .open, .high, .low, .close, .volume (double)
%
% Example:
%   bars = alp_getBars('AAPL', '2024-01-01', '2024-01-10');

    if nargin < 4 || isempty(interval), interval = '1Day'; end
    if nargin < 5, fixtureData = []; end

    if ~isempty(fixtureData)
        rawData = fixtureData;
    else
        % Load credentials
        try
            creds = credentials();
            apiKey    = creds.alpaca.apiKey;
            apiSecret = creds.alpaca.apiSecret;
        catch
            error('alp_getBars:noCredentials', ...
                'Alpaca credentials not found. Create config/credentials.m');
        end

        url = sprintf('https://data.alpaca.markets/v2/stocks/%s/bars?start=%s&end=%s&timeframe=%s', ...
            symbol, startDate, endDate, interval);
        hdrs = {'APCA-API-KEY-ID', apiKey; 'APCA-API-SECRET-KEY', apiSecret};
        [resp, st] = httpGet(url, hdrs, struct('timeout', 30));
        if ~st.ok
            error('alp_getBars:fetchError', 'Alpaca API error: %s', st.message);
        end
        rawData = resp;
    end

    % Parse Alpaca response format
    if isfield(rawData, 'bars')
        barArr = rawData.bars;
    else
        barArr = rawData;
    end

    n = length(barArr);
    timestamps = datetime.empty(0, 1);
    openArr    = zeros(n, 1);
    highArr    = zeros(n, 1);
    lowArr     = zeros(n, 1);
    closeArr   = zeros(n, 1);
    volumeArr  = zeros(n, 1);

    for i = 1:n
        if isstruct(barArr)
            bar = barArr(i);
        else
            bar = barArr{i};
        end
        % Alpaca uses short field names: t, o, h, l, c, v
        if isfield(bar, 't')
            ts = bar.t;
        elseif isfield(bar, 'timestamp')
            ts = bar.timestamp;
        else
            ts = '';
        end
        if ~isempty(ts)
            % Handle ISO 8601 timestamps
            ts = strrep(char(ts), 'T', ' ');
            ts = strrep(ts, 'Z', '');
            ts = regexprep(ts, '[+-]\d{2}:\d{2}$', '');
            timestamps(i, 1) = datetime(ts, 'InputFormat', 'yyyy-MM-dd HH:mm:ss');
        end

        openArr(i)   = getField(bar, {'o', 'open'}, 0);
        highArr(i)   = getField(bar, {'h', 'high'}, 0);
        lowArr(i)    = getField(bar, {'l', 'low'}, 0);
        closeArr(i)  = getField(bar, {'c', 'close'}, 0);
        volumeArr(i) = getField(bar, {'v', 'volume'}, 0);
    end

    % Normalize to standard bars struct
    bars = struct();
    bars.symbol     = symbol;
    bars.provider   = 'alpaca';
    bars.interval   = interval;
    bars.timestamps = timestamps;
    bars.open       = openArr;
    bars.high       = highArr;
    bars.low        = lowArr;
    bars.close      = closeArr;
    bars.volume     = volumeArr;
end

function val = getField(s, names, default)
    for i = 1:length(names)
        if isfield(s, names{i})
            val = double(s.(names{i}));
            return;
        end
    end
    val = default;
end
