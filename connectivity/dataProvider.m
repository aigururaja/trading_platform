function result = dataProvider(action, provider, varargin)
% DATAPROVIDER Central dispatcher for market data providers
%
% Description:
%   Routes data requests to the appropriate provider implementation.
%   Supported providers: 'yahooFinance', 'alpaca'
%
% Inputs:
%   action   - char, one of: 'getBars', 'getQuote'
%   provider - char, one of: 'yahooFinance', 'alpaca'
%   varargin - action-specific arguments:
%     getBars:  symbol, startDate, endDate [, interval] [, fixtureData]
%     getQuote: symbol [, fixtureData]
%
% Outputs:
%   result - struct, normalized bars or quote data
%
% Example:
%   bars  = dataProvider('getBars', 'yahooFinance', 'AAPL', '2024-01-01', '2024-01-10');
%   quote = dataProvider('getQuote', 'alpaca', 'AAPL');

    switch lower(action)
        case 'getbars'
            symbol    = varargin{1};
            startDate = varargin{2};
            endDate   = varargin{3};
            interval  = '1d';
            fixtureData = [];
            if length(varargin) >= 4 && ischar(varargin{4})
                interval = varargin{4};
            end
            if length(varargin) >= 5
                fixtureData = varargin{5};
            elseif length(varargin) >= 4 && isstruct(varargin{4})
                fixtureData = varargin{4};
            end

            switch lower(provider)
                case 'yahoofinance'
                    result = yf_getBars(symbol, startDate, endDate, interval, fixtureData);
                case 'alpaca'
                    result = alp_getBars(symbol, startDate, endDate, interval, fixtureData);
                otherwise
                    error('dataProvider:unknownProvider', 'Unknown provider: %s', provider);
            end

        case 'getquote'
            symbol = varargin{1};
            fixtureData = [];
            if length(varargin) >= 2
                fixtureData = varargin{2};
            end

            switch lower(provider)
                case 'yahoofinance'
                    result = yf_getQuote(symbol, fixtureData);
                case 'alpaca'
                    result = alp_getQuote(symbol, fixtureData);
                otherwise
                    error('dataProvider:unknownProvider', 'Unknown provider: %s', provider);
            end

        otherwise
            error('dataProvider:unknownAction', 'Unknown action: %s', action);
    end
end
