function result = ui_signalQuality(action, varargin)
% UI_SIGNALQUALITY Track signal quality metrics over time
%
% Description:
%   Records signal predictions and actual outcomes to compute
%   accuracy, hit rate, and quality scores for each signal module.
%
% Inputs:
%   action   - char, one of: 'create', 'record', 'getMetrics', 'getRanking'
%   varargin - action-specific arguments
%
%   'create':
%     (no args)
%   'record':
%     arg1 - quality struct
%     arg2 - struct signal (from sf_dispatch)
%     arg3 - char, actual outcome ('correct', 'incorrect', 'neutral')
%   'getMetrics':
%     arg1 - quality struct
%     arg2 - char, signal name
%   'getRanking':
%     arg1 - quality struct
%
% Outputs:
%   result - quality struct or metrics struct
%
% Example:
%   sq = ui_signalQuality('create');
%   sq = ui_signalQuality('record', sq, signal, 'correct');

    switch lower(action)
        case 'create'
            result.records = {};
            result.metrics = struct();

        case 'record'
            sq      = varargin{1};
            signal  = varargin{2};
            outcome = varargin{3};

            if ~ismember(outcome, {'correct', 'incorrect', 'neutral'})
                error('ui_signalQuality:invalidOutcome', ...
                    'Outcome must be correct, incorrect, or neutral');
            end

            entry.signalName = signal.name;
            entry.symbol     = signal.symbol;
            entry.direction  = signal.direction;
            entry.strength   = signal.strength;
            entry.confidence = signal.confidence;
            entry.outcome    = outcome;
            entry.timestamp  = datestr(now, 'yyyy-mm-dd HH:MM:SS');
            sq.records{end+1} = entry;

            % Update running metrics for this signal
            name = signal.name;
            if ~isfield(sq.metrics, name)
                sq.metrics.(name) = struct('total', 0, 'correct', 0, ...
                    'incorrect', 0, 'neutral', 0, 'hitRate', 0);
            end
            m = sq.metrics.(name);
            m.total = m.total + 1;
            m.(outcome) = m.(outcome) + 1;
            if (m.correct + m.incorrect) > 0
                m.hitRate = m.correct / (m.correct + m.incorrect);
            end
            sq.metrics.(name) = m;

            result = sq;

        case 'getmetrics'
            sq   = varargin{1};
            name = varargin{2};

            if isfield(sq.metrics, name)
                result = sq.metrics.(name);
            else
                result = struct('total', 0, 'correct', 0, ...
                    'incorrect', 0, 'neutral', 0, 'hitRate', 0);
            end

        case 'getranking'
            sq = varargin{1};
            names = fieldnames(sq.metrics);
            if isempty(names)
                result = {};
                return;
            end

            ranking = {};
            for i = 1:numel(names)
                m = sq.metrics.(names{i});
                ranking{end+1} = struct('signalName', names{i}, ...
                    'hitRate', m.hitRate, 'total', m.total, ...
                    'correct', m.correct); %#ok<AGROW>
            end

            % Sort by hitRate descending
            rates = cellfun(@(r) r.hitRate, ranking);
            [~, idx] = sort(rates, 'descend');
            result = ranking(idx);

        otherwise
            error('ui_signalQuality:unknownAction', 'Unknown action: %s', action);
    end
end
