function result = ui_stopButton(action, varargin)
% UI_STOPBUTTON Emergency stop button logic for ATE
%
% Description:
%   Manages emergency stop functionality. When triggered, stops the
%   ATE engine and optionally cancels all open orders.
%
% Inputs:
%   action   - char, one of: 'create', 'trigger', 'reset', 'getState'
%   varargin - action-specific arguments
%
%   'create':
%     (no args) creates stop button state
%   'trigger':
%     arg1 - stopButton struct
%     arg2 - struct, ATE engine
%   'reset':
%     arg1 - stopButton struct
%   'getState':
%     arg1 - stopButton struct
%
% Outputs:
%   result - stopButton struct (or engine for 'trigger')
%     .armed - logical, ready to trigger
%     .triggered - logical, has been triggered
%     .triggerTime - char, when triggered
%     .engine - updated engine (for 'trigger' action)
%
% Example:
%   sb = ui_stopButton('create');
%   [sb, eng] = ui_stopButton('trigger', sb, engine);

    switch lower(action)
        case 'create'
            result.armed       = true;
            result.triggered   = false;
            result.triggerTime = '';
            result.triggerCount = 0;

        case 'trigger'
            sb     = varargin{1};
            engine = varargin{2};

            if ~sb.armed
                error('ui_stopButton:notArmed', 'Stop button is not armed');
            end

            % Stop the ATE engine
            engine = ate_setState(engine, 'stopped');

            sb.triggered   = true;
            sb.armed       = false;
            sb.triggerTime = datestr(now, 'yyyy-mm-dd HH:MM:SS');
            sb.triggerCount = sb.triggerCount + 1;

            result = sb;
            result.engine = engine;

        case 'reset'
            sb = varargin{1};
            sb.armed     = true;
            sb.triggered = false;
            result = sb;

        case 'getstate'
            sb = varargin{1};
            result = struct('armed', sb.armed, 'triggered', sb.triggered, ...
                'triggerCount', sb.triggerCount);

        otherwise
            error('ui_stopButton:unknownAction', 'Unknown action: %s', action);
    end
end
