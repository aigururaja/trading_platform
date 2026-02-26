function test_S13_order_position_ui()
% TEST_S13_ORDER_POSITION_UI Sprint S13 test: Order Entry, Positions, Equity, Stop
%
% 8 sub-tests: order entry form, validation, CONFIRM LIVE dialog,
% positions table, equity curve, stop button, role enforcement, full flow.

    fprintf('=== SPRINT S13 TEST: Order & Position UI ===\n');
    fprintf('Sprint: S13\n');
    fprintf('File: tests/test_S13_order_position_ui.m\n');
    fprintf('Date: %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

    p = 0; f = 0;

    trainerProfile = um_createProfile('test_trainer', 'trainer');
    liveProfile    = um_createProfile('test_live', 'live_trader');

    % ---- [T01] Order entry creation and field setting ----
    try
        oe = ui_orderEntry('create', trainerProfile);
        oe = ui_orderEntry('setField', oe, 'symbol', 'AAPL');
        oe = ui_orderEntry('setField', oe, 'side', 'buy');
        oe = ui_orderEntry('setField', oe, 'qty', 50);
        oe = ui_orderEntry('setField', oe, 'type', 'market');

        createOK = strcmp(oe.symbol, 'AAPL') && strcmp(oe.side, 'buy') && ...
            oe.qty == 50 && strcmp(oe.type, 'market') && ~oe.canGoLive;

        if createOK
            [p, f] = pr('T01', 'Order entry creation and field setting', 'PASS', '', p, f);
        else
            [p, f] = pr('T01', 'Order entry creation and field setting', 'FAIL', ...
                sprintf('sym=%s side=%s qty=%d canLive=%d', ...
                oe.symbol, oe.side, oe.qty, oe.canGoLive), p, f);
        end
    catch ME
        [p, f] = pr('T01', 'Order entry creation and field setting', 'FAIL', ME.message, p, f);
    end

    % ---- [T02] Order validation (valid and invalid cases) ----
    try
        % Valid order
        oe1 = ui_orderEntry('create', trainerProfile);
        oe1 = ui_orderEntry('setField', oe1, 'symbol', 'MSFT');
        oe1 = ui_orderEntry('setField', oe1, 'qty', 10);
        v1 = ui_orderEntry('validate', oe1);

        % Invalid: no symbol
        oe2 = ui_orderEntry('create', trainerProfile);
        oe2 = ui_orderEntry('setField', oe2, 'qty', 10);
        v2 = ui_orderEntry('validate', oe2);

        % Invalid: zero qty
        oe3 = ui_orderEntry('create', trainerProfile);
        oe3 = ui_orderEntry('setField', oe3, 'symbol', 'AAPL');
        v3 = ui_orderEntry('validate', oe3);

        % Invalid: limit order without price
        oe4 = ui_orderEntry('create', trainerProfile);
        oe4 = ui_orderEntry('setField', oe4, 'symbol', 'AAPL');
        oe4 = ui_orderEntry('setField', oe4, 'qty', 10);
        oe4 = ui_orderEntry('setField', oe4, 'type', 'limit');
        v4 = ui_orderEntry('validate', oe4);

        if v1.valid && ~v2.valid && ~v3.valid && ~v4.valid && ...
                numel(v2.errors) >= 1 && numel(v4.errors) >= 1
            [p, f] = pr('T02', 'Order validation (valid and invalid cases)', 'PASS', '', p, f);
        else
            [p, f] = pr('T02', 'Order validation (valid and invalid cases)', 'FAIL', ...
                sprintf('v1=%d v2=%d v3=%d v4=%d', v1.valid, v2.valid, v3.valid, v4.valid), p, f);
        end
    catch ME
        [p, f] = pr('T02', 'Order validation (valid and invalid cases)', 'FAIL', ME.message, p, f);
    end

    % ---- [T03] CONFIRM LIVE dialog: paper auto-approves, live pends ----
    try
        % Paper order -> auto-approved
        oe = ui_orderEntry('create', trainerProfile);
        oe = ui_orderEntry('setField', oe, 'symbol', 'AAPL');
        oe = ui_orderEntry('setField', oe, 'qty', 10);
        paperOrder = ui_orderEntry('buildOrder', oe);
        confPaper = ui_confirmLive('create', paperOrder, trainerProfile);
        paperOK = strcmp(confPaper.state, 'approved') && ~confPaper.requiresConfirm;

        % Live order -> pending, requires confirmation
        oeLive = ui_orderEntry('create', liveProfile);
        oeLive = ui_orderEntry('setField', oeLive, 'symbol', 'AAPL');
        oeLive = ui_orderEntry('setField', oeLive, 'qty', 10);
        oeLive = ui_orderEntry('setField', oeLive, 'mode', 'live');
        liveOrder = ui_orderEntry('buildOrder', oeLive);
        confLive = ui_confirmLive('create', liveOrder, liveProfile);
        liveOK = strcmp(confLive.state, 'pending') && confLive.requiresConfirm;

        % Approve the live order
        confApproved = ui_confirmLive('approve', confLive);
        approveOK = strcmp(confApproved.state, 'approved');

        % Reject test
        confLive2 = ui_confirmLive('create', liveOrder, liveProfile);
        confRejected = ui_confirmLive('reject', confLive2);
        rejectOK = strcmp(confRejected.state, 'rejected');

        if paperOK && liveOK && approveOK && rejectOK
            [p, f] = pr('T03', 'CONFIRM LIVE dialog (paper auto, live pends)', 'PASS', '', p, f);
        else
            [p, f] = pr('T03', 'CONFIRM LIVE dialog (paper auto, live pends)', 'FAIL', ...
                sprintf('paper=%d live=%d appr=%d rej=%d', paperOK, liveOK, approveOK, rejectOK), p, f);
        end
    catch ME
        [p, f] = pr('T03', 'CONFIRM LIVE dialog (paper auto, live pends)', 'FAIL', ME.message, p, f);
    end

    % ---- [T04] Positions table from portfolio with P&L ----
    try
        % Build a portfolio with 2 positions
        port = [];
        fill1.filled = true; fill1.symbol = 'AAPL'; fill1.side = 'buy';
        fill1.qty = 100; fill1.fillPrice = 180; fill1.fillValue = 18000;
        fill1.timestamp = datestr(now); fill1.reason = '';
        port = psim_portfolio(port, fill1);

        fill2.filled = true; fill2.symbol = 'MSFT'; fill2.side = 'buy';
        fill2.qty = 50; fill2.fillPrice = 400; fill2.fillValue = 20000;
        fill2.timestamp = datestr(now); fill2.reason = '';
        port = psim_portfolio(port, fill2);

        prices = struct('AAPL', 190, 'MSFT', 410);
        pt = ui_positionsTable('create');
        pt = ui_positionsTable('update', pt, port, prices);

        rowOK = numel(pt.rows) == 2;
        aaplRow = ui_positionsTable('getRow', pt, 'AAPL');
        pnlOK = ~isempty(aaplRow) && aaplRow.pnl == 1000 && abs(aaplRow.pnlPct - 5.5556) < 0.01;
        summOK = pt.summary.numPositions == 2 && pt.summary.totalPnl == 1500;

        if rowOK && pnlOK && summOK
            [p, f] = pr('T04', 'Positions table from portfolio with P&L', 'PASS', '', p, f);
        else
            [p, f] = pr('T04', 'Positions table from portfolio with P&L', 'FAIL', ...
                sprintf('rows=%d pnl=%d summ=%d', rowOK, pnlOK, summOK), p, f);
        end
    catch ME
        [p, f] = pr('T04', 'Positions table from portfolio with P&L', 'FAIL', ME.message, p, f);
    end

    % ---- [T05] Positions table sorting ----
    try
        % Use pt from T04
        ptSorted = ui_positionsTable('sort', pt, 'pnl');
        % AAPL pnl=1000, MSFT pnl=500 -> AAPL first (descending)
        sortOK = numel(ptSorted.rows) == 2 && ...
            strcmp(ptSorted.rows(1).symbol, 'AAPL') && ...
            strcmp(ptSorted.rows(2).symbol, 'MSFT');

        ptByVal = ui_positionsTable('sort', pt, 'value');
        % MSFT value=20500, AAPL value=19000 -> MSFT first
        valOK = strcmp(ptByVal.rows(1).symbol, 'MSFT');

        if sortOK && valOK
            [p, f] = pr('T05', 'Positions table sorting', 'PASS', '', p, f);
        else
            [p, f] = pr('T05', 'Positions table sorting', 'FAIL', ...
                sprintf('sort=%d val=%d', sortOK, valOK), p, f);
        end
    catch ME
        [p, f] = pr('T05', 'Positions table sorting', 'FAIL', ME.message, p, f);
    end

    % ---- [T06] Equity curve tracking with drawdown ----
    try
        ec = ui_equityCurve('create', 1000000);
        ec = ui_equityCurve('addSnapshot', ec, 1010000);
        ec = ui_equityCurve('addSnapshot', ec, 1005000);
        ec = ui_equityCurve('addSnapshot', ec, 1020000);
        ec = ui_equityCurve('addSnapshot', ec, 990000);

        valsOK = numel(ec.values) == 5 && ec.values(end) == 990000;
        peakOK = ec.peakValue == 1020000;
        ddOK = abs(ec.maxDrawdown - (1020000 - 990000)/1020000) < 0.0001;

        dd = ui_equityCurve('getDrawdown', ec);
        ddArrayOK = numel(dd) == 5 && dd(1) == 0;

        rets = ui_equityCurve('getReturns', ec);
        retsOK = numel(rets) == 4 && abs(rets(1) - 0.01) < 0.0001;

        if valsOK && peakOK && ddOK && ddArrayOK && retsOK
            [p, f] = pr('T06', 'Equity curve tracking with drawdown', 'PASS', '', p, f);
        else
            [p, f] = pr('T06', 'Equity curve tracking with drawdown', 'FAIL', ...
                sprintf('vals=%d peak=%d dd=%d arr=%d ret=%d', ...
                valsOK, peakOK, ddOK, ddArrayOK, retsOK), p, f);
        end
    catch ME
        [p, f] = pr('T06', 'Equity curve tracking with drawdown', 'FAIL', ME.message, p, f);
    end

    % ---- [T07] STOP button triggers ATE shutdown ----
    try
        eng = ate_create('stop_test', trainerProfile);
        strat = strat_createStrategy('rsi_only', {'tech_rsi'}, [1]);
        eng = ate_addStrategy(eng, strat);
        eng = ate_setState(eng, 'running');

        sb = ui_stopButton('create');
        stateOK = sb.armed && ~sb.triggered;

        % Trigger stop
        sb = ui_stopButton('trigger', sb, eng);
        trigOK = sb.triggered && ~sb.armed && ...
            strcmp(sb.engine.state, 'stopped') && sb.triggerCount == 1;

        % Reset
        sb = ui_stopButton('reset', sb);
        resetOK = sb.armed && ~sb.triggered;

        % Get state
        st = ui_stopButton('getState', sb);
        getOK = st.armed && st.triggerCount == 1;

        if stateOK && trigOK && resetOK && getOK
            [p, f] = pr('T07', 'STOP button triggers ATE shutdown', 'PASS', '', p, f);
        else
            [p, f] = pr('T07', 'STOP button triggers ATE shutdown', 'FAIL', ...
                sprintf('state=%d trig=%d reset=%d get=%d', stateOK, trigOK, resetOK, getOK), p, f);
        end
    catch ME
        [p, f] = pr('T07', 'STOP button triggers ATE shutdown', 'FAIL', ME.message, p, f);
    end

    % ---- [T08] Role enforcement: trainer cannot place live orders ----
    try
        oeTrainer = ui_orderEntry('create', trainerProfile);
        blocked = false;
        try
            ui_orderEntry('setField', oeTrainer, 'mode', 'live');
        catch
            blocked = true;
        end

        % Live trader CAN set live mode
        oeLive = ui_orderEntry('create', liveProfile);
        oeLive = ui_orderEntry('setField', oeLive, 'mode', 'live');
        liveAllowed = strcmp(oeLive.mode, 'live');

        % Trainee also blocked
        traineeProfile = um_createProfile('test_trainee', 'trainee');
        oeTrainee = ui_orderEntry('create', traineeProfile);
        traineeBlocked = false;
        try
            ui_orderEntry('setField', oeTrainee, 'mode', 'live');
        catch
            traineeBlocked = true;
        end

        if blocked && liveAllowed && traineeBlocked
            [p, f] = pr('T08', 'Role enforcement (trainer/trainee cannot go live)', 'PASS', '', p, f);
        else
            [p, f] = pr('T08', 'Role enforcement (trainer/trainee cannot go live)', 'FAIL', ...
                sprintf('trainerBlk=%d liveOK=%d traineeBlk=%d', blocked, liveAllowed, traineeBlocked), p, f);
        end
    catch ME
        [p, f] = pr('T08', 'Role enforcement (trainer/trainee cannot go live)', 'FAIL', ME.message, p, f);
    end

    % ---- Summary ----
    fprintf('\n=== RESULTS: %d PASS, %d FAIL ===\n', p, f);
    if f == 0
        fprintf('=== SPRINT S13: COMPLETE ===\n');
    else
        fprintf('=== SPRINT S13: INCOMPLETE - fix failures then re-run ===\n');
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
