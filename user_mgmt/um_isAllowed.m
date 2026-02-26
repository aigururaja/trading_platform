function [allowed, reason] = um_isAllowed(profile, permission)
% UM_ISALLOWED Check if a user profile has a specific permission
%
% Description:
%   Checks the profile's permission map for the requested permission.
%   Returns whether the action is allowed and a reason if denied.
%
% Inputs:
%   profile    - struct, user profile from um_createProfile/um_loadProfile
%   permission - char, one of the 15 permission names:
%     paper_trade, live_trade, view_signals, create_strategy,
%     modify_strategy, view_portfolio, view_analytics, manage_trainees,
%     approve_trades, set_risk_limits, view_all_positions,
%     export_reports, connect_broker, modify_ate, delete_profile
%
% Outputs:
%   allowed - logical, true if permission granted
%   reason  - char, explanation if denied (empty if allowed)
%
% Example:
%   p = um_createProfile('jane', 'trainee');
%   [ok, msg] = um_isAllowed(p, 'live_trade');  % ok=false

    allowed = false;
    reason = '';

    if ~isstruct(profile) || ~isfield(profile, 'permissions')
        allowed = false;
        reason = 'Invalid profile: missing permissions field';
        return;
    end

    if ~isfield(profile.permissions, permission)
        allowed = false;
        reason = sprintf('Unknown permission: %s', permission);
        return;
    end

    if profile.permissions.(permission)
        allowed = true;
        reason = '';
    else
        allowed = false;
        reason = sprintf('Role ''%s'' does not have ''%s'' permission', ...
            profile.role, permission);
    end
end
