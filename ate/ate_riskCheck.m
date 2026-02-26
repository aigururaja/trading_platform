function [passed, violation] = ate_riskCheck(engine, order)
% ATE_RISKCHECK Pre-trade risk check for ATE-generated orders
%
% Description:
%   Validates an order against the engine's profile risk limits
%   and engine-level constraints (max open positions).
%
% Inputs:
%   engine - struct, ATE instance (has .profile, .options)
%   order  - struct, order from ate_generateOrder
%
% Outputs:
%   passed    - logical, true if order passes all checks
%   violation - char, description of first violation ('' if passed)
%
% Example:
%   [ok, msg] = ate_riskCheck(engine, order);

    passed = true;
    violation = '';

    % Check max open positions
    uniqueSymbols = {};
    for i = 1:numel(engine.tradeLog)
        sym = engine.tradeLog{i}.symbol;
        if ~any(strcmp(uniqueSymbols, sym))
            uniqueSymbols{end+1} = sym; %#ok<AGROW>
        end
    end

    if ~any(strcmp(uniqueSymbols, order.symbol))
        if numel(uniqueSymbols) >= engine.options.maxOpenPositions
            passed = false;
            violation = sprintf('Max open positions (%d) reached', ...
                engine.options.maxOpenPositions);
            return;
        end
    end

    % Check profile risk limits if available
    if isfield(engine.profile, 'riskLimits')
        % Check max_order_value (estimate with a reference price of 100)
        estimatedValue = order.qty * 100;
        [rlPassed, rlViolation] = riskLimits_check(engine.profile, ...
            'max_order_value', estimatedValue);
        if ~rlPassed
            passed = false;
            violation = rlViolation;
            return;
        end
    end

    % Check that neutral orders are blocked
    if strcmp(order.side, 'neutral')
        passed = false;
        violation = 'Cannot execute neutral order';
        return;
    end
end
