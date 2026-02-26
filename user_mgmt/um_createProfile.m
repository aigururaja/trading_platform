function profile = um_createProfile(username, role, options)
% UM_CREATEPROFILE Create a new user profile
%
% Description:
%   Creates a profile struct for a given username and role. The profile
%   includes default permissions for the role, default risk limits,
%   and an empty trade history.
%
% Inputs:
%   username - char, unique username
%   role     - char, one of: 'trainer', 'trainee', 'live_trader'
%   options  - (optional) struct to override default risk limits or settings
%
% Outputs:
%   profile - struct with fields:
%     .username, .role, .permissions, .riskLimits, .settings,
%     .createdAt, .updatedAt
%
% Example:
%   p = um_createProfile('john', 'trainer');
%   p = um_createProfile('jane', 'live_trader', struct('maxDailyLoss', 5000));

    if nargin < 3, options = struct(); end

    validRoles = {'trainer', 'trainee', 'live_trader'};
    if ~ismember(role, validRoles)
        error('um_createProfile:invalidRole', ...
            'Invalid role ''%s''. Must be one of: %s', role, strjoin(validRoles, ', '));
    end

    profile = struct();
    profile.username  = username;
    profile.role      = role;
    profile.permissions = getDefaultPermissions(role);
    profile.riskLimits  = getDefaultRiskLimits(role, options);
    profile.settings    = struct('theme', 'default', 'defaultProvider', 'yahooFinance');
    profile.createdAt   = datestr(now, 'yyyy-mm-dd HH:MM:SS');
    profile.updatedAt   = profile.createdAt;
end


function perms = getDefaultPermissions(role)
% 15 permissions across 3 roles
    allPerms = {
        'paper_trade',      true,  true,  true;   % trainer, trainee, live_trader
        'live_trade',       false, false, true;
        'view_signals',     true,  true,  true;
        'create_strategy',  true,  false, true;
        'modify_strategy',  true,  false, true;
        'view_portfolio',   true,  true,  true;
        'view_analytics',   true,  true,  true;
        'manage_trainees',  true,  false, false;
        'approve_trades',   true,  false, false;
        'set_risk_limits',  true,  false, true;
        'view_all_positions', true, false, true;
        'export_reports',   true,  false, true;
        'connect_broker',   false, false, true;
        'modify_ate',       true,  false, true;
        'delete_profile',   true,  false, false;
    };

    switch role
        case 'trainer',      col = 2;
        case 'trainee',      col = 3;
        case 'live_trader',  col = 4;
    end

    perms = struct();
    for i = 1:size(allPerms, 1)
        perms.(allPerms{i, 1}) = allPerms{i, col};
    end
end


function limits = getDefaultRiskLimits(role, options)
% 6 risk limit types with role-appropriate defaults
    switch role
        case 'trainer'
            limits.max_position_size   = 100000;  % $100k paper
            limits.max_daily_loss      = 10000;
            limits.max_total_exposure  = 500000;
            limits.max_order_value     = 50000;
            limits.max_trades_per_day  = 100;
            limits.max_drawdown_pct    = 20;
        case 'trainee'
            limits.max_position_size   = 10000;   % $10k paper (restricted)
            limits.max_daily_loss      = 1000;
            limits.max_total_exposure  = 25000;
            limits.max_order_value     = 5000;
            limits.max_trades_per_day  = 20;
            limits.max_drawdown_pct    = 10;
        case 'live_trader'
            limits.max_position_size   = 50000;
            limits.max_daily_loss      = 5000;
            limits.max_total_exposure  = 200000;
            limits.max_order_value     = 25000;
            limits.max_trades_per_day  = 50;
            limits.max_drawdown_pct    = 15;
    end

    % Apply overrides from options
    fnames = fieldnames(limits);
    for i = 1:length(fnames)
        if isfield(options, fnames{i})
            limits.(fnames{i}) = options.(fnames{i});
        end
    end
end
