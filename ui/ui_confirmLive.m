function result = ui_confirmLive(action, varargin)
% UI_CONFIRMLIVE Manage the CONFIRM LIVE order dialog logic
%
% Description:
%   Creates and evaluates a live order confirmation dialog.
%   Requires explicit user confirmation before routing live orders.
%   Returns a decision struct (approved/rejected) with audit trail.
%
% Inputs:
%   action   - char, one of: 'create', 'approve', 'reject'
%   varargin - action-specific arguments
%
%   'create':
%     arg1 - struct, order spec from ui_orderEntry('buildOrder',...)
%     arg2 - struct, user profile
%   'approve':
%     arg1 - confirmation struct
%   'reject':
%     arg1 - confirmation struct
%
% Outputs:
%   result - confirmation struct with fields:
%     .order, .profile, .state ('pending','approved','rejected'),
%     .isLive, .requiresConfirm, .timestamp, .decisionTime
%
% Example:
%   conf = ui_confirmLive('create', orderSpec, profile);
%   conf = ui_confirmLive('approve', conf);

    switch lower(action)
        case 'create'
            order   = varargin{1};
            profile = varargin{2};

            result.order    = order;
            result.profile  = profile;
            result.isLive   = strcmp(order.mode, 'live');
            result.state    = 'pending';
            result.timestamp = datestr(now, 'yyyy-mm-dd HH:MM:SS');
            result.decisionTime = '';

            % Only live orders require confirmation
            result.requiresConfirm = result.isLive;

            % Paper orders auto-approve
            if ~result.isLive
                result.state = 'approved';
                result.decisionTime = result.timestamp;
            end

        case 'approve'
            conf = varargin{1};
            if ~strcmp(conf.state, 'pending')
                error('ui_confirmLive:invalidState', ...
                    'Cannot approve: state is ''%s''', conf.state);
            end
            conf.state = 'approved';
            conf.decisionTime = datestr(now, 'yyyy-mm-dd HH:MM:SS');
            result = conf;

        case 'reject'
            conf = varargin{1};
            if ~strcmp(conf.state, 'pending')
                error('ui_confirmLive:invalidState', ...
                    'Cannot reject: state is ''%s''', conf.state);
            end
            conf.state = 'rejected';
            conf.decisionTime = datestr(now, 'yyyy-mm-dd HH:MM:SS');
            result = conf;

        otherwise
            error('ui_confirmLive:unknownAction', 'Unknown action: %s', action);
    end
end
