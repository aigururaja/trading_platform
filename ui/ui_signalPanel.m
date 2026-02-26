function result = ui_signalPanel(action, varargin)
% UI_SIGNALPANEL Signal suggestion panel with drill-down capability
%
% Description:
%   Displays ranked signal suggestions for a symbol. Supports generating
%   suggestions from multiple signal modules, ranking by strength/confidence,
%   and drill-down to see individual signal details.
%
% Inputs:
%   action   - char, one of: 'create', 'generate', 'drillDown', 'filter', 'getSuggestions'
%   varargin - action-specific arguments
%
%   'create':
%     arg1 - cell array of signal names to scan (default: all)
%   'generate':
%     arg1 - signalPanel struct
%     arg2 - struct, indicators
%     arg3 - struct, prevIndicators (can be [])
%     arg4 - char, symbol
%   'drillDown':
%     arg1 - signalPanel struct
%     arg2 - double, suggestion index
%   'filter':
%     arg1 - signalPanel struct
%     arg2 - struct with .minStrength, .minConfidence, .direction
%   'getSuggestions':
%     arg1 - signalPanel struct
%
% Outputs:
%   result - signalPanel struct or suggestion data
%
% Example:
%   sp = ui_signalPanel('create', {'tech_rsi', 'tech_macd', 'fund_earnings'});
%   sp = ui_signalPanel('generate', sp, indicators, [], 'AAPL');

    switch lower(action)
        case 'create'
            signalNames = {'tech_rsi', 'tech_macd', 'tech_bollinger', ...
                'stat_momentum', 'stat_zscore', 'fund_pe_ratio', ...
                'fund_earnings', 'ml_sentiment', 'macro_gdp_growth'};
            if nargin >= 2, signalNames = varargin{1}; end

            result.signalNames  = signalNames;
            result.suggestions  = {};
            result.symbol       = '';
            result.lastGenerated = '';

        case 'generate'
            sp         = varargin{1};
            indicators = varargin{2};
            prevInd    = varargin{3};
            symbol     = varargin{4};

            sp.symbol      = symbol;
            sp.suggestions = {};

            for i = 1:numel(sp.signalNames)
                try
                    sig = sf_dispatch(sp.signalNames{i}, indicators, prevInd, symbol);
                    % Compute a rank score: strength * confidence
                    rankScore = sig.strength * sig.confidence;
                    entry.signal    = sig;
                    entry.rankScore = rankScore;
                    entry.category  = getCategory(sp.signalNames{i});
                    sp.suggestions{end+1} = entry;
                catch
                    % Skip signals that error (missing indicator data)
                end
            end

            % Sort by rankScore descending
            if numel(sp.suggestions) > 1
                scores = cellfun(@(s) s.rankScore, sp.suggestions);
                [~, idx] = sort(scores, 'descend');
                sp.suggestions = sp.suggestions(idx);
            end

            sp.lastGenerated = datestr(now, 'yyyy-mm-dd HH:MM:SS');
            result = sp;

        case 'drilldown'
            sp  = varargin{1};
            idx = varargin{2};

            if idx < 1 || idx > numel(sp.suggestions)
                error('ui_signalPanel:invalidIndex', ...
                    'Index %d out of range (1-%d)', idx, numel(sp.suggestions));
            end

            entry = sp.suggestions{idx};
            result.signalName  = entry.signal.name;
            result.symbol      = entry.signal.symbol;
            result.direction   = entry.signal.direction;
            result.strength    = entry.signal.strength;
            result.confidence  = entry.signal.confidence;
            result.category    = entry.category;
            result.rankScore   = entry.rankScore;
            result.details     = entry.signal.details;
            result.timestamp   = entry.signal.timestamp;

        case 'filter'
            sp   = varargin{1};
            opts = varargin{2};

            if ~isfield(opts, 'minStrength'),  opts.minStrength = 0; end
            if ~isfield(opts, 'minConfidence'), opts.minConfidence = 0; end
            if ~isfield(opts, 'direction'),     opts.direction = ''; end

            filtered = {};
            for i = 1:numel(sp.suggestions)
                sig = sp.suggestions{i}.signal;
                if sig.strength >= opts.minStrength && ...
                        sig.confidence >= opts.minConfidence
                    if isempty(opts.direction) || strcmp(sig.direction, opts.direction)
                        filtered{end+1} = sp.suggestions{i}; %#ok<AGROW>
                    end
                end
            end

            sp.suggestions = filtered;
            result = sp;

        case 'getsuggestions'
            sp = varargin{1};
            result = sp.suggestions;

        otherwise
            error('ui_signalPanel:unknownAction', 'Unknown action: %s', action);
    end
end


function cat = getCategory(signalName)
    if strncmp(signalName, 'tech_', 5)
        cat = 'technical';
    elseif strncmp(signalName, 'stat_', 5)
        cat = 'statistical';
    elseif strncmp(signalName, 'fund_', 5)
        cat = 'fundamental';
    elseif strncmp(signalName, 'ml_', 3)
        cat = 'ml';
    elseif strncmp(signalName, 'macro_', 6)
        cat = 'macro';
    else
        cat = 'other';
    end
end
