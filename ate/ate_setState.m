function engine = ate_setState(engine, newState)
% ATE_SETSTATE Change the ATE engine state
%
% Description:
%   Transitions the engine between states: idle, running, paused, stopped.
%   Validates that the transition is allowed.
%
% Inputs:
%   engine   - struct, ATE instance
%   newState - char, one of 'idle', 'running', 'paused', 'stopped'
%
% Outputs:
%   engine - updated ATE instance
%
% Example:
%   eng = ate_setState(eng, 'running');

    validStates = {'idle', 'running', 'paused', 'stopped'};
    if ~any(strcmp(validStates, newState))
        error('ate_setState:invalidState', ...
              'Invalid state: %s. Must be one of: %s', ...
              newState, strjoin(validStates, ', '));
    end

    % Cannot restart a stopped engine
    if strcmp(engine.state, 'stopped') && ~strcmp(newState, 'stopped')
        error('ate_setState:stoppedEngine', ...
              'Cannot change state of a stopped engine');
    end

    engine.state = newState;
end
