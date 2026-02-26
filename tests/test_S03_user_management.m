function test_S03_user_management()
% TEST_S03_USER_MANAGEMENT Sprint S03 test: User Management & Paper Sim
%
% 22 sub-tests covering profile CRUD, 3 roles, 15 permissions,
% paper simulator fills, P&L, and all 6 risk limit types.

    fprintf('=== SPRINT S03 TEST: User Management ===\n');
    fprintf('Sprint: S03\n');
    fprintf('File: tests/test_S03_user_management.m\n');
    fprintf('Date: %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

    p = 0; f = 0;

    % Clean up any leftover test profiles
    cfg = config();
    profDir = fullfile(cfg.projectRoot, 'profiles');
    cleanTestProfile(profDir, 'test_trainer');
    cleanTestProfile(profDir, 'test_trainee');
    cleanTestProfile(profDir, 'test_livetrader');

    % ==== PROFILE CRUD ====

    % [T01] Create trainer profile
    try
        prof = um_createProfile('test_trainer', 'trainer');
        if isstruct(prof) && strcmp(prof.role, 'trainer') && strcmp(prof.username, 'test_trainer')
            [p, f] = pr('T01', 'um_createProfile - creates valid trainer profile', 'PASS', '', p, f);
        else
            [p, f] = pr('T01', 'um_createProfile - creates valid trainer profile', 'FAIL', 'Wrong fields', p, f);
        end
    catch ME
        [p, f] = pr('T01', 'um_createProfile - creates valid trainer profile', 'FAIL', ME.message, p, f);
    end

    % [T02] Create trainee profile
    try
        trainee = um_createProfile('test_trainee', 'trainee');
        if strcmp(trainee.role, 'trainee')
            [p, f] = pr('T02', 'um_createProfile - creates valid trainee profile', 'PASS', '', p, f);
        else
            [p, f] = pr('T02', 'um_createProfile - creates valid trainee profile', 'FAIL', 'Wrong role', p, f);
        end
    catch ME
        [p, f] = pr('T02', 'um_createProfile - creates valid trainee profile', 'FAIL', ME.message, p, f);
    end

    % [T03] Create live_trader profile
    try
        liveT = um_createProfile('test_livetrader', 'live_trader');
        if strcmp(liveT.role, 'live_trader')
            [p, f] = pr('T03', 'um_createProfile - creates valid live_trader profile', 'PASS', '', p, f);
        else
            [p, f] = pr('T03', 'um_createProfile - creates valid live_trader profile', 'FAIL', 'Wrong role', p, f);
        end
    catch ME
        [p, f] = pr('T03', 'um_createProfile - creates valid live_trader profile', 'FAIL', ME.message, p, f);
    end

    % [T04] Reject invalid role
    try
        um_createProfile('bad', 'hacker');
        [p, f] = pr('T04', 'um_createProfile - rejects invalid role', 'FAIL', 'Did not throw error', p, f);
    catch ME
        if contains(ME.identifier, 'invalidRole')
            [p, f] = pr('T04', 'um_createProfile - rejects invalid role', 'PASS', '', p, f);
        else
            [p, f] = pr('T04', 'um_createProfile - rejects invalid role', 'FAIL', ME.message, p, f);
        end
    end

    % [T05] Save profile to disk
    try
        ok = um_saveProfile(prof);
        filePath = fullfile(profDir, 'test_trainer.mat');
        if ok && exist(filePath, 'file')
            [p, f] = pr('T05', 'um_saveProfile - saves profile to disk', 'PASS', '', p, f);
        else
            [p, f] = pr('T05', 'um_saveProfile - saves profile to disk', 'FAIL', 'File not created', p, f);
        end
    catch ME
        [p, f] = pr('T05', 'um_saveProfile - saves profile to disk', 'FAIL', ME.message, p, f);
    end

    % [T06] Load profile from disk
    try
        loaded = um_loadProfile('test_trainer');
        if strcmp(loaded.username, 'test_trainer') && strcmp(loaded.role, 'trainer')
            [p, f] = pr('T06', 'um_loadProfile - loads profile from disk', 'PASS', '', p, f);
        else
            [p, f] = pr('T06', 'um_loadProfile - loads profile from disk', 'FAIL', 'Data mismatch', p, f);
        end
    catch ME
        [p, f] = pr('T06', 'um_loadProfile - loads profile from disk', 'FAIL', ME.message, p, f);
    end

    % [T07] Load missing profile returns error
    try
        um_loadProfile('nonexistent_user_xyz');
        [p, f] = pr('T07', 'um_loadProfile - error for missing profile', 'FAIL', 'Did not throw error', p, f);
    catch ME
        if contains(ME.identifier, 'notFound')
            [p, f] = pr('T07', 'um_loadProfile - error for missing profile', 'PASS', '', p, f);
        else
            [p, f] = pr('T07', 'um_loadProfile - error for missing profile', 'FAIL', ME.message, p, f);
        end
    end

    % ==== PERMISSIONS (15 permissions across 3 roles) ====

    % [T08] Trainer has correct permissions
    try
        trainerPerms = {'paper_trade','view_signals','create_strategy','modify_strategy', ...
            'view_portfolio','view_analytics','manage_trainees','approve_trades', ...
            'set_risk_limits','view_all_positions','export_reports','modify_ate','delete_profile'};
        allOk = true;
        for i = 1:length(trainerPerms)
            [ok, ~] = um_isAllowed(prof, trainerPerms{i});
            if ~ok, allOk = false; break; end
        end
        if allOk
            [p, f] = pr('T08', 'um_isAllowed - trainer has correct permissions', 'PASS', '', p, f);
        else
            [p, f] = pr('T08', 'um_isAllowed - trainer has correct permissions', 'FAIL', ...
                sprintf('Failed on: %s', trainerPerms{i}), p, f);
        end
    catch ME
        [p, f] = pr('T08', 'um_isAllowed - trainer has correct permissions', 'FAIL', ME.message, p, f);
    end

    % [T09] Trainee has correct permissions
    try
        traineeYes = {'paper_trade','view_signals','view_portfolio','view_analytics'};
        allOk = true;
        for i = 1:length(traineeYes)
            [ok, ~] = um_isAllowed(trainee, traineeYes{i});
            if ~ok, allOk = false; break; end
        end
        if allOk
            [p, f] = pr('T09', 'um_isAllowed - trainee has correct permissions', 'PASS', '', p, f);
        else
            [p, f] = pr('T09', 'um_isAllowed - trainee has correct permissions', 'FAIL', ...
                sprintf('Should have: %s', traineeYes{i}), p, f);
        end
    catch ME
        [p, f] = pr('T09', 'um_isAllowed - trainee has correct permissions', 'FAIL', ME.message, p, f);
    end

    % [T10] Live trader has correct permissions
    try
        liveYes = {'paper_trade','live_trade','view_signals','create_strategy', ...
            'connect_broker','modify_ate','set_risk_limits','export_reports'};
        allOk = true;
        for i = 1:length(liveYes)
            [ok, ~] = um_isAllowed(liveT, liveYes{i});
            if ~ok, allOk = false; break; end
        end
        if allOk
            [p, f] = pr('T10', 'um_isAllowed - live_trader has correct permissions', 'PASS', '', p, f);
        else
            [p, f] = pr('T10', 'um_isAllowed - live_trader has correct permissions', 'FAIL', ...
                sprintf('Should have: %s', liveYes{i}), p, f);
        end
    catch ME
        [p, f] = pr('T10', 'um_isAllowed - live_trader has correct permissions', 'FAIL', ME.message, p, f);
    end

    % [T11] Trainee cannot live_trade
    try
        [ok, reason] = um_isAllowed(trainee, 'live_trade');
        if ~ok && ~isempty(reason)
            [p, f] = pr('T11', 'um_isAllowed - trainee cannot live_trade', 'PASS', '', p, f);
        else
            [p, f] = pr('T11', 'um_isAllowed - trainee cannot live_trade', 'FAIL', 'Should be denied', p, f);
        end
    catch ME
        [p, f] = pr('T11', 'um_isAllowed - trainee cannot live_trade', 'FAIL', ME.message, p, f);
    end

    % [T12] Trainer cannot live_trade
    try
        [ok, reason] = um_isAllowed(prof, 'live_trade');
        if ~ok && ~isempty(reason)
            [p, f] = pr('T12', 'um_isAllowed - trainer cannot live_trade', 'PASS', '', p, f);
        else
            [p, f] = pr('T12', 'um_isAllowed - trainer cannot live_trade', 'FAIL', 'Should be denied', p, f);
        end
    catch ME
        [p, f] = pr('T12', 'um_isAllowed - trainer cannot live_trade', 'FAIL', ME.message, p, f);
    end

    % ==== RISK LIMITS (6 types) ====

    % [T13] max_position_size enforced
    try
        [ok, ~] = riskLimits_check(trainee, 'max_position_size', 9000);
        [bad, v] = riskLimits_check(trainee, 'max_position_size', 15000);
        if ok && ~bad && contains(v.message, 'violated')
            [p, f] = pr('T13', 'riskLimits_check - max_position_size enforced', 'PASS', '', p, f);
        else
            [p, f] = pr('T13', 'riskLimits_check - max_position_size enforced', 'FAIL', ...
                sprintf('ok=%d bad=%d', ok, bad), p, f);
        end
    catch ME
        [p, f] = pr('T13', 'riskLimits_check - max_position_size enforced', 'FAIL', ME.message, p, f);
    end

    % [T14] max_daily_loss enforced
    try
        [ok, ~] = riskLimits_check(trainee, 'max_daily_loss', 500);
        [bad, ~] = riskLimits_check(trainee, 'max_daily_loss', 2000);
        if ok && ~bad
            [p, f] = pr('T14', 'riskLimits_check - max_daily_loss enforced', 'PASS', '', p, f);
        else
            [p, f] = pr('T14', 'riskLimits_check - max_daily_loss enforced', 'FAIL', ...
                sprintf('ok=%d bad=%d', ok, bad), p, f);
        end
    catch ME
        [p, f] = pr('T14', 'riskLimits_check - max_daily_loss enforced', 'FAIL', ME.message, p, f);
    end

    % [T15] max_total_exposure enforced
    try
        [ok, ~] = riskLimits_check(trainee, 'max_total_exposure', 20000);
        [bad, ~] = riskLimits_check(trainee, 'max_total_exposure', 30000);
        if ok && ~bad
            [p, f] = pr('T15', 'riskLimits_check - max_total_exposure enforced', 'PASS', '', p, f);
        else
            [p, f] = pr('T15', 'riskLimits_check - max_total_exposure enforced', 'FAIL', ...
                sprintf('ok=%d bad=%d', ok, bad), p, f);
        end
    catch ME
        [p, f] = pr('T15', 'riskLimits_check - max_total_exposure enforced', 'FAIL', ME.message, p, f);
    end

    % [T16] max_order_value enforced
    try
        [ok, ~] = riskLimits_check(trainee, 'max_order_value', 4000);
        [bad, ~] = riskLimits_check(trainee, 'max_order_value', 6000);
        if ok && ~bad
            [p, f] = pr('T16', 'riskLimits_check - max_order_value enforced', 'PASS', '', p, f);
        else
            [p, f] = pr('T16', 'riskLimits_check - max_order_value enforced', 'FAIL', ...
                sprintf('ok=%d bad=%d', ok, bad), p, f);
        end
    catch ME
        [p, f] = pr('T16', 'riskLimits_check - max_order_value enforced', 'FAIL', ME.message, p, f);
    end

    % [T17] max_trades_per_day enforced
    try
        [ok, ~] = riskLimits_check(trainee, 'max_trades_per_day', 15);
        [bad, ~] = riskLimits_check(trainee, 'max_trades_per_day', 25);
        if ok && ~bad
            [p, f] = pr('T17', 'riskLimits_check - max_trades_per_day enforced', 'PASS', '', p, f);
        else
            [p, f] = pr('T17', 'riskLimits_check - max_trades_per_day enforced', 'FAIL', ...
                sprintf('ok=%d bad=%d', ok, bad), p, f);
        end
    catch ME
        [p, f] = pr('T17', 'riskLimits_check - max_trades_per_day enforced', 'FAIL', ME.message, p, f);
    end

    % [T18] max_drawdown_pct enforced
    try
        [ok, ~] = riskLimits_check(trainee, 'max_drawdown_pct', 8);
        [bad, ~] = riskLimits_check(trainee, 'max_drawdown_pct', 12);
        if ok && ~bad
            [p, f] = pr('T18', 'riskLimits_check - max_drawdown_pct enforced', 'PASS', '', p, f);
        else
            [p, f] = pr('T18', 'riskLimits_check - max_drawdown_pct enforced', 'FAIL', ...
                sprintf('ok=%d bad=%d', ok, bad), p, f);
        end
    catch ME
        [p, f] = pr('T18', 'riskLimits_check - max_drawdown_pct enforced', 'FAIL', ME.message, p, f);
    end

    % ==== PAPER SIMULATOR ====

    % [T19] Market order fills at current price
    try
        order = struct('symbol', 'AAPL', 'side', 'buy', 'qty', 10, 'type', 'market');
        fill = psim_fill(order, 185.50);
        if fill.filled && fill.fillPrice == 185.50 && fill.fillValue == 1855.00
            [p, f] = pr('T19', 'psim_fill - market order fills at current price', 'PASS', '', p, f);
        else
            [p, f] = pr('T19', 'psim_fill - market order fills at current price', 'FAIL', ...
                sprintf('filled=%d price=%.2f value=%.2f', fill.filled, fill.fillPrice, fill.fillValue), p, f);
        end
    catch ME
        [p, f] = pr('T19', 'psim_fill - market order fills at current price', 'FAIL', ME.message, p, f);
    end

    % [T20] Limit order respects limit price
    try
        buyLimit = struct('symbol','AAPL','side','buy','qty',10,'type','limit','limitPrice',180.00);
        fillNo = psim_fill(buyLimit, 185.50);   % market > limit, should NOT fill
        fillYes = psim_fill(buyLimit, 179.00);  % market < limit, should fill
        if ~fillNo.filled && fillYes.filled && fillYes.fillPrice == 179.00
            [p, f] = pr('T20', 'psim_fill - limit order respects limit price', 'PASS', '', p, f);
        else
            [p, f] = pr('T20', 'psim_fill - limit order respects limit price', 'FAIL', ...
                sprintf('noFill=%d yesFill=%d', fillNo.filled, fillYes.filled), p, f);
        end
    catch ME
        [p, f] = pr('T20', 'psim_fill - limit order respects limit price', 'FAIL', ME.message, p, f);
    end

    % [T21] Portfolio tracks positions correctly
    try
        order1 = struct('symbol','AAPL','side','buy','qty',10,'type','market');
        fill1 = psim_fill(order1, 185.50);
        port = psim_portfolio([], fill1);

        order2 = struct('symbol','MSFT','side','buy','qty',5,'type','market');
        fill2 = psim_fill(order2, 420.00);
        port = psim_portfolio(port, fill2);

        if length(port.positions) == 2 && ...
                port.positions(1).qty == 10 && abs(port.positions(1).avgCost - 185.50) < 0.01 && ...
                port.positions(2).qty == 5 && abs(port.positions(2).avgCost - 420.00) < 0.01 && ...
                abs(port.cash - (1000000 - 1855.00 - 2100.00)) < 0.01
            [p, f] = pr('T21', 'psim_portfolio - tracks positions correctly', 'PASS', '', p, f);
        else
            [p, f] = pr('T21', 'psim_portfolio - tracks positions correctly', 'FAIL', ...
                sprintf('positions=%d cash=%.2f', length(port.positions), port.cash), p, f);
        end
    catch ME
        [p, f] = pr('T21', 'psim_portfolio - tracks positions correctly', 'FAIL', ME.message, p, f);
    end

    % [T22] P&L calculates correctly
    try
        prices = struct('AAPL', 190.00, 'MSFT', 425.00);
        pnl = psim_pnl(port, prices);

        expectedAAPL = 10 * (190.00 - 185.50);  % +45
        expectedMSFT = 5 * (425.00 - 420.00);   % +25
        expectedTotal = expectedAAPL + expectedMSFT;  % +70

        if abs(pnl.unrealized - expectedTotal) < 0.01 && ...
                pnl.totalExposure > 0 && pnl.portfolioValue > 0
            [p, f] = pr('T22', 'psim_pnl - calculates P&L correctly', 'PASS', '', p, f);
        else
            [p, f] = pr('T22', 'psim_pnl - calculates P&L correctly', 'FAIL', ...
                sprintf('unrealized=%.2f expected=%.2f', pnl.unrealized, expectedTotal), p, f);
        end
    catch ME
        [p, f] = pr('T22', 'psim_pnl - calculates P&L correctly', 'FAIL', ME.message, p, f);
    end

    % Clean up test profiles
    cleanTestProfile(profDir, 'test_trainer');
    cleanTestProfile(profDir, 'test_trainee');
    cleanTestProfile(profDir, 'test_livetrader');

    % ---- Summary ----
    fprintf('\n=== RESULTS: %d PASS, %d FAIL ===\n', p, f);
    if f == 0
        fprintf('=== SPRINT S03: COMPLETE ===\n');
    else
        fprintf('=== SPRINT S03: INCOMPLETE - fix failures then re-run ===\n');
    end
end


function cleanTestProfile(profDir, username)
    fp = fullfile(profDir, [username '.mat']);
    if exist(fp, 'file'), delete(fp); end
end


function [passCount, failCount] = pr(id, name, status, detail, passCount, failCount)
    dots = repmat('.', 1, max(1, 60 - length(name)));
    fprintf('[%s] %s %s %s\n', id, name, dots, status);
    if strcmp(status, 'FAIL') && ~isempty(detail)
        fprintf('       FAIL DETAIL: %s\n', detail);
        failCount = failCount + 1;
    elseif strcmp(status, 'PASS')
        passCount = passCount + 1;
    end
end
