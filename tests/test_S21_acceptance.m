function test_S21_acceptance()
% TEST_S21_ACCEPTANCE Sprint S21 test: Acceptance & Security Audit
%
% 12 sub-tests: Full role workflows, credential audit, role bypass,
% permission matrix, risk limits, file integrity, clean startup.

    fprintf('=== SPRINT S21 TEST: Acceptance ===\n');
    fprintf('Sprint: S21\n');
    fprintf('File: tests/test_S21_acceptance.m\n');
    fprintf('Date: %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

    p = 0; f = 0;

    % ---- [T01] Trainer full acceptance workflow ----
    try
        trainer = um_createProfile('acc_trainer', 'trainer');

        % Dashboard + watchlist
        dash = ui_createDashboard(trainer, struct('headless', true, ...
            'symbols', {{'AAPL', 'MSFT'}}, 'provider', 'yahooFinance'));
        dashOK = strcmp(dash.state, 'active');

        % Trainer dashboard
        td = ui_trainerDashboard('create', trainer);
        tdOK = numel(fieldnames(td.panels)) == 5;

        % Strategy + ATE (paper only)
        strat = strat_createStrategy('acc_rsi_macd', {'tech_rsi', 'tech_macd'}, [1, 1]);
        eng = ate_create('acc_eng', trainer);
        eng = ate_addStrategy(eng, strat);
        eng = ate_setState(eng, 'running');

        ind.rsi14 = 20; ind.macd_hist = -2; ind.currentPrice = 185;
        ind.sma20 = 180; ind.sma50 = 178; ind.stdDev = 3;
        prev = ind; prev.rsi14 = 45; prev.macd_hist = -1;
        [eng, res] = ate_executeBar(eng, ind, prev, 'AAPL', 185);
        ateOK = numel(res) >= 1 && strcmp(res{1}.status, 'filled') && strcmp(res{1}.mode, 'paper');

        % Analytics
        rng(42);
        bars = genBars(60, 180);
        bt = pb_backtest(strat, bars);
        ts = pb_tearsheet(bt, struct('format', 'struct'));
        csv = pb_exportReport(bt, 'csv');
        anaOK = isfield(ts, 'metrics') && csv.success;

        if dashOK && tdOK && ateOK && anaOK
            [p, f] = pr('T01', 'Trainer full acceptance workflow', 'PASS', '', p, f);
        else
            [p, f] = pr('T01', 'Trainer full acceptance workflow', 'FAIL', ...
                sprintf('dash=%d td=%d ate=%d ana=%d', dashOK, tdOK, ateOK, anaOK), p, f);
        end
    catch ME
        [p, f] = pr('T01', 'Trainer full acceptance workflow', 'FAIL', ME.message, p, f);
    end

    % ---- [T02] Trainee full acceptance workflow ----
    try
        trainee = um_createProfile('acc_trainee', 'trainee');

        % Trainee dashboard
        tDash = ui_traineeDashboard('create', trainee);
        rest = ui_traineeDashboard('getRestrictions', tDash);
        restOK = ~rest.canLiveTrade && ~rest.canCreateStrategy;

        % Paper trade through order entry
        oe = ui_orderEntry('create', trainee);
        oe = ui_orderEntry('setField', oe, 'symbol', 'MSFT');
        oe = ui_orderEntry('setField', oe, 'side', 'buy');
        oe = ui_orderEntry('setField', oe, 'qty', 5);
        v = ui_orderEntry('validate', oe);
        order = ui_orderEntry('buildOrder', oe);
        conf = ui_confirmLive('create', order, trainee);
        paperOK = v.valid && strcmp(conf.state, 'approved') && ~conf.requiresConfirm;

        % Learning mode
        lm = ui_learningMode('create', trainee);
        lm = ui_learningMode('addExercise', lm, 'RSI', 'signals');
        lm = ui_learningMode('addExercise', lm, 'MACD', 'signals');
        lm = ui_learningMode('addExercise', lm, 'Risk', 'risk');
        lm = ui_learningMode('completeExercise', lm, 'RSI', 85);
        lm = ui_learningMode('completeExercise', lm, 'MACD', 75);
        lm = ui_learningMode('completeExercise', lm, 'Risk', 90);
        ready = ui_learningMode('isReady', lm);
        learnOK = ready.ready;

        % Live blocked
        liveBlocked = false;
        try
            broker('placeOrder', 'alpaca', trainee, ...
                struct('symbol','AAPL','side','buy','qty',1,'type','market'), 185, 'live');
        catch
            liveBlocked = true;
        end

        if restOK && paperOK && learnOK && liveBlocked
            [p, f] = pr('T02', 'Trainee full acceptance workflow', 'PASS', '', p, f);
        else
            [p, f] = pr('T02', 'Trainee full acceptance workflow', 'FAIL', ...
                sprintf('rest=%d paper=%d learn=%d blocked=%d', restOK, paperOK, learnOK, liveBlocked), p, f);
        end
    catch ME
        [p, f] = pr('T02', 'Trainee full acceptance workflow', 'FAIL', ME.message, p, f);
    end

    % ---- [T03] Live Trader full acceptance workflow ----
    try
        lt = um_createProfile('acc_live', 'live_trader');

        % Paper order via all 5 brokers
        allBrokers = {'alpaca', 'schwab', 'ibkr', 'tradier', 'etrade'};
        order = struct('symbol', 'SPY', 'side', 'buy', 'qty', 5, 'type', 'market');
        brokerOK = true;
        for bi = 1:numel(allBrokers)
            r = broker('placeOrder', allBrokers{bi}, lt, order, 510);
            if ~strcmp(r.status, 'filled') || ~strcmp(r.mode, 'paper')
                brokerOK = false; break;
            end
        end

        % Live order requires confirmation dialog
        oeLive = ui_orderEntry('create', lt);
        oeLive = ui_orderEntry('setField', oeLive, 'symbol', 'SPY');
        oeLive = ui_orderEntry('setField', oeLive, 'qty', 10);
        oeLive = ui_orderEntry('setField', oeLive, 'mode', 'live');
        liveOrder = ui_orderEntry('buildOrder', oeLive);
        confL = ui_confirmLive('create', liveOrder, lt);
        confOK = confL.requiresConfirm && strcmp(confL.state, 'pending');
        confL = ui_confirmLive('approve', confL);
        approveOK = strcmp(confL.state, 'approved');

        % Account query
        acct = broker('getAccount', 'alpaca', lt);
        acctOK = isfield(acct, 'buyingPower') && acct.buyingPower > 0;

        if brokerOK && confOK && approveOK && acctOK
            [p, f] = pr('T03', 'Live Trader full acceptance workflow', 'PASS', '', p, f);
        else
            [p, f] = pr('T03', 'Live Trader full acceptance workflow', 'FAIL', ...
                sprintf('broker=%d conf=%d appr=%d acct=%d', brokerOK, confOK, approveOK, acctOK), p, f);
        end
    catch ME
        [p, f] = pr('T03', 'Live Trader full acceptance workflow', 'FAIL', ME.message, p, f);
    end

    % ---- [T04] Cross-role: trainer manages trainee, approval queue ----
    try
        tr4 = um_createProfile('acc_mgr', 'trainer');
        te4 = um_createProfile('acc_stu', 'trainee');

        td4 = ui_trainerDashboard('create', tr4);
        td4 = ui_trainerDashboard('addTrainee', td4, te4);
        traineeList = ui_trainerDashboard('getTrainees', td4);
        addOK = numel(traineeList) == 1;

        aq = ui_approvalQueue('create', tr4);
        aq = ui_approvalQueue('submit', aq, struct('symbol','AAPL','side','buy','qty',2), 'acc_stu', 'order');
        pending = ui_approvalQueue('getPending', aq);
        pendOK = numel(pending) == 1;

        aq = ui_approvalQueue('approve', aq, 1);
        hist = ui_approvalQueue('getHistory', aq);
        histOK = numel(hist) == 1 && strcmp(hist{1}.status, 'approved');

        % Trainee cannot create trainer dashboard
        traineeBlocked = false;
        try
            ui_trainerDashboard('create', te4);
        catch
            traineeBlocked = true;
        end

        if addOK && pendOK && histOK && traineeBlocked
            [p, f] = pr('T04', 'Cross-role: trainer-trainee interaction', 'PASS', '', p, f);
        else
            [p, f] = pr('T04', 'Cross-role: trainer-trainee interaction', 'FAIL', ...
                sprintf('add=%d pend=%d hist=%d block=%d', addOK, pendOK, histOK, traineeBlocked), p, f);
        end
    catch ME
        [p, f] = pr('T04', 'Cross-role: trainer-trainee interaction', 'FAIL', ME.message, p, f);
    end

    % ---- [T05] Credential audit: no hardcoded API keys in source ----
    try
        projectRoot = fileparts(fileparts(mfilename('fullpath')));
        mFiles = dir(fullfile(projectRoot, '**', '*.m'));
        foundSecrets = {};

        % Patterns that indicate hardcoded credential VALUES (not header names)
        % Look for actual key assignments like apiKey = 'PK...' or secret = 'SK...'
        patterns = { ...
            'apiKey\s*=\s*''PK[A-Za-z0-9]{10,}', ...        % Alpaca key value
            'apiSecret\s*=\s*''[A-Za-z0-9]{10,}', ...       % Alpaca secret value
            'password\s*=\s*''[A-Za-z0-9]{8,}', ...         % hardcoded password
            'bearer_token\s*=\s*''[A-Za-z0-9]{10,}', ...    % hardcoded bearer token
            'client_secret\s*=\s*''[A-Za-z0-9]{10,}', ...   % OAuth client secret
            'access_token\s*=\s*''[A-Za-z0-9]{10,}'};

        for fi = 1:numel(mFiles)
            fpath = fullfile(mFiles(fi).folder, mFiles(fi).name);
            content = fileread(fpath);
            for pi = 1:numel(patterns)
                if ~isempty(regexp(content, patterns{pi}, 'once'))
                    foundSecrets{end+1} = [mFiles(fi).name ': ' patterns{pi}]; %#ok<AGROW>
                end
            end
        end

        if isempty(foundSecrets)
            [p, f] = pr('T05', 'Credential audit: no hardcoded secrets', 'PASS', '', p, f);
        else
            [p, f] = pr('T05', 'Credential audit: no hardcoded secrets', 'FAIL', ...
                sprintf('Found %d matches: %s', numel(foundSecrets), strjoin(foundSecrets, '; ')), p, f);
        end
    catch ME
        [p, f] = pr('T05', 'Credential audit', 'FAIL', ME.message, p, f);
    end

    % ---- [T06] Paper mode default: all brokers default to paper ----
    try
        lt6 = um_createProfile('acc_paper_chk', 'live_trader');
        allBrokers = {'alpaca', 'schwab', 'ibkr', 'tradier', 'etrade'};
        order6 = struct('symbol', 'AAPL', 'side', 'buy', 'qty', 1, 'type', 'market');
        allPaper = true;
        for bi = 1:numel(allBrokers)
            r = broker('placeOrder', allBrokers{bi}, lt6, order6, 185);
            if ~strcmp(r.mode, 'paper')
                allPaper = false; break;
            end
        end

        if allPaper
            [p, f] = pr('T06', 'Paper mode default for all 5 brokers', 'PASS', '', p, f);
        else
            [p, f] = pr('T06', 'Paper mode default for all 5 brokers', 'FAIL', ...
                sprintf('Broker %s not paper', allBrokers{bi}), p, f);
        end
    catch ME
        [p, f] = pr('T06', 'Paper mode default for all 5 brokers', 'FAIL', ME.message, p, f);
    end

    % ---- [T07] Role bypass: permission escalation prevention ----
    try
        trainer7 = um_createProfile('acc_tr7', 'trainer');
        trainee7 = um_createProfile('acc_te7', 'trainee');
        lt7 = um_createProfile('acc_lt7', 'live_trader');

        % Trainer: can't go live
        trainerLiveBlocked = false;
        try
            broker('placeOrder', 'alpaca', trainer7, ...
                struct('symbol','AAPL','side','buy','qty',1,'type','market'), 185, 'live');
        catch
            trainerLiveBlocked = true;
        end

        % Trainee: can't go live
        traineeLiveBlocked = false;
        try
            broker('placeOrder', 'alpaca', trainee7, ...
                struct('symbol','AAPL','side','buy','qty',1,'type','market'), 185, 'live');
        catch
            traineeLiveBlocked = true;
        end

        % Trainee: can't create strategy
        [canCreate, ~] = um_isAllowed(trainee7, 'create_strategy');
        createBlocked = ~canCreate;

        % Live trader: can't manage trainees
        [canManage, ~] = um_isAllowed(lt7, 'manage_trainees');
        manageBlocked = ~canManage;

        % Live trader: can't approve trades
        [canApprove, ~] = um_isAllowed(lt7, 'approve_trades');
        approveBlocked = ~canApprove;

        % Trainee: can't connect broker
        [canConnect, ~] = um_isAllowed(trainee7, 'connect_broker');
        connectBlocked = ~canConnect;

        allBlocked = trainerLiveBlocked && traineeLiveBlocked && ...
            createBlocked && manageBlocked && approveBlocked && connectBlocked;

        if allBlocked
            [p, f] = pr('T07', 'Role bypass: escalation prevention (6 checks)', 'PASS', '', p, f);
        else
            [p, f] = pr('T07', 'Role bypass: escalation prevention', 'FAIL', ...
                sprintf('trL=%d teL=%d crt=%d mgr=%d apr=%d con=%d', ...
                trainerLiveBlocked, traineeLiveBlocked, createBlocked, ...
                manageBlocked, approveBlocked, connectBlocked), p, f);
        end
    catch ME
        [p, f] = pr('T07', 'Role bypass: escalation prevention', 'FAIL', ME.message, p, f);
    end

    % ---- [T08] Full 15-permission matrix across 3 roles ----
    try
        tr8 = um_createProfile('perm_tr', 'trainer');
        te8 = um_createProfile('perm_te', 'trainee');
        lt8 = um_createProfile('perm_lt', 'live_trader');

        % Expected permission matrix: {permName, trainer, trainee, live_trader}
        expected = {
            'paper_trade',       true,  true,  true;
            'live_trade',        false, false, true;
            'view_signals',      true,  true,  true;
            'create_strategy',   true,  false, true;
            'modify_strategy',   true,  false, true;
            'view_portfolio',    true,  true,  true;
            'view_analytics',    true,  true,  true;
            'manage_trainees',   true,  false, false;
            'approve_trades',    true,  false, false;
            'set_risk_limits',   true,  false, true;
            'view_all_positions', true, false, true;
            'export_reports',    true,  false, true;
            'connect_broker',    false, false, true;
            'modify_ate',        true,  false, true;
            'delete_profile',    true,  false, false;
        };

        mismatches = {};
        for i = 1:size(expected, 1)
            perm = expected{i, 1};
            [a1, ~] = um_isAllowed(tr8, perm);
            [a2, ~] = um_isAllowed(te8, perm);
            [a3, ~] = um_isAllowed(lt8, perm);
            if a1 ~= expected{i, 2}
                mismatches{end+1} = sprintf('trainer.%s', perm); %#ok<AGROW>
            end
            if a2 ~= expected{i, 3}
                mismatches{end+1} = sprintf('trainee.%s', perm); %#ok<AGROW>
            end
            if a3 ~= expected{i, 4}
                mismatches{end+1} = sprintf('live_trader.%s', perm); %#ok<AGROW>
            end
        end

        if isempty(mismatches)
            [p, f] = pr('T08', 'Permission matrix: 15 perms x 3 roles (45 checks)', 'PASS', '', p, f);
        else
            [p, f] = pr('T08', 'Permission matrix audit', 'FAIL', ...
                sprintf('%d mismatches: %s', numel(mismatches), strjoin(mismatches, ', ')), p, f);
        end
    catch ME
        [p, f] = pr('T08', 'Permission matrix audit', 'FAIL', ME.message, p, f);
    end

    % ---- [T09] Risk limits: all 6 types enforced per role ----
    try
        tr9 = um_createProfile('risk_tr', 'trainer');
        te9 = um_createProfile('risk_te', 'trainee');
        lt9 = um_createProfile('risk_lt', 'live_trader');

        limitTypes = {'max_position_size', 'max_daily_loss', 'max_total_exposure', ...
            'max_order_value', 'max_trades_per_day', 'max_drawdown_pct'};

        riskOK = true;
        failDetail = '';
        for li = 1:numel(limitTypes)
            lt_name = limitTypes{li};
            % Each profile should have this limit
            for ri = 1:3
                switch ri
                    case 1, prof = tr9; rname = 'trainer';
                    case 2, prof = te9; rname = 'trainee';
                    case 3, prof = lt9; rname = 'live_trader';
                end
                if ~isfield(prof.riskLimits, lt_name)
                    riskOK = false;
                    failDetail = sprintf('Missing %s.%s', rname, lt_name);
                    break;
                end
                limitVal = prof.riskLimits.(lt_name);

                % Test: value at limit passes
                [ok1, ~] = riskLimits_check(prof, lt_name, limitVal);
                % Test: value over limit fails
                [ok2, v2] = riskLimits_check(prof, lt_name, limitVal + 1);
                if ~ok1 || ok2
                    riskOK = false;
                    failDetail = sprintf('%s.%s: atLimit=%d overLimit=%d', rname, lt_name, ok1, ok2);
                    break;
                end
            end
            if ~riskOK, break; end
        end

        % Verify trainee limits are stricter than trainer
        strictOK = te9.riskLimits.max_position_size < tr9.riskLimits.max_position_size && ...
            te9.riskLimits.max_daily_loss < tr9.riskLimits.max_daily_loss && ...
            te9.riskLimits.max_order_value < tr9.riskLimits.max_order_value;

        if riskOK && strictOK
            [p, f] = pr('T09', 'Risk limits: 6 types x 3 roles (36 checks)', 'PASS', '', p, f);
        else
            [p, f] = pr('T09', 'Risk limits enforcement', 'FAIL', ...
                sprintf('riskOK=%d strict=%d %s', riskOK, strictOK, failDetail), p, f);
        end
    catch ME
        [p, f] = pr('T09', 'Risk limits enforcement', 'FAIL', ME.message, p, f);
    end

    % ---- [T10] All 21 sprint test files exist ----
    try
        projectRoot = fileparts(fileparts(mfilename('fullpath')));
        testDir = fullfile(projectRoot, 'tests');
        expectedTests = {
            'test_S01_python_bridge.m', 'test_S02_data_layer.m', ...
            'test_S03_user_management.m', 'test_S04_broker_alpaca.m', ...
            'test_S05_technical_signals.m', 'test_S06_stat_fundamental_signals.m', ...
            'test_S07_ml_macro_signals.m', 'test_S08_strategy_combiner.m', ...
            'test_S09_ate_core.m', 'test_S10_ate_routing.m', ...
            'test_S11_ate_integration.m', 'test_S12_core_dashboard.m', ...
            'test_S13_order_position_ui.m', 'test_S14_signal_suggestion_panel.m', ...
            'test_S15_trainer_trainee_ui.m', 'test_S16_schwab_ibkr.m', ...
            'test_S17_tradier_etrade.m', 'test_S18_portfolio_analytics.m', ...
            'test_S19_full_integration.m', 'test_S20_performance.m', ...
            'test_S21_acceptance.m'};

        missing = {};
        for i = 1:numel(expectedTests)
            if ~exist(fullfile(testDir, expectedTests{i}), 'file')
                missing{end+1} = expectedTests{i}; %#ok<AGROW>
            end
        end

        if isempty(missing)
            [p, f] = pr('T10', sprintf('All 21 sprint test files exist'), 'PASS', '', p, f);
        else
            [p, f] = pr('T10', 'Sprint test files', 'FAIL', ...
                sprintf('Missing: %s', strjoin(missing, ', ')), p, f);
        end
    catch ME
        [p, f] = pr('T10', 'Sprint test files', 'FAIL', ME.message, p, f);
    end

    % ---- [T11] Critical source modules exist ----
    try
        projectRoot = fileparts(fileparts(mfilename('fullpath')));
        criticalFiles = {
            'config/config.m', 'run_test.m', ...
            'bridge/pb_indicators.m', 'utils/pySetup.m', ...
            'connectivity/dataProvider.m', 'connectivity/broker.m', ...
            'user_mgmt/um_createProfile.m', 'user_mgmt/um_isAllowed.m', ...
            'user_mgmt/riskLimits_check.m', ...
            'paper_sim/psim_fill.m', 'paper_sim/psim_portfolio.m', 'paper_sim/psim_pnl.m', ...
            'signals/makeSignal.m', 'signals/sf_dispatch.m', ...
            'strategy/strat_createStrategy.m', 'strategy/strat_evaluate.m', ...
            'ate/ate_create.m', 'ate/ate_executeBar.m', 'ate/ate_getStatus.m', ...
            'analytics/pb_backtest.m', 'analytics/pb_tearsheet.m', ...
            'analytics/pb_optimize.m', 'analytics/pb_efficientFrontier.m', ...
            'analytics/pb_exportReport.m', ...
            'ui/ui_createDashboard.m', 'ui/ui_priceChart.m', ...
            'ui/ui_orderEntry.m', 'ui/ui_trainerDashboard.m', ...
            'connectivity/brokers/alpaca/alp_placeOrder.m', ...
            'connectivity/brokers/schwab/schwab_placeOrder.m', ...
            'connectivity/brokers/ibkr/ibkr_placeOrder.m', ...
            'connectivity/brokers/tradier/tradier_placeOrder.m', ...
            'connectivity/brokers/etrade/etrade_placeOrder.m'};

        missing = {};
        for i = 1:numel(criticalFiles)
            fpath = fullfile(projectRoot, strrep(criticalFiles{i}, '/', filesep));
            if ~exist(fpath, 'file')
                missing{end+1} = criticalFiles{i}; %#ok<AGROW>
            end
        end

        if isempty(missing)
            [p, f] = pr('T11', sprintf('All %d critical source modules exist', numel(criticalFiles)), 'PASS', '', p, f);
        else
            [p, f] = pr('T11', 'Critical source modules', 'FAIL', ...
                sprintf('Missing %d: %s', numel(missing), strjoin(missing, ', ')), p, f);
        end
    catch ME
        [p, f] = pr('T11', 'Critical source modules', 'FAIL', ME.message, p, f);
    end

    % ---- [T12] Clean startup: config, paths, no errors ----
    try
        projectRoot = fileparts(fileparts(mfilename('fullpath')));
        addpath(genpath(projectRoot));

        % Config loads
        cfg = config();
        cfgOK = isfield(cfg, 'projectRoot') && isfield(cfg, 'pythonPath');

        % Create all 3 role profiles (no errors)
        p1 = um_createProfile('clean_tr', 'trainer');
        p2 = um_createProfile('clean_te', 'trainee');
        p3 = um_createProfile('clean_lt', 'live_trader');
        profOK = strcmp(p1.role, 'trainer') && strcmp(p2.role, 'trainee') && ...
            strcmp(p3.role, 'live_trader');

        % Invalid role rejected
        invalidRejected = false;
        try
            um_createProfile('bad', 'admin');
        catch
            invalidRejected = true;
        end

        % Signal factory works
        sig = makeSignal('test_signal', 'AAPL');
        sigOK = strcmp(sig.name, 'test_signal') && strcmp(sig.symbol, 'AAPL');

        % Broker dispatcher routes all 5
        brokerNames = {'alpaca', 'schwab', 'ibkr', 'tradier', 'etrade'};
        brokerOK = true;
        for i = 1:numel(brokerNames)
            acct = broker('getAccount', brokerNames{i}, p3);
            if ~isfield(acct, 'buyingPower')
                brokerOK = false; break;
            end
        end

        allOK = cfgOK && profOK && invalidRejected && sigOK && brokerOK;
        if allOK
            [p, f] = pr('T12', 'Clean startup: config, profiles, signals, brokers', 'PASS', '', p, f);
        else
            [p, f] = pr('T12', 'Clean startup validation', 'FAIL', ...
                sprintf('cfg=%d prof=%d inv=%d sig=%d brk=%d', ...
                cfgOK, profOK, invalidRejected, sigOK, brokerOK), p, f);
        end
    catch ME
        [p, f] = pr('T12', 'Clean startup validation', 'FAIL', ME.message, p, f);
    end

    % ---- Summary ----
    fprintf('\n=== RESULTS: %d PASS, %d FAIL ===\n', p, f);
    if f == 0
        fprintf('=== SPRINT S21: COMPLETE ===\n');
        fprintf('=== ALL SPRINTS (S01-S21) COMPLETE — PLATFORM ACCEPTED ===\n');
    else
        fprintf('=== SPRINT S21: INCOMPLETE - fix failures then re-run ===\n');
    end
end


function bars = genBars(nBars, basePrice)
    bars.dates = cell(1, nBars);
    bars.close = zeros(1, nBars); bars.open = zeros(1, nBars);
    bars.high = zeros(1, nBars); bars.low = zeros(1, nBars);
    bars.volume = ones(1, nBars) * 1e6;
    base = basePrice;
    for i = 1:nBars
        bars.dates{i} = datestr(datenum('2025-01-01') + i, 'yyyy-mm-dd');
        base = base + randn * 1.5 + 0.05;
        bars.close(i) = base; bars.open(i) = base - randn*0.3;
        bars.high(i) = max(bars.close(i), bars.open(i)) + abs(randn)*0.3;
        bars.low(i) = min(bars.close(i), bars.open(i)) - abs(randn)*0.3;
    end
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
