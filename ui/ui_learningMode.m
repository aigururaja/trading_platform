function result = ui_learningMode(action, varargin)
% UI_LEARNINGMODE Learning mode for trainees with guided exercises
%
% Description:
%   Provides a structured learning environment for trainees.
%   Tracks exercises completed, quiz scores, and signal analysis
%   practice. Progress determines readiness for live trading.
%
% Inputs:
%   action   - char, one of: 'create', 'addExercise', 'completeExercise',
%              'getProgress', 'isReady'
%   varargin - action-specific arguments
%
%   'create':
%     arg1 - struct, trainee profile
%   'addExercise':
%     arg1 - learningMode struct
%     arg2 - char, exercise name
%     arg3 - char, category ('signals', 'strategies', 'risk', 'execution')
%   'completeExercise':
%     arg1 - learningMode struct
%     arg2 - char, exercise name
%     arg3 - double, score (0-100)
%   'getProgress':
%     arg1 - learningMode struct
%   'isReady':
%     arg1 - learningMode struct
%
% Outputs:
%   result - learningMode struct or progress/readiness data
%
% Example:
%   lm = ui_learningMode('create', traineeProfile);
%   lm = ui_learningMode('completeExercise', lm, 'RSI Basics', 85);

    switch lower(action)
        case 'create'
            profile = varargin{1};

            result.profile    = profile;
            result.exercises  = struct('name', {}, 'category', {}, ...
                'completed', {}, 'score', {}, 'timestamp', {});
            result.categories = {'signals', 'strategies', 'risk', 'execution'};
            result.readinessThreshold = 70;  % avg score needed
            result.minExercises = 3;         % minimum exercises to complete

        case 'addexercise'
            lm       = varargin{1};
            name     = varargin{2};
            category = varargin{3};

            if ~ismember(category, lm.categories)
                error('ui_learningMode:invalidCategory', ...
                    'Category must be one of: %s', strjoin(lm.categories, ', '));
            end

            ex = struct('name', name, 'category', category, ...
                'completed', false, 'score', 0, 'timestamp', '');
            if isempty(lm.exercises)
                lm.exercises = ex;
            else
                lm.exercises(end+1) = ex;
            end
            result = lm;

        case 'completeexercise'
            lm    = varargin{1};
            name  = varargin{2};
            score = varargin{3};

            if score < 0 || score > 100
                error('ui_learningMode:invalidScore', ...
                    'Score must be 0-100, got %g', score);
            end

            found = false;
            for i = 1:numel(lm.exercises)
                if strcmp(lm.exercises(i).name, name)
                    lm.exercises(i).completed = true;
                    lm.exercises(i).score     = score;
                    lm.exercises(i).timestamp = datestr(now, 'yyyy-mm-dd HH:MM:SS');
                    found = true;
                    break;
                end
            end

            if ~found
                error('ui_learningMode:notFound', ...
                    'Exercise ''%s'' not found', name);
            end
            result = lm;

        case 'getprogress'
            lm = varargin{1};

            total     = numel(lm.exercises);
            completed = 0;
            totalScore = 0;
            catProgress = struct();
            for i = 1:numel(lm.categories)
                catProgress.(lm.categories{i}) = struct('total', 0, 'completed', 0, 'avgScore', 0);
            end

            for i = 1:total
                ex = lm.exercises(i);
                cat = ex.category;
                catProgress.(cat).total = catProgress.(cat).total + 1;
                if ex.completed
                    completed = completed + 1;
                    totalScore = totalScore + ex.score;
                    catProgress.(cat).completed = catProgress.(cat).completed + 1;
                    catProgress.(cat).avgScore = catProgress.(cat).avgScore + ex.score;
                end
            end

            % Finalize category averages
            for i = 1:numel(lm.categories)
                cat = lm.categories{i};
                if catProgress.(cat).completed > 0
                    catProgress.(cat).avgScore = catProgress.(cat).avgScore / catProgress.(cat).completed;
                end
            end

            result.totalExercises    = total;
            result.completedExercises = completed;
            result.avgScore          = 0;
            if completed > 0
                result.avgScore = totalScore / completed;
            end
            result.categoryProgress  = catProgress;

        case 'isready'
            lm = varargin{1};
            progress = ui_learningMode('getProgress', lm);

            result.ready = progress.completedExercises >= lm.minExercises && ...
                progress.avgScore >= lm.readinessThreshold;
            result.completedExercises = progress.completedExercises;
            result.minRequired        = lm.minExercises;
            result.avgScore           = progress.avgScore;
            result.threshold          = lm.readinessThreshold;

        otherwise
            error('ui_learningMode:unknownAction', 'Unknown action: %s', action);
    end
end
