function filtered = strat_filterSignals(signals, options)
% STRAT_FILTERSIGNALS Filter signals by criteria
%
% Description:
%   Filters an array of signal structs based on confidence threshold,
%   direction, and minimum strength.
%
% Inputs:
%   signals - 1xN struct array of standardized signals
%   options - struct with optional fields:
%     .minConfidence - double, minimum confidence to include (default 0)
%     .minStrength   - double, minimum strength to include (default 0)
%     .direction     - char, 'buy'/'sell'/'neutral' to filter by (default '')
%
% Outputs:
%   filtered - struct array of signals passing all criteria
%
% Example:
%   f = strat_filterSignals(sigs, struct('minConfidence', 0.6));

    if nargin < 2, options = struct(); end
    if ~isfield(options, 'minConfidence'), options.minConfidence = 0; end
    if ~isfield(options, 'minStrength'),   options.minStrength   = 0; end
    if ~isfield(options, 'direction'),     options.direction     = ''; end

    keep = true(1, numel(signals));

    for i = 1:numel(signals)
        if signals(i).confidence < options.minConfidence
            keep(i) = false;
        end
        if signals(i).strength < options.minStrength
            keep(i) = false;
        end
        if ~isempty(options.direction) && ~strcmp(signals(i).direction, options.direction)
            keep(i) = false;
        end
    end

    filtered = signals(keep);
end
