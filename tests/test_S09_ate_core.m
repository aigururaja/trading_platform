function test_S09_ate_core()
% TEST_S09_ATE_CORE Sprint S09 test: Automated Trading Engine Core
%
% 12 sub-tests: engine creation, strategy addition, state management,
% bar processing, order generation, risk checks, cooldown, trade log.
% All tests use synthetic fixture data.

    fprintf('=== SPRINT S09 TEST: ATE Core ===\n');
    fprintf('Sprint: S09\n');
    fprintf('File: tests/test_S09_ate_core.m\n');
    fprintf('Date: %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

    p = 0; f = 0;

    % Create a test profile
    profile = um_createProfile('test_s09', 'trainer');

    % ---- [T01] ate_create - creates valid engine ----
    try
        eng = ate_create('test_engine', profile);
        if strcmp(eng.name, 'test_engine') && strcmp(eng.state, 'idle') && ...
                isempty(eng.strategies) && eng.barCount == 0 && ...
                eng.options.defaultQty == 100 && ischar(eng.created)
            [p, f] = pr('T01', 'ate_create - creates valid engine', 'PASS', '', p, f);
        else
            [p, f] = pr('T01', 'ate_create - creates valid engine', 'FAIL', ...
                sprintf('state=%s bars=%d', eng.state, eng.barCount), p, f);
        end
    catch ME
        [p, f] = pr('T01', 'ate_create - creates valid engine', 'FAIL', ME.message, p, f);
    end

    % ---- [T02] ate_create - custom options ----
    try
        opts.maxOpenPositions = 5;
        opts.defaultQty = 50;
        opts.minScore = 0.2;
        eng = ate_create('custom_eng', profile, opts);
        if eng.options.maxOpenPositions == 5 && eng.options.defaultQty == 50 && ...
                eng.options.minScore == 0.2
            [p, f] = pr('T02', 'ate_create - custom options', 'PASS', '', p, f);
        else
            [p, f] = pr('T02', 'ate_create - custom options', 'FAIL', 'Options not set', p, f);
        end
    catch ME
        [p, f] = pr('T02', 'ate_create - custom options', 'FAIL', ME.message, p, f);
    end

    % ---- [T03] ate_addStrategy - adds strategy ----
    try
        eng = ate_create('test_eng', profile);
        strat = strat_createStrategy('rsi_strat', {'tech_rsi'}, [1]);
        eng = ate_addStrategy(eng, strat);
        if numel(eng.strategies) == 1 && strcmp(eng.strategies{1}.name, 'rsi_strat')
            [p, f] = pr('T03', 'ate_addStrategy - adds strategy', 'PASS', '', p, f);
        else
            [p, f] = pr('T03', 'ate_addStrategy - adds strategy', 'FAIL', ...
                sprintf('count=%d', numel(eng.strategies)), p, f);
        end
    catch ME
        [p, f] = pr('T03', 'ate_addStrategy - adds strategy', 'FAIL', ME.message, p, f);
    end

    % ---- [T04] ate_addStrategy - rejects invalid strategy ----
    try
        eng = ate_create('test_eng', profile);
        errOk = false;
        try
            ate_addStrategy(eng, struct('bad', true));
        catch addME
            if contains(addME.identifier, 'invalidStrategy')
                errOk = true;
            end
        end
        if errOk
            [p, f] = pr('T04', 'ate_addStrategy - rejects invalid', 'PASS', '', p, f);
        else
            [p, f] = pr('T04', 'ate_addStrategy - rejects invalid', 'FAIL', 'No error', p, f);
        end
    catch ME
        [p, f] = pr('T04', 'ate_addStrategy - rejects invalid', 'FAIL', ME.message, p, f);
    end

    % ---- [T05] ate_setState - valid transitions ----
    try
        eng = ate_create('test_eng', profile);
        eng = ate_setState(eng, 'running');
        ok1 = strcmp(eng.state, 'running');
        eng = ate_setState(eng, 'paused');
        ok2 = strcmp(eng.state, 'paused');
        eng = ate_setState(eng, 'running');
        ok3 = strcmp(eng.state, 'running');
        if ok1 && ok2 && ok3
            [p, f] = pr('T05', 'ate_setState - valid transitions', 'PASS', '', p, f);
        else
            [p, f] = pr('T05', 'ate_setState - valid transitions', 'FAIL', ...
                sprintf('ok1=%d ok2=%d ok3=%d', ok1, ok2, ok3), p, f);
        end
    catch ME
        [p, f] = pr('T05', 'ate_setState - valid transitions', 'FAIL', ME.message, p, f);
    end

    % ---- [T06] ate_setState - stopped engine cannot restart ----
    try
        eng = ate_create('test_eng', profile);
        eng = ate_setState(eng, 'stopped');
        errOk = false;
        try
            ate_setState(eng, 'running');
        catch stopME
            if contains(stopME.identifier, 'stoppedEngine')
                errOk = true;
            end
        end
        if errOk
            [p, f] = pr('T06', 'ate_setState - stopped cannot restart', 'PASS', '', p, f);
        else
            [p, f] = pr('T06', 'ate_setState - stopped cannot restart', 'FAIL', 'No error', p, f);
        end
    catch ME
        [p, f] = pr('T06', 'ate_setState - stopped cannot restart', 'FAIL', ME.message, p, f);
    end

    % ---- [T07] ate_generateOrder - buy order from recommendation ----
    try
        rec.direction = 'buy'; rec.strength = 0.8; rec.score = 0.6;
        rec.symbol = 'AAPL'; rec.strategyName = 'test_strat';
        ord = ate_generateOrder(rec, 100);
        if strcmp(ord.side, 'buy') && strcmp(ord.symbol, 'AAPL') && ...
                ord.qty == 80 && strcmp(ord.type, 'market')
            [p, f] = pr('T07', 'ate_generateOrder - buy order', 'PASS', '', p, f);
        else
            [p, f] = pr('T07', 'ate_generateOrder - buy order', 'FAIL', ...
                sprintf('side=%s qty=%d', ord.side, ord.qty), p, f);
        end
    catch ME
        [p, f] = pr('T07', 'ate_generateOrder - buy order', 'FAIL', ME.message, p, f);
    end

    % ---- [T08] ate_riskCheck - passes valid order ----
    try
        eng = ate_create('test_eng', profile);
        ord.symbol = 'AAPL'; ord.side = 'buy'; ord.qty = 10;
        [passed, violation] = ate_riskCheck(eng, ord);
        if passed && isempty(violation)
            [p, f] = pr('T08', 'ate_riskCheck - passes valid order', 'PASS', '', p, f);
        else
            [p, f] = pr('T08', 'ate_riskCheck - passes valid order', 'FAIL', violation, p, f);
        end
    catch ME
        [p, f] = pr('T08', 'ate_riskCheck - passes valid order', 'FAIL', ME.message, p, f);
    end

    % ---- [T09] ate_riskCheck - blocks neutral order ----
    try
        eng = ate_create('test_eng', profile);
        ord.symbol = 'AAPL'; ord.side = 'neutral'; ord.qty = 10;
        [passed, ~] = ate_riskCheck(eng, ord);
        if ~passed
            [p, f] = pr('T09', 'ate_riskCheck - blocks neutral order', 'PASS', '', p, f);
        else
            [p, f] = pr('T09', 'ate_riskCheck - blocks neutral order', 'FAIL', 'Should block', p, f);
        end
    catch ME
        [p, f] = pr('T09', 'ate_riskCheck - blocks neutral order', 'FAIL', ME.message, p, f);
    end

    % ---- [T10] ate_processBar - generates order when running ----
    try
        eng = ate_create('test_eng', profile);
        strat = strat_createStrategy('rsi_only', {'tech_rsi'}, [1]);
        eng = ate_addStrategy(eng, strat);
        eng = ate_setState(eng, 'running');

        ind.rsi14 = 22;  % oversold -> buy
        [eng, ords] = ate_processBar(eng, ind, [], 'AAPL');
        if numel(ords) == 1 && strcmp(ords{1}.side, 'buy') && ...
                strcmp(ords{1}.symbol, 'AAPL') && eng.barCount == 1 && ...
                numel(eng.tradeLog) == 1
            [p, f] = pr('T10', 'ate_processBar - generates order (running)', 'PASS', '', p, f);
        else
            [p, f] = pr('T10', 'ate_processBar - generates order (running)', 'FAIL', ...
                sprintf('nOrds=%d bars=%d', numel(ords), eng.barCount), p, f);
        end
    catch ME
        [p, f] = pr('T10', 'ate_processBar - generates order (running)', 'FAIL', ME.message, p, f);
    end

    % ---- [T11] ate_processBar - no order when idle ----
    try
        eng = ate_create('test_eng', profile);
        strat = strat_createStrategy('rsi_only', {'tech_rsi'}, [1]);
        eng = ate_addStrategy(eng, strat);
        % engine stays idle (not running)

        ind.rsi14 = 22;
        [eng, ords] = ate_processBar(eng, ind, [], 'AAPL');
        if isempty(ords) && eng.barCount == 1
            [p, f] = pr('T11', 'ate_processBar - no order when idle', 'PASS', '', p, f);
        else
            [p, f] = pr('T11', 'ate_processBar - no order when idle', 'FAIL', ...
                sprintf('nOrds=%d', numel(ords)), p, f);
        end
    catch ME
        [p, f] = pr('T11', 'ate_processBar - no order when idle', 'FAIL', ME.message, p, f);
    end

    % ---- [T12] ate_processBar - cooldown blocks rapid re-trade ----
    try
        eng = ate_create('test_eng', profile, struct('cooldownBars', 3));
        strat = strat_createStrategy('rsi_only', {'tech_rsi'}, [1]);
        eng = ate_addStrategy(eng, strat);
        eng = ate_setState(eng, 'running');

        ind.rsi14 = 22;  % oversold -> buy
        [eng, ords1] = ate_processBar(eng, ind, [], 'AAPL');  % bar 1 -> trade
        [eng, ords2] = ate_processBar(eng, ind, [], 'AAPL');  % bar 2 -> cooldown
        [eng, ords3] = ate_processBar(eng, ind, [], 'AAPL');  % bar 3 -> cooldown
        [eng, ords4] = ate_processBar(eng, ind, [], 'AAPL');  % bar 4 -> trade again

        if numel(ords1) == 1 && isempty(ords2) && isempty(ords3) && numel(ords4) == 1
            [p, f] = pr('T12', 'ate_processBar - cooldown blocks re-trade', 'PASS', '', p, f);
        else
            [p, f] = pr('T12', 'ate_processBar - cooldown blocks re-trade', 'FAIL', ...
                sprintf('o1=%d o2=%d o3=%d o4=%d', numel(ords1), numel(ords2), numel(ords3), numel(ords4)), p, f);
        end
    catch ME
        [p, f] = pr('T12', 'ate_processBar - cooldown blocks re-trade', 'FAIL', ME.message, p, f);
    end

    % ---- Summary ----
    fprintf('\n=== RESULTS: %d PASS, %d FAIL ===\n', p, f);
    if f == 0
        fprintf('=== SPRINT S09: COMPLETE ===\n');
    else
        fprintf('=== SPRINT S09: INCOMPLETE - fix failures then re-run ===\n');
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
