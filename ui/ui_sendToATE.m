function result = ui_sendToATE(action, varargin)
% UI_SENDTOATE Send signal suggestions to ATE as a strategy
%
% Description:
%   Converts selected signal suggestions from the signal panel
%   into a strategy and loads it into an ATE engine instance.
%
% Inputs:
%   action   - char, one of: 'prepare', 'send'
%   varargin - action-specific arguments
%
%   'prepare':
%     arg1 - signalPanel struct (with generated suggestions)
%     arg2 - cell array of indices to include (default: all non-neutral)
%   'send':
%     arg1 - prepared sendToATE struct
%     arg2 - ATE engine struct
%
% Outputs:
%   result - struct with strategy info (for 'prepare')
%          - updated ATE engine (for 'send')
%
% Example:
%   pkg = ui_sendToATE('prepare', signalPanel, {1, 2, 3});
%   engine = ui_sendToATE('send', pkg, engine);

    switch lower(action)
        case 'prepare'
            sp      = varargin{1};
            indices = {};
            if nargin >= 3, indices = varargin{2}; end

            % Default: pick all non-neutral suggestions
            if isempty(indices)
                for i = 1:numel(sp.suggestions)
                    if ~strcmp(sp.suggestions{i}.signal.direction, 'neutral')
                        indices{end+1} = i; %#ok<AGROW>
                    end
                end
            end

            if isempty(indices)
                error('ui_sendToATE:noSignals', 'No actionable signals to send');
            end

            signalNames = {};
            weights     = [];
            for i = 1:numel(indices)
                idx = indices{i};
                entry = sp.suggestions{idx};
                signalNames{end+1} = entry.signal.name; %#ok<AGROW>
                weights(end+1) = entry.rankScore; %#ok<AGROW>
            end

            % Normalize weights
            if sum(weights) > 0
                weights = weights / sum(weights);
            else
                weights = ones(size(weights)) / numel(weights);
            end

            stratName = sprintf('panel_%s_%s', sp.symbol, ...
                datestr(now, 'HHMMSS'));

            result.strategyName = stratName;
            result.signalNames  = signalNames;
            result.weights      = weights;
            result.symbol       = sp.symbol;
            result.numSignals   = numel(signalNames);
            result.timestamp    = datestr(now, 'yyyy-mm-dd HH:MM:SS');

        case 'send'
            pkg    = varargin{1};
            engine = varargin{2};

            strat = strat_createStrategy(pkg.strategyName, ...
                pkg.signalNames, pkg.weights);
            engine = ate_addStrategy(engine, strat);

            result = engine;

        otherwise
            error('ui_sendToATE:unknownAction', 'Unknown action: %s', action);
    end
end
