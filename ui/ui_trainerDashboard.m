function result = ui_trainerDashboard(action, varargin)
% UI_TRAINERDASHBOARD Trainer-specific dashboard with trainee management
%
% Description:
%   Creates and manages the trainer's dashboard view. Provides access
%   to trainee oversight, approval queue, strategy management, and
%   all-positions view. Only accessible by 'trainer' role.
%
% Inputs:
%   action   - char, one of: 'create', 'addTrainee', 'removeTrainee',
%              'getTrainees', 'setTraineeLimit'
%   varargin - action-specific arguments
%
%   'create':
%     arg1 - struct, trainer profile
%   'addTrainee':
%     arg1 - trainerDash struct
%     arg2 - struct, trainee profile
%   'removeTrainee':
%     arg1 - trainerDash struct
%     arg2 - char, trainee username
%   'getTrainees':
%     arg1 - trainerDash struct
%   'setTraineeLimit':
%     arg1 - trainerDash struct
%     arg2 - char, trainee username
%     arg3 - char, limit name
%     arg4 - double, limit value
%
% Outputs:
%   result - trainerDash struct or trainee data
%
% Example:
%   td = ui_trainerDashboard('create', trainerProfile);
%   td = ui_trainerDashboard('addTrainee', td, traineeProfile);

    switch lower(action)
        case 'create'
            profile = varargin{1};

            [allowed, reason] = um_isAllowed(profile, 'manage_trainees');
            if ~allowed
                error('ui_trainerDashboard:notAllowed', ...
                    'Cannot create trainer dashboard: %s', reason);
            end

            result.profile    = profile;
            result.trainees   = {};
            result.approvalQueue = {};
            result.panels     = struct( ...
                'traineeList', struct('visible', true, 'position', [0.01 0.5 0.3 0.49]), ...
                'approvalQueue', struct('visible', true, 'position', [0.32 0.5 0.34 0.49]), ...
                'allPositions', struct('visible', true, 'position', [0.67 0.5 0.32 0.49]), ...
                'strategies', struct('visible', true, 'position', [0.01 0.01 0.48 0.48]), ...
                'analytics', struct('visible', true, 'position', [0.5 0.01 0.49 0.48]));
            result.created    = datestr(now, 'yyyy-mm-dd HH:MM:SS');

        case 'addtrainee'
            td      = varargin{1};
            trainee = varargin{2};

            if ~strcmp(trainee.role, 'trainee')
                error('ui_trainerDashboard:notTrainee', ...
                    'Can only add trainee profiles, got ''%s''', trainee.role);
            end

            % Check duplicate
            for i = 1:numel(td.trainees)
                if strcmp(td.trainees{i}.username, trainee.username)
                    result = td;
                    return;
                end
            end

            td.trainees{end+1} = trainee;
            result = td;

        case 'removetrainee'
            td       = varargin{1};
            username = varargin{2};

            idx = 0;
            for i = 1:numel(td.trainees)
                if strcmp(td.trainees{i}.username, username)
                    idx = i; break;
                end
            end
            if idx > 0
                td.trainees(idx) = [];
            end
            result = td;

        case 'gettrainees'
            td = varargin{1};
            result = td.trainees;

        case 'settraineelimit'
            td       = varargin{1};
            username = varargin{2};
            limName  = varargin{3};
            limVal   = varargin{4};

            for i = 1:numel(td.trainees)
                if strcmp(td.trainees{i}.username, username)
                    if isfield(td.trainees{i}.riskLimits, limName)
                        td.trainees{i}.riskLimits.(limName) = limVal;
                    else
                        error('ui_trainerDashboard:unknownLimit', ...
                            'Unknown risk limit: %s', limName);
                    end
                    break;
                end
            end
            result = td;

        otherwise
            error('ui_trainerDashboard:unknownAction', 'Unknown action: %s', action);
    end
end
