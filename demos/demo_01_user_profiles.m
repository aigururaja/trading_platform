function demo_01_user_profiles()
% DEMO_01_USER_PROFILES Tutorial: User Roles, Permissions & Risk Limits
%
% This demo requires NO internet connection or Python.
% It demonstrates the user management system: profiles, roles,
% permissions, and risk limits.
%
% Run:  demo_01_user_profiles
%
% What you will see:
%   - Three user profiles created (trainer, trainee, live_trader)
%   - Permissions comparison table across all roles
%   - Risk limits comparison table across all roles
%   - Permission checks showing allowed/denied with reasons
%   - Risk limit checks showing pass/fail
%   - Profile save and load from disk

    printHeader('DEMO 01: User Roles, Permissions & Risk Limits');

    % ==================================================================
    % STEP 1: Create profiles for all three roles
    % ==================================================================
    printStep(1, 'Creating user profiles for all three roles');

    trainer     = um_createProfile('alice_trainer', 'trainer');
    trainee     = um_createProfile('bob_trainee',   'trainee');
    liveTrader  = um_createProfile('carol_live',    'live_trader');

    fprintf('  Created: %s (role: %s)\n', trainer.username, trainer.role);
    fprintf('  Created: %s (role: %s)\n', trainee.username, trainee.role);
    fprintf('  Created: %s (role: %s)\n', liveTrader.username, liveTrader.role);

    printSeparator();

    % ==================================================================
    % STEP 2: Compare permissions across all roles
    % ==================================================================
    printStep(2, 'Comparing permissions across all roles');

    permNames = { ...
        'paper_trade', 'live_trade', 'view_signals', 'create_strategy', ...
        'modify_strategy', 'view_portfolio', 'view_analytics', ...
        'manage_trainees', 'approve_trades', 'set_risk_limits', ...
        'view_all_positions', 'export_reports', 'connect_broker', ...
        'modify_ate', 'delete_profile'};

    % Build table data
    headers = {'Permission', 'Trainer', 'Trainee', 'Live Trader'};
    data = cell(numel(permNames), 4);
    for i = 1:numel(permNames)
        perm = permNames{i};
        data{i,1} = perm;
        data{i,2} = yn(um_isAllowed(trainer, perm));
        data{i,3} = yn(um_isAllowed(trainee, perm));
        data{i,4} = yn(um_isAllowed(liveTrader, perm));
    end

    printTable(headers, data);
    printSeparator();

    % ==================================================================
    % STEP 3: Compare risk limits across all roles
    % ==================================================================
    printStep(3, 'Comparing risk limits across all roles');

    limitNames = {'max_position_size', 'max_daily_loss', 'max_total_exposure', ...
                  'max_order_value', 'max_trades_per_day', 'max_drawdown_pct'};

    headers2 = {'Risk Limit', 'Trainer', 'Trainee', 'Live Trader'};
    data2 = cell(numel(limitNames), 4);
    for i = 1:numel(limitNames)
        lim = limitNames{i};
        data2{i,1} = lim;
        data2{i,2} = formatLimit(trainer.riskLimits.(lim), lim);
        data2{i,3} = formatLimit(trainee.riskLimits.(lim), lim);
        data2{i,4} = formatLimit(liveTrader.riskLimits.(lim), lim);
    end

    printTable(headers2, data2);
    printSeparator();

    % ==================================================================
    % STEP 4: Check specific permissions with um_isAllowed
    % ==================================================================
    printStep(4, 'Checking specific permissions (allowed vs denied)');

    checks = {
        trainee,    'live_trade',       'Can a trainee trade live?';
        trainee,    'create_strategy',  'Can a trainee create strategies?';
        trainee,    'paper_trade',      'Can a trainee paper trade?';
        trainer,    'manage_trainees',  'Can a trainer manage trainees?';
        trainer,    'live_trade',       'Can a trainer trade live?';
        liveTrader, 'live_trade',       'Can a live_trader trade live?';
        liveTrader, 'connect_broker',   'Can a live_trader connect a broker?';
    };

    for i = 1:size(checks, 1)
        [allowed, reason] = um_isAllowed(checks{i,1}, checks{i,2});
        if allowed
            fprintf('  [YES] %s\n', checks{i,3});
        else
            fprintf('  [NO]  %s  --> Reason: %s\n', checks{i,3}, reason);
        end
    end

    printSeparator();

    % ==================================================================
    % STEP 5: Check risk limits (pass/fail scenarios)
    % ==================================================================
    printStep(5, 'Checking risk limits (pass and fail scenarios)');

    fprintf('\n  --- Trainee risk limit checks (limits are strict) ---\n');

    riskChecks = {
        trainee, 'max_order_value',    4000,  'Order $4,000 (limit: $5,000)';
        trainee, 'max_order_value',    6000,  'Order $6,000 (limit: $5,000)';
        trainee, 'max_position_size',  8000,  'Position $8,000 (limit: $10,000)';
        trainee, 'max_position_size',  15000, 'Position $15,000 (limit: $10,000)';
        trainee, 'max_trades_per_day', 10,    '10 trades today (limit: 20)';
        trainee, 'max_trades_per_day', 25,    '25 trades today (limit: 20)';
    };

    for i = 1:size(riskChecks, 1)
        [passed, violation] = riskLimits_check(riskChecks{i,1}, riskChecks{i,2}, riskChecks{i,3});
        if passed
            fprintf('  [PASS] %s\n', riskChecks{i,4});
        else
            fprintf('  [FAIL] %s  --> %s\n', riskChecks{i,4}, violation.message);
        end
    end

    printSeparator();

    % ==================================================================
    % STEP 6: Save and load a profile
    % ==================================================================
    printStep(6, 'Saving and loading a profile to/from disk');

    try
        um_saveProfile(trainer);
        fprintf('  Saved profile: %s\n', trainer.username);

        loaded = um_loadProfile('alice_trainer');
        fprintf('  Loaded profile: %s (role: %s)\n', loaded.username, loaded.role);
        fprintf('  Profiles match: %s\n', mat2str(strcmp(trainer.role, loaded.role)));
    catch ME
        fprintf('  Note: Save/load requires profiles/ directory.\n');
        fprintf('  Error: %s\n', ME.message);
    end

    printDone();
end


% =====================================================================
%  LOCAL HELPERS
% =====================================================================

function s = yn(allowed)
    if allowed, s = 'Yes'; else, s = 'No'; end
end

function s = formatLimit(val, name)
    if contains(name, 'pct')
        s = sprintf('%.0f%%', val);
    elseif contains(name, 'trades')
        s = sprintf('%.0f', val);
    else
        s = sprintf('$%s', addCommas(val));
    end
end

function s = addCommas(n)
    s = sprintf('%.0f', n);
    if length(s) > 3
        idx = length(s):-3:4;
        for i = 1:numel(idx)
            s = [s(1:idx(i)-1), ',', s(idx(i):end)];
        end
    end
end

function printHeader(title)
    fprintf('\n%s\n', repmat('=', 1, 65));
    fprintf('  %s\n', title);
    fprintf('  %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
    fprintf('%s\n\n', repmat('=', 1, 65));
end

function printStep(n, desc)
    fprintf('\n[Step %d] %s\n\n', n, desc);
end

function printTable(headers, data)
    nCols = numel(headers);
    widths = zeros(1, nCols);
    for c = 1:nCols
        widths(c) = length(headers{c});
        for r = 1:size(data, 1)
            widths(c) = max(widths(c), length(data{r, c}));
        end
    end
    widths = widths + 2;

    % Header row
    fmt = '  ';
    for c = 1:nCols
        fmt = [fmt, '%-', num2str(widths(c)), 's']; %#ok<AGROW>
    end
    fmt = [fmt, '\n'];
    fprintf(fmt, headers{:});

    % Separator
    sep = '  ';
    for c = 1:nCols
        sep = [sep, repmat('-', 1, widths(c))]; %#ok<AGROW>
    end
    fprintf('%s\n', sep);

    % Data rows
    for r = 1:size(data, 1)
        fprintf(fmt, data{r,:});
    end
end

function printSeparator()
    fprintf('\n%s\n', repmat('-', 1, 65));
end

function printDone()
    fprintf('\n%s\n', repmat('=', 1, 65));
    fprintf('  DEMO 01 COMPLETE\n');
    fprintf('  You have explored user roles, permissions, and risk limits.\n');
    fprintf('%s\n\n', repmat('=', 1, 65));
end
