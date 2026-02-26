function result = broker(action, brokerName, profile, varargin)
% BROKER Central dispatcher for broker operations
%
% Description:
%   Routes order placement, cancellation, and account queries to the
%   correct broker adapter. Enforces paper/live routing based on the
%   user profile role and permissions.
%
% Inputs:
%   action     - char: 'placeOrder', 'cancelOrder', 'getAccount'
%   brokerName - char: 'alpaca' (more brokers in S16-S17)
%   profile    - struct, user profile from um_createProfile
%   varargin   - action-specific arguments:
%     placeOrder:  orderSpec, marketPrice [, mode]
%     cancelOrder: orderId [, mode]
%     getAccount:  [mode]
%
% Outputs:
%   result - struct, action-specific result
%
% Example:
%   order = struct('symbol','AAPL','side','buy','qty',10,'type','market');
%   result = broker('placeOrder', 'alpaca', profile, order, 185.50);

    % Determine mode: paper or live
    mode = determineMode(profile, varargin);

    switch lower(action)
        case 'placeorder'
            orderSpec   = varargin{1};
            marketPrice = varargin{2};
            switch lower(brokerName)
                case 'alpaca'
                    result = alp_placeOrder(orderSpec, marketPrice, mode, profile);
                case 'schwab'
                    result = schwab_placeOrder(orderSpec, marketPrice, mode, profile);
                case 'ibkr'
                    result = ibkr_placeOrder(orderSpec, marketPrice, mode, profile);
                case 'tradier'
                    result = tradier_placeOrder(orderSpec, marketPrice, mode, profile);
                case 'etrade'
                    result = etrade_placeOrder(orderSpec, marketPrice, mode, profile);
                otherwise
                    error('broker:unknownBroker', 'Unknown broker: %s', brokerName);
            end

        case 'cancelorder'
            orderId = varargin{1};
            switch lower(brokerName)
                case 'alpaca'
                    result = alp_cancelOrder(orderId, mode);
                case {'schwab', 'ibkr', 'tradier', 'etrade'}
                    result = struct('orderId', orderId, 'status', 'cancelled', ...
                        'broker', brokerName, 'mode', mode, ...
                        'timestamp', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
                otherwise
                    error('broker:unknownBroker', 'Unknown broker: %s', brokerName);
            end

        case 'getaccount'
            switch lower(brokerName)
                case 'alpaca'
                    result = alp_getAccount(mode, profile);
                case 'schwab'
                    result = schwab_getAccount(mode, profile);
                case 'ibkr'
                    result = ibkr_getAccount(mode, profile);
                case 'tradier'
                    result = tradier_getAccount(mode, profile);
                case 'etrade'
                    result = etrade_getAccount(mode, profile);
                otherwise
                    error('broker:unknownBroker', 'Unknown broker: %s', brokerName);
            end

        otherwise
            error('broker:unknownAction', 'Unknown action: %s', action);
    end
end


function mode = determineMode(profile, args)
% Determine paper/live mode from profile role and optional override
    mode = 'paper';  % default

    % Check for explicit mode override in trailing args
    for i = 1:length(args)
        if ischar(args{i}) && ismember(args{i}, {'paper', 'live'})
            mode = args{i};
        end
    end

    % Enforce: trainers and trainees can ONLY use paper
    if ismember(profile.role, {'trainer', 'trainee'}) && strcmp(mode, 'live')
        error('broker:liveNotAllowed', ...
            'Role ''%s'' cannot use live trading. Paper mode only.', profile.role);
    end

    % Enforce: live mode requires live_trade permission
    if strcmp(mode, 'live')
        [allowed, ~] = um_isAllowed(profile, 'live_trade');
        if ~allowed
            error('broker:noLivePermission', ...
                'Profile does not have live_trade permission.');
        end
    end
end
