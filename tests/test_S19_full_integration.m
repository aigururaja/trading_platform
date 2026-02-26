function test_S19_full_integration()
% TEST_S19_FULL_INTEGRATION Sprint S19 test: Full Integration
%
% 12 sub-tests: Full Trainer workflow, full Trainee session, full
% Live Trader session, cross-role interactions, end-to-end pipelines.

    fprintf('=== SPRINT S19 TEST: Full Integration ===\n');
    fprintf('Sprint: S19\n');
    fprintf('File: tests/test_S19_full_integration.m\n');
    fprintf('Date: %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

    p = 0; f = 0;

    % ---- [T01] Trainer: create profile, dashboard, add strategies ----
    try
        trainer = um_createProfile('head_trainer', 'trainer');
        dash = ui_createDashboard(trainer, struct('headless', true, ...
            'symbols', {{'AAPL', 'MSFT', 'NVDA'}}, 'provider', 'yahooFinance'));
        td = ui_trainerDashboard('create', trainer);

        strat = strat_createStrategy('trainer_rsi_macd', ...
            {'tech_rsi', 'tech_macd'}, [1, 1]);

        profOK = strcmp(trainer.role, 'trainer');
        dashOK = strcmp(dash.state, 'active') && numel(dash.watchlist.symbols) == 3;
        tdOK = numel(fieldnames(td.panels)) == 5;

        if profOK && dashOK && tdOK
            [p, f] = pr('T01', 'Trainer: profile, dashboard, strategies', 'PASS', '', p, f);
        else
            [p, f] = pr('T01', 'Trainer: profile, dashboard, strategies', 'FAIL', ...
                sprintf('prof=%d dash=%d td=%d', profOK, dashOK, tdOK), p, f);
        end
    catch ME
        [p, f] = pr('T01', 'Trainer: profile, dashboard, strategies', 'FAIL', ME.message, p, f);
    end

    % ---- [T02] Trainer: run ATE with signal panel ----
    try
        sp = ui_signalPanel('create', {'tech_rsi', 'fund_earnings'});
        ind.rsi14 = 20; ind.epsGrowth = 25;
        sp = ui_signalPanel('generate', sp, ind, [], 'AAPL');

        pkg = ui_sendToATE('prepare', sp);
        eng = ate_create('trainer_ate', trainer);
        eng = ui_sendToATE('send', pkg, eng);
        eng = ate_setState(eng, 'running');

        [eng, results] = ate_executeBar(eng, ind, [], 'AAPL', 185.00);
        ateOK = numel(results) == 1 && strcmp(results{1}.status, 'filled');
        logOK = numel(eng.tradeLog) == 1;

        if ateOK && logOK
            [p, f] = pr('T02', 'Trainer: ATE with signal panel', 'PASS', '', p, f);
        else
            [p, f] = pr('T02', 'Trainer: ATE with signal panel', 'FAIL', ...
                sprintf('ate=%d log=%d', ateOK, logOK), p, f);
        end
    catch ME
        [p, f] = pr('T02', 'Trainer: ATE with signal panel', 'FAIL', ME.message, p, f);
    end

    % ---- [T03] Trainer: portfolio tracking and P&L ----
    try
        fill.filled = true; fill.symbol = 'AAPL'; fill.side = 'buy';
        fill.qty = results{1}.qty; fill.fillPrice = results{1}.fillPrice;
        fill.fillValue = results{1}.fillValue;
        fill.timestamp = results{1}.timestamp; fill.reason = '';
        port = psim_portfolio([], fill);

        prices = struct('AAPL', 190.00);
        pt = ui_positionsTable('create');
        pt = ui_positionsTable('update', pt, port, prices);

        posOK = pt.summary.numPositions == 1 && pt.summary.totalPnl > 0;
        ec = ui_equityCurve('create', 1000000);
        ec = ui_equityCurve('addSnapshot', ec, pt.summary.totalValue);
        ecOK = numel(ec.values) == 2;

        if posOK && ecOK
            [p, f] = pr('T03', 'Trainer: portfolio tracking and P&L', 'PASS', '', p, f);
        else
            [p, f] = pr('T03', 'Trainer: portfolio tracking and P&L', 'FAIL', ...
                sprintf('pos=%d ec=%d', posOK, ecOK), p, f);
        end
    catch ME
        [p, f] = pr('T03', 'Trainer: portfolio tracking and P&L', 'FAIL', ME.message, p, f);
    end

    % ---- [T04] Trainer: backtest and analytics ----
    try
        rng(42);
        nBars = 60;
        bars.dates = cell(1, nBars);
        base = 180;
        bars.close = zeros(1, nBars); bars.open = zeros(1, nBars);
        bars.high = zeros(1, nBars); bars.low = zeros(1, nBars);
        bars.volume = ones(1, nBars) * 1e6;
        for i = 1:nBars
            bars.dates{i} = datestr(datenum('2025-06-01') + i, 'yyyy-mm-dd');
            base = base + randn * 1.5 + 0.05;
            bars.close(i) = base; bars.open(i) = base - randn*0.3;
            bars.high(i) = max(bars.close(i), bars.open(i)) + abs(randn)*0.3;
            bars.low(i) = min(bars.close(i), bars.open(i)) - abs(randn)*0.3;
        end

        btStrat = strat_createStrategy('bt_rsi', {'tech_rsi'}, [1]);
        bt = pb_backtest(btStrat, bars);
        ts = pb_tearsheet(bt, struct('format', 'struct'));
        csv = pb_exportReport(bt, 'csv');

        btOK = numel(bt.equity) == nBars && isfinite(bt.totalReturn);
        tsOK = isstruct(ts) && isfield(ts, 'metrics');
        csvOK = csv.success && ~isempty(csv.content);

        if btOK && tsOK && csvOK
            [p, f] = pr('T04', 'Trainer: backtest and analytics', 'PASS', '', p, f);
        else
            [p, f] = pr('T04', 'Trainer: backtest and analytics', 'FAIL', ...
                sprintf('bt=%d ts=%d csv=%d', btOK, tsOK, csvOK), p, f);
        end
    catch ME
        [p, f] = pr('T04', 'Trainer: backtest and analytics', 'FAIL', ME.message, p, f);
    end

    % ---- [T05] Trainee: create profile with restrictions ----
    try
        trainee = um_createProfile('student_A', 'trainee');
        tDash = ui_traineeDashboard('create', trainee);
        rest = ui_traineeDashboard('getRestrictions', tDash);

        restOK = ~rest.canLiveTrade && ~rest.canCreateStrategy && ...
            rest.maxPositionSize == 10000;
        [canPaper, ~] = um_isAllowed(trainee, 'paper_trade');
        [canLive, ~]  = um_isAllowed(trainee, 'live_trade');
        permOK = canPaper && ~canLive;

        if restOK && permOK
            [p, f] = pr('T05', 'Trainee: profile with restrictions', 'PASS', '', p, f);
        else
            [p, f] = pr('T05', 'Trainee: profile with restrictions', 'FAIL', ...
                sprintf('rest=%d perm=%d', restOK, permOK), p, f);
        end
    catch ME
        [p, f] = pr('T05', 'Trainee: profile with restrictions', 'FAIL', ME.message, p, f);
    end

    % ---- [T06] Trainee: paper trade through order entry ----
    try
        oe = ui_orderEntry('create', trainee);
        oe = ui_orderEntry('setField', oe, 'symbol', 'MSFT');
        oe = ui_orderEntry('setField', oe, 'side', 'buy');
        oe = ui_orderEntry('setField', oe, 'qty', 5);
        v = ui_orderEntry('validate', oe);
        order = ui_orderEntry('buildOrder', oe);
        conf = ui_confirmLive('create', order, trainee);

        validOK = v.valid;
        paperAutoOK = strcmp(conf.state, 'approved') && ~conf.requiresConfirm;

        r = broker('placeOrder', 'alpaca', trainee, ...
            struct('symbol','MSFT','side','buy','qty',5,'type','market'), 420.00);
        brokerOK = strcmp(r.status, 'filled') && strcmp(r.mode, 'paper');

        if validOK && paperAutoOK && brokerOK
            [p, f] = pr('T06', 'Trainee: paper trade through order entry', 'PASS', '', p, f);
        else
            [p, f] = pr('T06', 'Trainee: paper trade through order entry', 'FAIL', ...
                sprintf('valid=%d paper=%d broker=%d', validOK, paperAutoOK, brokerOK), p, f);
        end
    catch ME
        [p, f] = pr('T06', 'Trainee: paper trade through order entry', 'FAIL', ME.message, p, f);
    end

    % ---- [T07] Trainee: learning mode and readiness ----
    try
        lm = ui_learningMode('create', trainee);
        lm = ui_learningMode('addExercise', lm, 'RSI Basics', 'signals');
        lm = ui_learningMode('addExercise', lm, 'MACD Cross', 'signals');
        lm = ui_learningMode('addExercise', lm, 'Risk Sizing', 'risk');
        lm = ui_learningMode('completeExercise', lm, 'RSI Basics', 80);
        lm = ui_learningMode('completeExercise', lm, 'MACD Cross', 75);
        lm = ui_learningMode('completeExercise', lm, 'Risk Sizing', 85);

        ready = ui_learningMode('isReady', lm);
        readyOK = ready.ready && ready.avgScore == 80;

        if readyOK
            [p, f] = pr('T07', 'Trainee: learning mode and readiness', 'PASS', '', p, f);
        else
            [p, f] = pr('T07', 'Trainee: learning mode and readiness', 'FAIL', ...
                sprintf('ready=%d avg=%.1f', ready.ready, ready.avgScore), p, f);
        end
    catch ME
        [p, f] = pr('T07', 'Trainee: learning mode and readiness', 'FAIL', ME.message, p, f);
    end

    % ---- [T08] Trainee: live trade blocked ----
    try
        liveBlocked = false;
        try
            broker('placeOrder', 'alpaca', trainee, ...
                struct('symbol','AAPL','side','buy','qty',1,'type','market'), ...
                185.00, 'live');
        catch
            liveBlocked = true;
        end

        oeBlock = false;
        try
            oeLive = ui_orderEntry('create', trainee);
            ui_orderEntry('setField', oeLive, 'mode', 'live');
        catch
            oeBlock = true;
        end

        if liveBlocked && oeBlock
            [p, f] = pr('T08', 'Trainee: live trade blocked', 'PASS', '', p, f);
        else
            [p, f] = pr('T08', 'Trainee: live trade blocked', 'FAIL', ...
                sprintf('broker=%d oe=%d', liveBlocked, oeBlock), p, f);
        end
    catch ME
        [p, f] = pr('T08', 'Trainee: live trade blocked', 'FAIL', ME.message, p, f);
    end

    % ---- [T09] Live Trader: paper and live order entry ----
    try
        liveTrader = um_createProfile('pro_trader', 'live_trader');

        % Paper order
        oePaper = ui_orderEntry('create', liveTrader);
        oePaper = ui_orderEntry('setField', oePaper, 'symbol', 'SPY');
        oePaper = ui_orderEntry('setField', oePaper, 'qty', 10);
        paperOrder = ui_orderEntry('buildOrder', oePaper);
        confP = ui_confirmLive('create', paperOrder, liveTrader);
        paperOK = strcmp(confP.state, 'approved');

        % Live order requires confirmation
        oeLive = ui_orderEntry('create', liveTrader);
        oeLive = ui_orderEntry('setField', oeLive, 'symbol', 'SPY');
        oeLive = ui_orderEntry('setField', oeLive, 'qty', 10);
        oeLive = ui_orderEntry('setField', oeLive, 'mode', 'live');
        liveOrder = ui_orderEntry('buildOrder', oeLive);
        confL = ui_confirmLive('create', liveOrder, liveTrader);
        liveOK = strcmp(confL.state, 'pending') && confL.requiresConfirm;

        confL = ui_confirmLive('approve', confL);
        approveOK = strcmp(confL.state, 'approved');

        if paperOK && liveOK && approveOK
            [p, f] = pr('T09', 'Live Trader: paper and live order entry', 'PASS', '', p, f);
        else
            [p, f] = pr('T09', 'Live Trader: paper and live order entry', 'FAIL', ...
                sprintf('paper=%d live=%d appr=%d', paperOK, liveOK, approveOK), p, f);
        end
    catch ME
        [p, f] = pr('T09', 'Live Trader: paper and live order entry', 'FAIL', ME.message, p, f);
    end

    % ---- [T10] Live Trader: multi-broker execution ----
    try
        order = struct('symbol', 'AAPL', 'side', 'buy', 'qty', 5, 'type', 'market');
        brokers = {'alpaca', 'schwab', 'ibkr', 'tradier', 'etrade'};
        allFilled = true;

        for i = 1:numel(brokers)
            r = broker('placeOrder', brokers{i}, liveTrader, order, 185.00);
            if ~strcmp(r.status, 'filled')
                allFilled = false; break;
            end
        end

        if allFilled
            [p, f] = pr('T10', 'Live Trader: multi-broker execution', 'PASS', '', p, f);
        else
            [p, f] = pr('T10', 'Live Trader: multi-broker execution', 'FAIL', 'Not all filled', p, f);
        end
    catch ME
        [p, f] = pr('T10', 'Live Trader: multi-broker execution', 'FAIL', ME.message, p, f);
    end

    % ---- [T11] Trainer-Trainee interaction: approval queue ----
    try
        td2 = ui_trainerDashboard('create', trainer);
        td2 = ui_trainerDashboard('addTrainee', td2, trainee);

        aq = ui_approvalQueue('create', trainer);
        subOrder = struct('symbol', 'NVDA', 'side', 'buy', 'qty', 3);
        aq = ui_approvalQueue('submit', aq, subOrder, 'student_A', 'order');

        pending = ui_approvalQueue('getPending', aq);
        pendOK = numel(pending) == 1 && strcmp(pending{1}.trainee, 'student_A');

        aq = ui_approvalQueue('approve', aq, 1);
        hist = ui_approvalQueue('getHistory', aq);
        histOK = numel(hist) == 1 && strcmp(hist{1}.status, 'approved');

        if pendOK && histOK
            [p, f] = pr('T11', 'Trainer-Trainee: approval queue flow', 'PASS', '', p, f);
        else
            [p, f] = pr('T11', 'Trainer-Trainee: approval queue flow', 'FAIL', ...
                sprintf('pend=%d hist=%d', pendOK, histOK), p, f);
        end
    catch ME
        [p, f] = pr('T11', 'Trainer-Trainee: approval queue flow', 'FAIL', ME.message, p, f);
    end

    % ---- [T12] End-to-end: signals -> strategy -> ATE -> portfolio -> analytics ----
    try
        % Create signals + strategy
        e2eStrat = strat_createStrategy('e2e_full', ...
            {'tech_rsi', 'fund_earnings', 'macro_gdp_growth'}, [1, 1, 1]);

        % Run ATE
        e2eEng = ate_create('e2e_test', trainer, struct('defaultQty', 50));
        e2eEng = ate_addStrategy(e2eEng, e2eStrat);
        e2eEng = ate_setState(e2eEng, 'running');

        e2eInd.rsi14 = 18; e2eInd.epsGrowth = 30; e2eInd.gdpGrowth = 4.5;
        [e2eEng, e2eR] = ate_executeBar(e2eEng, e2eInd, [], 'NVDA', 900.00);
        tradeOK = numel(e2eR) == 1 && strcmp(e2eR{1}.status, 'filled');

        % Portfolio
        e2eFill.filled = true; e2eFill.symbol = 'NVDA'; e2eFill.side = 'buy';
        e2eFill.qty = e2eR{1}.qty; e2eFill.fillPrice = e2eR{1}.fillPrice;
        e2eFill.fillValue = e2eR{1}.fillValue;
        e2eFill.timestamp = e2eR{1}.timestamp; e2eFill.reason = '';
        e2ePort = psim_portfolio([], e2eFill);
        e2ePnl = psim_pnl(e2ePort, struct('NVDA', 920));
        pnlOK = e2ePnl.unrealized > 0;

        % Status + trade log
        st = ate_getStatus(e2eEng);
        stOK = st.numTrades == 1 && strcmp(st.state, 'running');

        % Signal quality recording
        sig = makeSignal('tech_rsi', 'NVDA');
        sig.direction = 'buy'; sig.strength = 0.8;
        sq = ui_signalQuality('create');
        sq = ui_signalQuality('record', sq, sig, 'correct');
        sqOK = sq.metrics.tech_rsi.hitRate == 1.0;

        if tradeOK && pnlOK && stOK && sqOK
            [p, f] = pr('T12', 'E2E: signals->ATE->portfolio->analytics', 'PASS', '', p, f);
        else
            [p, f] = pr('T12', 'E2E: signals->ATE->portfolio->analytics', 'FAIL', ...
                sprintf('trade=%d pnl=%d st=%d sq=%d', tradeOK, pnlOK, stOK, sqOK), p, f);
        end
    catch ME
        [p, f] = pr('T12', 'E2E: signals->ATE->portfolio->analytics', 'FAIL', ME.message, p, f);
    end

    % ---- Summary ----
    fprintf('\n=== RESULTS: %d PASS, %d FAIL ===\n', p, f);
    if f == 0
        fprintf('=== SPRINT S19: COMPLETE ===\n');
    else
        fprintf('=== SPRINT S19: INCOMPLETE - fix failures then re-run ===\n');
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
