function result = etrade_getAccount(mode, profile)
% ETRADE_GETACCOUNT Get account info from E*TRADE (paper or live)
%
% Inputs:
%   mode    - char, 'paper' or 'live'
%   profile - struct, user profile
%
% Outputs:
%   result - struct with .accountId, .equity, .cash, .buyingPower,
%            .status, .mode, .broker

    if strcmp(mode, 'paper')
        result.accountId   = sprintf('etrade_paper_%s', profile.username);
        result.equity      = 1000000;
        result.cash        = 1000000;
        result.buyingPower = 1000000;
        result.status      = 'active';
        result.mode        = 'paper';
        result.broker      = 'etrade';
    else
        try
            creds = credentials();
            consumerKey = creds.etrade.consumerKey;
        catch
            error('etrade_getAccount:noCredentials', 'E*TRADE credentials not found.');
        end

        url = 'https://api.etrade.com/v1/accounts/list';
        hdrs = {'Content-Type', 'application/json'; 'consumerKey', consumerKey};
        [resp, st] = httpGet(url, hdrs);
        if ~st.ok
            error('etrade_getAccount:apiError', 'E*TRADE API error: %s', st.message);
        end

        acct = resp.AccountListResponse.Accounts.Account(1);
        result.accountId   = acct.accountIdKey;
        result.equity      = acct.totalAccountValue;
        result.cash        = acct.cashAvailableForInvestment;
        result.buyingPower = acct.cashBuyingPower;
        result.status      = 'active';
        result.mode        = 'live';
        result.broker      = 'etrade';
    end
end
