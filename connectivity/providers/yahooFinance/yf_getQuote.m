function quote = yf_getQuote(symbol, fixtureData)
% YF_GETQUOTE Get current quote from Yahoo Finance via Python yfinance
%
% Description:
%   Retrieves the latest quote for a symbol using yfinance.
%   For testing, pass fixtureData to skip the live API call.
%
% Inputs:
%   symbol      - char, ticker symbol (e.g. 'AAPL')
%   fixtureData - (optional) struct with raw quote data for testing
%
% Outputs:
%   quote - struct with fields:
%     .symbol, .provider, .price, .bid, .ask, .volume, .timestamp
%
% Example:
%   q = yf_getQuote('AAPL');

    if nargin < 2, fixtureData = []; end

    if ~isempty(fixtureData)
        rawData = fixtureData;
    else
        pySetup();
        try
            yf = py.importlib.import_module('yfinance');
            ticker = yf.Ticker(symbol);
            info = ticker.info;  % keep as Python dict — avoid struct() on keys like '52WeekChange'
            rawData = struct();
            rawData.price     = double(py.float(info{'currentPrice'}));
            rawData.bid       = double(py.float(info{'bid'}));
            rawData.ask       = double(py.float(info{'ask'}));
            rawData.volume    = double(py.float(info{'volume'}));
            rawData.timestamp = char(datetime('now', 'Format', 'yyyy-MM-dd''T''HH:mm:ss''Z'''));
        catch ME
            error('yf_getQuote:fetchError', 'Yahoo Finance quote error: %s', ME.message);
        end
    end

    % Normalize to standard quote struct
    quote = struct();
    quote.symbol    = symbol;
    quote.provider  = 'yahooFinance';
    quote.price     = rawData.price;
    quote.bid       = rawData.bid;
    quote.ask       = rawData.ask;
    quote.volume    = rawData.volume;
    if isfield(rawData, 'timestamp')
        quote.timestamp = datetime(rawData.timestamp, 'InputFormat', 'yyyy-MM-dd''T''HH:mm:ss''Z''');
    else
        quote.timestamp = datetime('now');
    end
end
