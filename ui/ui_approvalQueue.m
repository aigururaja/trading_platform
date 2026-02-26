function result = ui_approvalQueue(action, varargin)
% UI_APPROVALQUEUE Approval queue for trainer to review trainee submissions
%
% Description:
%   Manages the approval queue where trainees submit orders/strategies
%   for trainer review. Supports hold, approve, reject, and expiry.
%
% Inputs:
%   action   - char, one of: 'create', 'submit', 'approve', 'reject',
%              'expire', 'getPending', 'getHistory'
%   varargin - action-specific arguments
%
%   'create':
%     arg1 - struct, trainer profile
%   'submit':
%     arg1 - queue struct
%     arg2 - struct, item (order or strategy)
%     arg3 - char, trainee username
%     arg4 - char, type ('order' or 'strategy')
%   'approve':
%     arg1 - queue struct
%     arg2 - double, item index in pending list
%   'reject':
%     arg1 - queue struct
%     arg2 - double, item index
%     arg3 - char, reason
%   'expire':
%     arg1 - queue struct
%     arg2 - double, item index
%   'getPending':
%     arg1 - queue struct
%   'getHistory':
%     arg1 - queue struct
%
% Outputs:
%   result - queue struct or filtered items
%
% Example:
%   aq = ui_approvalQueue('create', trainerProfile);
%   aq = ui_approvalQueue('submit', aq, order, 'trainee1', 'order');

    switch lower(action)
        case 'create'
            profile = varargin{1};

            [allowed, ~] = um_isAllowed(profile, 'approve_trades');
            if ~allowed
                error('ui_approvalQueue:notAllowed', ...
                    'Role ''%s'' cannot manage approval queue', profile.role);
            end

            result.trainerProfile = profile;
            result.items          = {};
            result.nextId         = 1;

        case 'submit'
            q        = varargin{1};
            item     = varargin{2};
            trainee  = varargin{3};
            itemType = varargin{4};

            entry.id        = q.nextId;
            entry.item      = item;
            entry.trainee   = trainee;
            entry.type      = itemType;
            entry.status    = 'pending';
            entry.submitted = datestr(now, 'yyyy-mm-dd HH:MM:SS');
            entry.reviewed  = '';
            entry.reason    = '';

            q.items{end+1} = entry;
            q.nextId = q.nextId + 1;
            result = q;

        case 'approve'
            q   = varargin{1};
            idx = varargin{2};

            if idx < 1 || idx > numel(q.items)
                error('ui_approvalQueue:invalidIndex', 'Index out of range');
            end
            if ~strcmp(q.items{idx}.status, 'pending')
                error('ui_approvalQueue:notPending', ...
                    'Item %d is ''%s'', not pending', idx, q.items{idx}.status);
            end

            q.items{idx}.status   = 'approved';
            q.items{idx}.reviewed = datestr(now, 'yyyy-mm-dd HH:MM:SS');
            result = q;

        case 'reject'
            q      = varargin{1};
            idx    = varargin{2};
            reason = varargin{3};

            if idx < 1 || idx > numel(q.items)
                error('ui_approvalQueue:invalidIndex', 'Index out of range');
            end
            if ~strcmp(q.items{idx}.status, 'pending')
                error('ui_approvalQueue:notPending', ...
                    'Item %d is ''%s'', not pending', idx, q.items{idx}.status);
            end

            q.items{idx}.status   = 'rejected';
            q.items{idx}.reason   = reason;
            q.items{idx}.reviewed = datestr(now, 'yyyy-mm-dd HH:MM:SS');
            result = q;

        case 'expire'
            q   = varargin{1};
            idx = varargin{2};

            if idx < 1 || idx > numel(q.items)
                error('ui_approvalQueue:invalidIndex', 'Index out of range');
            end
            if ~strcmp(q.items{idx}.status, 'pending')
                error('ui_approvalQueue:notPending', ...
                    'Item %d is ''%s'', not pending', idx, q.items{idx}.status);
            end

            q.items{idx}.status   = 'expired';
            q.items{idx}.reviewed = datestr(now, 'yyyy-mm-dd HH:MM:SS');
            result = q;

        case 'getpending'
            q = varargin{1};
            result = {};
            for i = 1:numel(q.items)
                if strcmp(q.items{i}.status, 'pending')
                    result{end+1} = q.items{i}; %#ok<AGROW>
                end
            end

        case 'gethistory'
            q = varargin{1};
            result = {};
            for i = 1:numel(q.items)
                if ~strcmp(q.items{i}.status, 'pending')
                    result{end+1} = q.items{i}; %#ok<AGROW>
                end
            end

        otherwise
            error('ui_approvalQueue:unknownAction', 'Unknown action: %s', action);
    end
end
