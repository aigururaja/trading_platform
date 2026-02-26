function result = ibkr_getAccount(mode, profile)
% IBKR_GETACCOUNT Get account info from Interactive Brokers (paper or live)
%
% Description:
%   Returns account summary. Paper mode returns simulated values.
%   Live mode calls IBKR Client Portal Gateway API.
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
%   acct = ibkr_getAccount('paper', profile);

    if strcmp(mode, 'paper')
        result.accountId   = sprintf('ibkr_paper_%s', profile.username);
        result.equity      = 1000000;
        result.cash        = 1000000;
        result.buyingPower = 1000000;
        result.status      = 'active';
        result.mode        = 'paper';
        result.broker      = 'ibkr';
    else
        try
            creds = credentials();
            accountId = creds.ibkr.accountId;
        catch
            error('ibkr_getAccount:noCredentials', 'IBKR credentials not found.');
        end

        url = sprintf('https://localhost:5000/v1/api/portfolio/%s/summary', accountId);
        hdrs = {'Content-Type', 'application/json'};
        [resp, st] = httpGet(url, hdrs);
        if ~st.ok
            error('ibkr_getAccount:apiError', 'IBKR API error: %s', st.message);
        end

        result.accountId   = accountId;
        result.equity      = resp.totalcashvalue.amount;
        result.cash        = resp.totalcashvalue.amount;
        result.buyingPower = resp.buyingpower.amount;
        result.status      = 'active';
        result.mode        = 'live';
        result.broker      = 'ibkr';
    end
end
