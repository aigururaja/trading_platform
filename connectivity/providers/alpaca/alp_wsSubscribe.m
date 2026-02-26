function sub = alp_wsSubscribe(symbols, channels, fixtureMode)
% ALP_WSSUBSCRIBE Configure Alpaca WebSocket subscription
%
% Description:
%   Creates a WebSocket subscription configuration for Alpaca real-time
%   data. Uses Python websocket-client via the bridge for actual connections.
%   In fixtureMode, returns config without connecting.
%
% Inputs:
%   symbols     - cell array of ticker symbols, e.g. {'AAPL','MSFT'}
%   channels    - (optional) cell array of channels (default: {'trades','quotes'})
%   fixtureMode - (optional) logical, if true skip actual connection (default: false)
%
% Outputs:
%   sub - struct with fields:
%     .provider, .symbols, .channels, .url, .status, .authRequired
%
% Example:
%   sub = alp_wsSubscribe({'AAPL','MSFT'});
%   sub = alp_wsSubscribe({'AAPL'}, {'trades'}, true);  % fixture/test mode

    if nargin < 2 || isempty(channels)
        channels = {'trades', 'quotes'};
    end
    if nargin < 3 || isempty(fixtureMode)
        fixtureMode = false;
    end

    % Ensure symbols is a cell array
    if ischar(symbols)
        symbols = {symbols};
    end

    sub = struct();
    sub.provider     = 'alpaca';
    sub.symbols      = symbols;
    sub.channels     = channels;
    sub.url          = 'wss://stream.data.alpaca.markets/v2/iex';
    sub.authRequired = true;
    sub.status       = 'configured';

    if ~fixtureMode
        % Attempt actual connection via Python websocket-client
        try
            creds = credentials();
            sub.apiKey    = creds.alpaca.apiKey;
            sub.apiSecret = creds.alpaca.apiSecret;
            sub.status    = 'ready';
        catch
            sub.status = 'no_credentials';
        end
    end
end
