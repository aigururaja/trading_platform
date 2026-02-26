function result = ui_traineeDashboard(action, varargin)
% UI_TRAINEEDASHBOARD Trainee-specific dashboard with learning features
%
% Description:
%   Creates and manages the trainee's dashboard view. Paper trading only,
%   restricted strategy creation, and learning mode integration.
%   Only accessible by 'trainee' role.
%
% Inputs:
%   action   - char, one of: 'create', 'getRestrictions', 'submitForApproval',
%              'getLearningProgress'
%   varargin - action-specific arguments
%
%   'create':
%     arg1 - struct, trainee profile
%   'getRestrictions':
%     arg1 - traineeDash struct
%   'submitForApproval':
%     arg1 - traineeDash struct
%     arg2 - struct, order or strategy to submit
%     arg3 - char, submission type ('order' or 'strategy')
%   'getLearningProgress':
%     arg1 - traineeDash struct
%
% Outputs:
%   result - traineeDash struct or restriction/progress data
%
% Example:
%   td = ui_traineeDashboard('create', traineeProfile);

    switch lower(action)
        case 'create'
            profile = varargin{1};

            if ~strcmp(profile.role, 'trainee')
                error('ui_traineeDashboard:notTrainee', ...
                    'Trainee dashboard requires trainee role, got ''%s''', profile.role);
            end

            result.profile      = profile;
            result.submissions  = {};
            result.tradeCount   = 0;
            result.paperPnl     = 0;
            result.panels       = struct( ...
                'paperTrading', struct('visible', true, 'position', [0.01 0.5 0.48 0.49]), ...
                'learningMode', struct('visible', true, 'position', [0.5 0.5 0.49 0.49]), ...
                'portfolio', struct('visible', true, 'position', [0.01 0.01 0.48 0.48]), ...
                'submissions', struct('visible', true, 'position', [0.5 0.01 0.49 0.48]));
            result.created      = datestr(now, 'yyyy-mm-dd HH:MM:SS');

        case 'getrestrictions'
            td = varargin{1};
            result.canLiveTrade     = false;
            result.canCreateStrategy = td.profile.permissions.create_strategy;
            result.canModifyStrategy = td.profile.permissions.modify_strategy;
            result.canConnectBroker  = td.profile.permissions.connect_broker;
            result.maxPositionSize   = td.profile.riskLimits.max_position_size;
            result.maxDailyLoss      = td.profile.riskLimits.max_daily_loss;
            result.maxTradesPerDay   = td.profile.riskLimits.max_trades_per_day;

        case 'submitforapproval'
            td      = varargin{1};
            item    = varargin{2};
            subType = varargin{3};

            if ~ismember(subType, {'order', 'strategy'})
                error('ui_traineeDashboard:invalidType', ...
                    'Submission type must be order or strategy');
            end

            submission.item      = item;
            submission.type      = subType;
            submission.status    = 'pending';
            submission.submitted = datestr(now, 'yyyy-mm-dd HH:MM:SS');
            submission.reviewed  = '';
            submission.reviewer  = '';

            td.submissions{end+1} = submission;
            result = td;

        case 'getlearningprogress'
            td = varargin{1};
            result.totalTrades    = td.tradeCount;
            result.paperPnl       = td.paperPnl;
            result.submissions    = numel(td.submissions);
            result.approved       = 0;
            result.rejected       = 0;
            for i = 1:numel(td.submissions)
                if strcmp(td.submissions{i}.status, 'approved')
                    result.approved = result.approved + 1;
                elseif strcmp(td.submissions{i}.status, 'rejected')
                    result.rejected = result.rejected + 1;
                end
            end
            result.pending = result.submissions - result.approved - result.rejected;

        otherwise
            error('ui_traineeDashboard:unknownAction', 'Unknown action: %s', action);
    end
end
