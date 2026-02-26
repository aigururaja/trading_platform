function quote = alp_getQuote(symbol, fixtureData)
% ALP_GETQUOTE Get current quote from Alpaca Markets REST API
%
% Description:
%   Retrieves the latest quote for a symbol from Alpaca.
%   For testing, pass fixtureData to skip the live API call.
%
% Inputs:
%   symbol      - char, ticker symbol (e.g. 'AAPL')
%   fixtureData - (optional) struct with raw Alpaca quote for testing
%
% Outputs:
%   quote - struct with fields:
%     .symbol, .provider, .price, .bid, .ask, .volume, .timestamp
%
% Example:
%   q = alp_getQuote('AAPL');

    if nargin < 2, fixtureData = []; end

    if ~isempty(fixtureData)
        rawData = fixtureData;
    else
        try
            creds = credentials();
            apiKey    = creds.alpaca.apiKey;
            apiSecret = creds.alpaca.apiSecret;
        catch
            error('alp_getQuote:noCredentials', ...
                'Alpaca credentials not found. Create config/credentials.m');
        end

        url = sprintf('https://data.alpaca.markets/v2/stocks/%s/snapshot', symbol);
        hdrs = {'APCA-API-KEY-ID', apiKey; 'APCA-API-SECRET-KEY', apiSecret};
        [resp, st] = httpGet(url, hdrs);
        if ~st.ok
            error('alp_getQuote:fetchError', 'Alpaca quote error: %s', st.message);
        end
        rawData = resp;
    end

    % Parse Alpaca snapshot format
    quote = struct();
    quote.symbol   = symbol;
    quote.provider = 'alpaca';

    if isfield(rawData, 'latestTrade') || isfield(rawData, 'last')
        trade = getNestedField(rawData, {'latestTrade', 'last'});
        quote.price = getField(trade, {'p', 'price'}, NaN);
    elseif isfield(rawData, 'price')
        quote.price = rawData.price;
    else
        quote.price = NaN;
    end

    if isfield(rawData, 'latestQuote') || isfield(rawData, 'bid')
        q = getNestedField(rawData, {'latestQuote'});
        if ~isempty(q)
            quote.bid = getField(q, {'bp', 'bid', 'price'}, NaN);
            quote.ask = getField(q, {'ap', 'ask', 'price'}, NaN);
        else
            quote.bid = getFieldDirect(rawData, 'bid', NaN);
            quote.ask = getFieldDirect(rawData, 'ask', NaN);
        end
    else
        quote.bid = NaN;
        quote.ask = NaN;
    end

    quote.volume = getFieldDirect(rawData, 'volume', 0);

    if isfield(rawData, 'timestamp')
        ts = strrep(char(rawData.timestamp), 'T', ' ');
        ts = strrep(ts, 'Z', '');
        ts = regexprep(ts, '[+-]\d{2}:\d{2}$', '');
        quote.timestamp = datetime(ts, 'InputFormat', 'yyyy-MM-dd HH:mm:ss');
    else
        quote.timestamp = datetime('now');
    end
end

function val = getField(s, names, default)
    if isempty(s), val = default; return; end
    for i = 1:length(names)
        if isfield(s, names{i})
            val = double(s.(names{i}));
            return;
        end
    end
    val = default;
end

function val = getFieldDirect(s, name, default)
    if isfield(s, name)
        val = double(s.(name));
    else
        val = default;
    end
end

function val = getNestedField(s, names)
    val = [];
    for i = 1:length(names)
        if isfield(s, names{i})
            val = s.(names{i});
            return;
        end
    end
end
