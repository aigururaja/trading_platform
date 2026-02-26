function result = alp_cancelOrder(orderId, mode)
% ALP_CANCELORDER Cancel an order via Alpaca (paper or live)
%
% Description:
%   Cancels an existing order by ID. In paper mode, marks the order
%   as cancelled locally. In live mode, sends DELETE to Alpaca API.
%
% Inputs:
%   orderId - char, the order ID to cancel
%   mode    - char, 'paper' or 'live'
%
% Outputs:
%   result - struct with .orderId, .status, .timestamp, .mode
%
% Example:
%   r = alp_cancelOrder('paper_000001', 'paper');

    result = struct();
    result.orderId  = orderId;
    result.mode     = mode;
    result.timestamp = datestr(now, 'yyyy-mm-dd HH:MM:SS');

    if strcmp(mode, 'paper')
        % Paper mode: just mark as cancelled
        result.status  = 'cancelled';
        result.message = sprintf('Paper order %s cancelled', orderId);

    else
        % Live mode: call Alpaca API
        try
            creds = credentials();
            apiKey    = creds.alpaca.apiKey;
            apiSecret = creds.alpaca.apiSecret;
        catch
            error('alp_cancelOrder:noCredentials', 'Alpaca credentials not found.');
        end

        url = sprintf('https://paper-api.alpaca.markets/v2/orders/%s', orderId);
        hdrs = {'APCA-API-KEY-ID', apiKey; 'APCA-API-SECRET-KEY', apiSecret};

        webopts = weboptions('RequestMethod', 'delete', 'Timeout', 30);
        webopts.HeaderFields = hdrs;
        try
            webwrite(url, '', webopts);
            result.status  = 'cancelled';
            result.message = 'Live order cancelled via Alpaca API';
        catch ME
            result.status  = 'cancel_failed';
            result.message = ME.message;
        end
    end
end
