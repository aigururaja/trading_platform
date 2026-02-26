function test_S15_trainer_trainee_ui()
% TEST_S15_TRAINER_TRAINEE_UI Sprint S15 test: Trainer & Trainee Dashboards
%
% 8 sub-tests: trainer dashboard, trainee management, trainee dashboard,
% learning mode, approval queue, role restrictions, submission flow,
% full trainer-trainee interaction.

    fprintf('=== SPRINT S15 TEST: Trainer & Trainee UI ===\n');
    fprintf('Sprint: S15\n');
    fprintf('File: tests/test_S15_trainer_trainee_ui.m\n');
    fprintf('Date: %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

    p = 0; f = 0;

    trainerProfile = um_createProfile('master_trainer', 'trainer');
    trainee1 = um_createProfile('student_1', 'trainee');
    trainee2 = um_createProfile('student_2', 'trainee');
    liveProfile = um_createProfile('live_user', 'live_trader');

    % ---- [T01] Trainer dashboard creation with panels ----
    try
        td = ui_trainerDashboard('create', trainerProfile);
        panelsOK = isfield(td.panels, 'traineeList') && ...
            isfield(td.panels, 'approvalQueue') && ...
            isfield(td.panels, 'allPositions') && ...
            isfield(td.panels, 'strategies') && ...
            isfield(td.panels, 'analytics');
        roleOK = strcmp(td.profile.role, 'trainer');

        % Non-trainer should be blocked
        blocked = false;
        try
            ui_trainerDashboard('create', liveProfile);
        catch
            blocked = true;
        end

        if panelsOK && roleOK && blocked
            [p, f] = pr('T01', 'Trainer dashboard creation with panels', 'PASS', '', p, f);
        else
            [p, f] = pr('T01', 'Trainer dashboard creation with panels', 'FAIL', ...
                sprintf('panels=%d role=%d blocked=%d', panelsOK, roleOK, blocked), p, f);
        end
    catch ME
        [p, f] = pr('T01', 'Trainer dashboard creation with panels', 'FAIL', ME.message, p, f);
    end

    % ---- [T02] Trainee management (add/remove/set limits) ----
    try
        td = ui_trainerDashboard('addTrainee', td, trainee1);
        td = ui_trainerDashboard('addTrainee', td, trainee2);
        addOK = numel(td.trainees) == 2;

        trainees = ui_trainerDashboard('getTrainees', td);
        getOK = numel(trainees) == 2;

        % Set custom limit
        td = ui_trainerDashboard('setTraineeLimit', td, 'student_1', ...
            'max_daily_loss', 500);
        limitOK = td.trainees{1}.riskLimits.max_daily_loss == 500;

        % Remove trainee
        td = ui_trainerDashboard('removeTrainee', td, 'student_2');
        removeOK = numel(td.trainees) == 1 && ...
            strcmp(td.trainees{1}.username, 'student_1');

        % Adding non-trainee should error
        nonTraineeBlocked = false;
        try
            ui_trainerDashboard('addTrainee', td, liveProfile);
        catch
            nonTraineeBlocked = true;
        end

        if addOK && getOK && limitOK && removeOK && nonTraineeBlocked
            [p, f] = pr('T02', 'Trainee management (add/remove/set limits)', 'PASS', '', p, f);
        else
            [p, f] = pr('T02', 'Trainee management (add/remove/set limits)', 'FAIL', ...
                sprintf('add=%d get=%d lim=%d rem=%d blk=%d', ...
                addOK, getOK, limitOK, removeOK, nonTraineeBlocked), p, f);
        end
    catch ME
        [p, f] = pr('T02', 'Trainee management (add/remove/set limits)', 'FAIL', ME.message, p, f);
    end

    % ---- [T03] Trainee dashboard creation and restrictions ----
    try
        trd = ui_traineeDashboard('create', trainee1);
        panelsOK = isfield(trd.panels, 'paperTrading') && ...
            isfield(trd.panels, 'learningMode') && ...
            isfield(trd.panels, 'submissions');

        rest = ui_traineeDashboard('getRestrictions', trd);
        restOK = ~rest.canLiveTrade && ~rest.canCreateStrategy && ...
            ~rest.canConnectBroker && rest.maxPositionSize == 10000;

        % Trainer cannot create trainee dashboard
        trainerBlocked = false;
        try
            ui_traineeDashboard('create', trainerProfile);
        catch
            trainerBlocked = true;
        end

        if panelsOK && restOK && trainerBlocked
            [p, f] = pr('T03', 'Trainee dashboard creation and restrictions', 'PASS', '', p, f);
        else
            [p, f] = pr('T03', 'Trainee dashboard creation and restrictions', 'FAIL', ...
                sprintf('panels=%d rest=%d blocked=%d', panelsOK, restOK, trainerBlocked), p, f);
        end
    catch ME
        [p, f] = pr('T03', 'Trainee dashboard creation and restrictions', 'FAIL', ME.message, p, f);
    end

    % ---- [T04] Learning mode exercises and progress ----
    try
        lm = ui_learningMode('create', trainee1);
        lm = ui_learningMode('addExercise', lm, 'RSI Basics', 'signals');
        lm = ui_learningMode('addExercise', lm, 'MACD Cross', 'signals');
        lm = ui_learningMode('addExercise', lm, 'Position Sizing', 'risk');
        lm = ui_learningMode('addExercise', lm, 'Order Types', 'execution');
        addOK = numel(lm.exercises) == 4;

        lm = ui_learningMode('completeExercise', lm, 'RSI Basics', 85);
        lm = ui_learningMode('completeExercise', lm, 'MACD Cross', 72);
        lm = ui_learningMode('completeExercise', lm, 'Position Sizing', 90);

        prog = ui_learningMode('getProgress', lm);
        progOK = prog.completedExercises == 3 && prog.totalExercises == 4 && ...
            abs(prog.avgScore - (85+72+90)/3) < 0.1;

        catOK = prog.categoryProgress.signals.completed == 2 && ...
            prog.categoryProgress.risk.completed == 1;

        if addOK && progOK && catOK
            [p, f] = pr('T04', 'Learning mode exercises and progress', 'PASS', '', p, f);
        else
            [p, f] = pr('T04', 'Learning mode exercises and progress', 'FAIL', ...
                sprintf('add=%d prog=%d cat=%d avg=%.1f', ...
                addOK, progOK, catOK, prog.avgScore), p, f);
        end
    catch ME
        [p, f] = pr('T04', 'Learning mode exercises and progress', 'FAIL', ME.message, p, f);
    end

    % ---- [T05] Learning mode readiness check ----
    try
        readiness = ui_learningMode('isReady', lm);
        % 3 completed >= minExercises(3), avg 82.33 >= threshold(70)
        readyOK = readiness.ready && readiness.completedExercises == 3 && ...
            readiness.avgScore >= 70;

        % Not ready: too few exercises
        lm2 = ui_learningMode('create', trainee2);
        lm2 = ui_learningMode('addExercise', lm2, 'Basics', 'signals');
        lm2 = ui_learningMode('completeExercise', lm2, 'Basics', 95);
        readiness2 = ui_learningMode('isReady', lm2);
        notReadyOK = ~readiness2.ready;

        if readyOK && notReadyOK
            [p, f] = pr('T05', 'Learning mode readiness check', 'PASS', '', p, f);
        else
            [p, f] = pr('T05', 'Learning mode readiness check', 'FAIL', ...
                sprintf('ready=%d notReady=%d', readyOK, notReadyOK), p, f);
        end
    catch ME
        [p, f] = pr('T05', 'Learning mode readiness check', 'FAIL', ME.message, p, f);
    end

    % ---- [T06] Approval queue: submit, approve, reject, expire ----
    try
        aq = ui_approvalQueue('create', trainerProfile);

        order1 = struct('symbol', 'AAPL', 'side', 'buy', 'qty', 10);
        order2 = struct('symbol', 'MSFT', 'side', 'sell', 'qty', 5);
        order3 = struct('symbol', 'GOOGL', 'side', 'buy', 'qty', 20);

        aq = ui_approvalQueue('submit', aq, order1, 'student_1', 'order');
        aq = ui_approvalQueue('submit', aq, order2, 'student_1', 'order');
        aq = ui_approvalQueue('submit', aq, order3, 'student_2', 'order');
        submitOK = numel(aq.items) == 3;

        pending = ui_approvalQueue('getPending', aq);
        pendOK = numel(pending) == 3;

        % Approve #1
        aq = ui_approvalQueue('approve', aq, 1);
        apprOK = strcmp(aq.items{1}.status, 'approved');

        % Reject #2
        aq = ui_approvalQueue('reject', aq, 2, 'Too risky');
        rejOK = strcmp(aq.items{2}.status, 'rejected') && ...
            strcmp(aq.items{2}.reason, 'Too risky');

        % Expire #3
        aq = ui_approvalQueue('expire', aq, 3);
        expOK = strcmp(aq.items{3}.status, 'expired');

        pending2 = ui_approvalQueue('getPending', aq);
        noPendOK = isempty(pending2);

        history = ui_approvalQueue('getHistory', aq);
        histOK = numel(history) == 3;

        if submitOK && pendOK && apprOK && rejOK && expOK && noPendOK && histOK
            [p, f] = pr('T06', 'Approval queue (submit/approve/reject/expire)', 'PASS', '', p, f);
        else
            [p, f] = pr('T06', 'Approval queue (submit/approve/reject/expire)', 'FAIL', ...
                sprintf('sub=%d pend=%d appr=%d rej=%d exp=%d hist=%d', ...
                submitOK, pendOK, apprOK, rejOK, expOK, histOK), p, f);
        end
    catch ME
        [p, f] = pr('T06', 'Approval queue (submit/approve/reject/expire)', 'FAIL', ME.message, p, f);
    end

    % ---- [T07] Trainee submission to approval queue flow ----
    try
        trd2 = ui_traineeDashboard('create', trainee1);
        orderSpec = struct('symbol', 'AAPL', 'side', 'buy', 'qty', 5);
        trd2 = ui_traineeDashboard('submitForApproval', trd2, orderSpec, 'order');
        subOK = numel(trd2.submissions) == 1 && ...
            strcmp(trd2.submissions{1}.status, 'pending') && ...
            strcmp(trd2.submissions{1}.type, 'order');

        progData = ui_traineeDashboard('getLearningProgress', trd2);
        progOK = progData.submissions == 1 && progData.pending == 1;

        if subOK && progOK
            [p, f] = pr('T07', 'Trainee submission to approval queue flow', 'PASS', '', p, f);
        else
            [p, f] = pr('T07', 'Trainee submission to approval queue flow', 'FAIL', ...
                sprintf('sub=%d prog=%d', subOK, progOK), p, f);
        end
    catch ME
        [p, f] = pr('T07', 'Trainee submission to approval queue flow', 'FAIL', ME.message, p, f);
    end

    % ---- [T08] Trainee live trade block ----
    try
        oeTrainee = ui_orderEntry('create', trainee1);
        liveBlocked = false;
        try
            ui_orderEntry('setField', oeTrainee, 'mode', 'live');
        catch
            liveBlocked = true;
        end

        % Paper trading should work
        oeTrainee = ui_orderEntry('setField', oeTrainee, 'symbol', 'AAPL');
        oeTrainee = ui_orderEntry('setField', oeTrainee, 'qty', 5);
        v = ui_orderEntry('validate', oeTrainee);
        paperOK = v.valid && strcmp(oeTrainee.mode, 'paper');

        if liveBlocked && paperOK
            [p, f] = pr('T08', 'Trainee live trade block (paper OK)', 'PASS', '', p, f);
        else
            [p, f] = pr('T08', 'Trainee live trade block (paper OK)', 'FAIL', ...
                sprintf('blocked=%d paper=%d', liveBlocked, paperOK), p, f);
        end
    catch ME
        [p, f] = pr('T08', 'Trainee live trade block (paper OK)', 'FAIL', ME.message, p, f);
    end

    % ---- Summary ----
    fprintf('\n=== RESULTS: %d PASS, %d FAIL ===\n', p, f);
    if f == 0
        fprintf('=== SPRINT S15: COMPLETE ===\n');
    else
        fprintf('=== SPRINT S15: INCOMPLETE - fix failures then re-run ===\n');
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
