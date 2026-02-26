function result = schwab_getAccount(mode, profile)
% SCHWAB_GETACCOUNT Get account info from Schwab (paper or live)
%
% Description:
%   Returns account summary. Paper mode returns simulated values.
%   Live mode calls Schwab OAuth 2.0 API.
%
% Inputs:
%   mode    - char, 'paper' or 'live'
%   profile - struct, user profile
%
% Outputs:
%   result - struct with .accountId, .equity, .cash, .buyingPower,
%            .status, .mode, .broker
%
% Example:
%   acct = schwab_getAccount('paper', profile);

    if strcmp(mode, 'paper')
        result.accountId   = sprintf('schwab_paper_%s', profile.username);
        result.equity      = 1000000;
        result.cash        = 1000000;
        result.buyingPower = 1000000;
        result.status      = 'active';
        result.mode        = 'paper';
        result.broker      = 'schwab';
    else
        try
            creds = credentials();
            token = creds.schwab.accessToken;
        catch
            error('schwab_getAccount:noCredentials', 'Schwab credentials not found.');
        end

        url = 'https://api.schwabapi.com/trader/v1/accounts';
        hdrs = {'Authorization', ['Bearer ' token]};
        [resp, st] = httpGet(url, hdrs);
        if ~st.ok
            error('schwab_getAccount:apiError', 'Schwab API error: %s', st.message);
        end

        result.accountId   = resp.securitiesAccount.accountId;
        result.equity      = resp.securitiesAccount.currentBalances.equity;
        result.cash        = resp.securitiesAccount.currentBalances.cashBalance;
        result.buyingPower = resp.securitiesAccount.currentBalances.buyingPower;
        result.status      = 'active';
        result.mode        = 'live';
        result.broker      = 'schwab';
    end
end
