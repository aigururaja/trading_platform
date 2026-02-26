function result = tradier_getAccount(mode, profile)
% TRADIER_GETACCOUNT Get account info from Tradier (paper or live)
%
% Inputs:
%   mode    - char, 'paper' or 'live'
%   profile - struct, user profile
%
% Outputs:
%   result - struct with .accountId, .equity, .cash, .buyingPower,
%            .status, .mode, .broker

    if strcmp(mode, 'paper')
        result.accountId   = sprintf('tradier_paper_%s', profile.username);
        result.equity      = 1000000;
        result.cash        = 1000000;
        result.buyingPower = 1000000;
        result.status      = 'active';
        result.mode        = 'paper';
        result.broker      = 'tradier';
    else
        try
            creds = credentials();
            token = creds.tradier.accessToken;
        catch
            error('tradier_getAccount:noCredentials', 'Tradier credentials not found.');
        end

        url = 'https://api.tradier.com/v1/user/profile';
        hdrs = {'Authorization', ['Bearer ' token]; 'Accept', 'application/json'};
        [resp, st] = httpGet(url, hdrs);
        if ~st.ok
            error('tradier_getAccount:apiError', 'Tradier API error: %s', st.message);
        end

        acct = resp.profile.account;
        result.accountId   = acct.account_number;
        result.equity      = acct.value;
        result.cash        = acct.cash;
        result.buyingPower = acct.buying_power;
        result.status      = acct.status;
        result.mode        = 'live';
        result.broker      = 'tradier';
    end
end
