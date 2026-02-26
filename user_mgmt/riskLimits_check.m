function [passed, violation] = riskLimits_check(profile, checkType, value, state)
% RISKLIMITS_CHECK Check if an action violates risk limits
%
% Description:
%   Evaluates a proposed action against the profile's risk limits.
%   Supports 6 risk limit types.
%
% Inputs:
%   profile   - struct, user profile with .riskLimits field
%   checkType - char, one of:
%     'max_position_size'  - value = proposed position $ size
%     'max_daily_loss'     - value = current day's realized loss $
%     'max_total_exposure' - value = total portfolio exposure $
%     'max_order_value'    - value = proposed order $ value
%     'max_trades_per_day' - value = number of trades today
%     'max_drawdown_pct'   - value = current drawdown percentage
%   value     - double, the value to check against the limit
%   state     - (optional) struct with portfolio state for context
%
% Outputs:
%   passed    - logical, true if within limits
%   violation - struct with .type, .limit, .actual, .message (empty if passed)
%
% Example:
%   p = um_createProfile('jane', 'trainee');
%   [ok, v] = riskLimits_check(p, 'max_order_value', 6000);  % ok=false (limit 5000)

    if nargin < 4, state = struct(); end

    passed = true;
    violation = struct('type', '', 'limit', 0, 'actual', 0, 'message', '');

    if ~isfield(profile, 'riskLimits')
        passed = false;
        violation.message = 'Profile has no riskLimits field';
        return;
    end

    limits = profile.riskLimits;

    if ~isfield(limits, checkType)
        passed = false;
        violation.type = checkType;
        violation.message = sprintf('Unknown risk limit type: %s', checkType);
        return;
    end

    limitVal = limits.(checkType);
    violation.type   = checkType;
    violation.limit  = limitVal;
    violation.actual = value;

    if value > limitVal
        passed = false;
        violation.message = sprintf('%s violated: %.2f > limit %.2f', ...
            checkType, value, limitVal);
    else
        passed = true;
        violation = struct('type', '', 'limit', 0, 'actual', 0, 'message', '');
    end
end
