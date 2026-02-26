function acct = alp_getAccount(mode, profile)
% ALP_GETACCOUNT Get account info from Alpaca (paper or live)
%
% Description:
%   Returns account information. In paper mode, returns simulated
%   account from profile defaults. In live mode, queries Alpaca API.
%
% Inputs:
%   mode    - char, 'paper' or 'live'
%   profile - struct, user profile
%
% Outputs:
%   acct - struct with fields:
%     .id, .status, .equity, .buyingPower, .cash,
%     .portfolioValue, .mode, .timestamp
%
% Example:
%   acct = alp_getAccount('paper', profile);

    acct = struct();
    acct.mode      = mode;
    acct.timestamp = datestr(now, 'yyyy-mm-dd HH:MM:SS');

    if strcmp(mode, 'paper')
        % Paper account based on profile risk limits
        acct.id             = sprintf('paper_%s', profile.username);
        acct.status         = 'ACTIVE';
        acct.equity         = 1000000;
        acct.buyingPower    = 1000000;
        acct.cash           = 1000000;
        acct.portfolioValue = 1000000;

    else
        % Live: query Alpaca API
        try
            creds = credentials();
            apiKey    = creds.alpaca.apiKey;
            apiSecret = creds.alpaca.apiSecret;
        catch
            error('alp_getAccount:noCredentials', 'Alpaca credentials not found.');
        end

        hdrs = {'APCA-API-KEY-ID', apiKey; 'APCA-API-SECRET-KEY', apiSecret};
        [resp, st] = httpGet('https://paper-api.alpaca.markets/v2/account', hdrs);
        if ~st.ok
            error('alp_getAccount:apiError', 'Alpaca API error: %s', st.message);
        end

        acct.id             = resp.id;
        acct.status         = resp.status;
        acct.equity         = str2double(resp.equity);
        acct.buyingPower    = str2double(resp.buying_power);
        acct.cash           = str2double(resp.cash);
        acct.portfolioValue = str2double(resp.portfolio_value);
    end
end
