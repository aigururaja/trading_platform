function engine = ate_addStrategy(engine, strat)
% ATE_ADDSTRATEGY Add a strategy to the ATE
%
% Description:
%   Appends a strategy definition to the engine's strategy list.
%   Validates the strategy struct before adding.
%
% Inputs:
%   engine - struct, ATE instance from ate_create
%   strat  - struct, strategy from strat_createStrategy
%
% Outputs:
%   engine - updated ATE instance
%
% Example:
%   eng = ate_addStrategy(eng, myStrategy);

    if ~isfield(strat, 'name') || ~isfield(strat, 'signalNames') || ~isfield(strat, 'weights')
        error('ate_addStrategy:invalidStrategy', ...
              'Strategy must have name, signalNames, and weights fields');
    end

    engine.strategies{end+1} = strat;
end
