function result = ui_orderEntry(action, varargin)
% UI_ORDERENTRY Manage order entry form data and validation
%
% Description:
%   Creates and validates order entry forms. Enforces role-based
%   restrictions (trainer/trainee = paper only). Builds order specs
%   for submission to broker layer.
%
% Inputs:
%   action   - char, one of: 'create', 'setField', 'validate', 'buildOrder'
%   varargin - action-specific arguments
%
%   'create':
%     arg1 - struct, user profile
%   'setField':
%     arg1 - orderEntry struct
%     arg2 - char, field name (symbol, side, qty, type, limitPrice)
%     arg3 - value
%   'validate':
%     arg1 - orderEntry struct
%   'buildOrder':
%     arg1 - orderEntry struct
%
% Outputs:
%   result - orderEntry struct or order spec struct (for buildOrder)
%     or struct with .valid, .errors (for validate)
%
% Example:
%   oe = ui_orderEntry('create', profile);
%   oe = ui_orderEntry('setField', oe, 'symbol', 'AAPL');

    switch lower(action)
        case 'create'
            profile = varargin{1};

            result.profile    = profile;
            result.symbol     = '';
            result.side       = 'buy';
            result.qty        = 0;
            result.type       = 'market';
            result.limitPrice = 0;
            result.mode       = 'paper';

            % live_trader can choose live mode
            [canLive, ~] = um_isAllowed(profile, 'live_trade');
            result.canGoLive = canLive;

        case 'setfield'
            oe    = varargin{1};
            field = varargin{2};
            value = varargin{3};

            validFields = {'symbol', 'side', 'qty', 'type', 'limitPrice', 'mode'};
            if ~any(strcmp(field, validFields))
                error('ui_orderEntry:invalidField', 'Unknown field: %s', field);
            end

            % Enforce paper-only for non-live roles
            if strcmp(field, 'mode') && strcmp(value, 'live') && ~oe.canGoLive
                error('ui_orderEntry:notAllowed', ...
                    'Role ''%s'' cannot place live orders', oe.profile.role);
            end

            oe.(field) = value;
            result = oe;

        case 'validate'
            oe = varargin{1};
            errors = {};

            if isempty(oe.symbol)
                errors{end+1} = 'Symbol is required';
            end
            if ~ismember(oe.side, {'buy', 'sell'})
                errors{end+1} = 'Side must be buy or sell';
            end
            if oe.qty <= 0
                errors{end+1} = 'Quantity must be > 0';
            end
            if ~ismember(oe.type, {'market', 'limit', 'stop', 'stop_limit', 'trailing_stop'})
                errors{end+1} = 'Invalid order type';
            end
            if ismember(oe.type, {'limit', 'stop_limit'}) && oe.limitPrice <= 0
                errors{end+1} = 'Limit price required for limit/stop_limit orders';
            end

            result.valid  = isempty(errors);
            result.errors = errors;

        case 'buildorder'
            oe = varargin{1};

            % Validate first
            v = ui_orderEntry('validate', oe);
            if ~v.valid
                error('ui_orderEntry:invalid', 'Order invalid: %s', strjoin(v.errors, '; '));
            end

            result.symbol     = oe.symbol;
            result.side       = oe.side;
            result.qty        = oe.qty;
            result.type       = oe.type;
            result.limitPrice = oe.limitPrice;
            result.mode       = oe.mode;
            result.timestamp  = datestr(now, 'yyyy-mm-dd HH:MM:SS');

        otherwise
            error('ui_orderEntry:unknownAction', 'Unknown action: %s', action);
    end
end
