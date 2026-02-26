function test_S08_strategy_combiner()
% TEST_S08_STRATEGY_COMBINER Sprint S08 test: Strategy Combiner
%
% 10 sub-tests: strategy creation, signal combination, strategy evaluation,
% signal filtering, edge cases. All tests use synthetic fixture data.

    fprintf('=== SPRINT S08 TEST: Strategy Combiner ===\n');
    fprintf('Sprint: S08\n');
    fprintf('File: tests/test_S08_strategy_combiner.m\n');
    fprintf('Date: %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

    p = 0; f = 0;

    % ---- [T01] strat_createStrategy - creates valid strategy ----
    try
        strat = strat_createStrategy('test_strat', ...
            {'tech_rsi', 'tech_macd', 'stat_momentum'}, [2, 1, 1]);
        if strcmp(strat.name, 'test_strat') && numel(strat.signalNames) == 3 && ...
                abs(sum(strat.weights) - 1.0) < 1e-10 && ...
                abs(strat.weights(1) - 0.5) < 1e-10 && ischar(strat.created)
            [p, f] = pr('T01', 'strat_createStrategy - valid strategy', 'PASS', '', p, f);
        else
            [p, f] = pr('T01', 'strat_createStrategy - valid strategy', 'FAIL', ...
                sprintf('wSum=%.4f w1=%.4f', sum(strat.weights), strat.weights(1)), p, f);
        end
    catch ME
        [p, f] = pr('T01', 'strat_createStrategy - valid strategy', 'FAIL', ME.message, p, f);
    end

    % ---- [T02] strat_createStrategy - rejects mismatched lengths ----
    try
        errOk = false;
        try
            strat_createStrategy('bad', {'tech_rsi'}, [1, 2]);
        catch createME
            if contains(createME.identifier, 'mismatch')
                errOk = true;
            end
        end
        if errOk
            [p, f] = pr('T02', 'strat_createStrategy - rejects mismatch', 'PASS', '', p, f);
        else
            [p, f] = pr('T02', 'strat_createStrategy - rejects mismatch', 'FAIL', ...
                'No error thrown', p, f);
        end
    catch ME
        [p, f] = pr('T02', 'strat_createStrategy - rejects mismatch', 'FAIL', ME.message, p, f);
    end

    % ---- [T03] strat_combineSignals - all buy signals ----
    try
        s1 = makeSignal('sig1', 'AAPL');
        s1.direction = 'buy'; s1.strength = 0.8; s1.confidence = 0.7;
        s2 = makeSignal('sig2', 'AAPL');
        s2.direction = 'buy'; s2.strength = 0.6; s2.confidence = 0.6;
        rec = strat_combineSignals([s1, s2], [0.6, 0.4]);
        if strcmp(rec.direction, 'buy') && rec.score > 0 && rec.numBuy == 2 && ...
                rec.numSell == 0 && rec.strength > 0
            [p, f] = pr('T03', 'strat_combineSignals - all buy signals', 'PASS', '', p, f);
        else
            [p, f] = pr('T03', 'strat_combineSignals - all buy signals', 'FAIL', ...
                sprintf('dir=%s score=%.3f', rec.direction, rec.score), p, f);
        end
    catch ME
        [p, f] = pr('T03', 'strat_combineSignals - all buy signals', 'FAIL', ME.message, p, f);
    end

    % ---- [T04] strat_combineSignals - mixed signals (sell wins) ----
    try
        s1 = makeSignal('sig1', 'AAPL');
        s1.direction = 'buy'; s1.strength = 0.3; s1.confidence = 0.6;
        s2 = makeSignal('sig2', 'AAPL');
        s2.direction = 'sell'; s2.strength = 0.9; s2.confidence = 0.7;
        rec = strat_combineSignals([s1, s2], [0.5, 0.5]);
        % score = 0.5*0.3*1 + 0.5*0.9*(-1) = 0.15 - 0.45 = -0.30
        if strcmp(rec.direction, 'sell') && rec.score < 0 && ...
                rec.numBuy == 1 && rec.numSell == 1
            [p, f] = pr('T04', 'strat_combineSignals - mixed (sell wins)', 'PASS', '', p, f);
        else
            [p, f] = pr('T04', 'strat_combineSignals - mixed (sell wins)', 'FAIL', ...
                sprintf('dir=%s score=%.3f', rec.direction, rec.score), p, f);
        end
    catch ME
        [p, f] = pr('T04', 'strat_combineSignals - mixed (sell wins)', 'FAIL', ME.message, p, f);
    end

    % ---- [T05] strat_combineSignals - all neutral ----
    try
        s1 = makeSignal('sig1', 'AAPL');
        s2 = makeSignal('sig2', 'AAPL');
        rec = strat_combineSignals([s1, s2], [0.5, 0.5]);
        if strcmp(rec.direction, 'neutral') && rec.score == 0 && rec.numNeutral == 2
            [p, f] = pr('T05', 'strat_combineSignals - all neutral', 'PASS', '', p, f);
        else
            [p, f] = pr('T05', 'strat_combineSignals - all neutral', 'FAIL', ...
                sprintf('dir=%s score=%.3f', rec.direction, rec.score), p, f);
        end
    catch ME
        [p, f] = pr('T05', 'strat_combineSignals - all neutral', 'FAIL', ME.message, p, f);
    end

    % ---- [T06] strat_evaluate - end-to-end with tech signals ----
    try
        strat = strat_createStrategy('tech_combo', ...
            {'tech_rsi', 'tech_mfi'}, [1, 1]);
        ind.rsi14 = 22;   % oversold -> buy
        ind.mfi14 = 15;   % oversold -> buy
        rec = strat_evaluate(strat, ind, [], 'AAPL');
        if strcmp(rec.direction, 'buy') && rec.score > 0 && ...
                strcmp(rec.strategyName, 'tech_combo') && strcmp(rec.symbol, 'AAPL') && ...
                numel(rec.signals) == 2 && ischar(rec.timestamp)
            [p, f] = pr('T06', 'strat_evaluate - tech combo end-to-end', 'PASS', '', p, f);
        else
            [p, f] = pr('T06', 'strat_evaluate - tech combo end-to-end', 'FAIL', ...
                sprintf('dir=%s score=%.3f nsig=%d', rec.direction, rec.score, numel(rec.signals)), p, f);
        end
    catch ME
        [p, f] = pr('T06', 'strat_evaluate - tech combo end-to-end', 'FAIL', ME.message, p, f);
    end

    % ---- [T07] strat_evaluate - cross-category strategy ----
    try
        strat = strat_createStrategy('cross_cat', ...
            {'tech_rsi', 'fund_earnings', 'macro_gdp_growth'}, [1, 1, 1]);
        ind.rsi14 = 22;        % buy
        ind.epsGrowth = 25;    % buy
        ind.gdpGrowth = 4.0;   % buy
        rec = strat_evaluate(strat, ind, [], 'MSFT');
        if strcmp(rec.direction, 'buy') && rec.numBuy == 3 && numel(rec.signals) == 3
            [p, f] = pr('T07', 'strat_evaluate - cross-category strategy', 'PASS', '', p, f);
        else
            [p, f] = pr('T07', 'strat_evaluate - cross-category strategy', 'FAIL', ...
                sprintf('dir=%s nBuy=%d', rec.direction, rec.numBuy), p, f);
        end
    catch ME
        [p, f] = pr('T07', 'strat_evaluate - cross-category strategy', 'FAIL', ME.message, p, f);
    end

    % ---- [T08] strat_filterSignals - filter by confidence ----
    try
        s1 = makeSignal('sig1', 'AAPL');
        s1.direction = 'buy'; s1.strength = 0.5; s1.confidence = 0.7;
        s2 = makeSignal('sig2', 'AAPL');
        s2.direction = 'buy'; s2.strength = 0.3; s2.confidence = 0.4;
        s3 = makeSignal('sig3', 'AAPL');
        s3.direction = 'sell'; s3.strength = 0.8; s3.confidence = 0.8;
        filtered = strat_filterSignals([s1, s2, s3], struct('minConfidence', 0.6));
        if numel(filtered) == 2 && strcmp(filtered(1).name, 'sig1') && ...
                strcmp(filtered(2).name, 'sig3')
            [p, f] = pr('T08', 'strat_filterSignals - filter by confidence', 'PASS', '', p, f);
        else
            [p, f] = pr('T08', 'strat_filterSignals - filter by confidence', 'FAIL', ...
                sprintf('count=%d', numel(filtered)), p, f);
        end
    catch ME
        [p, f] = pr('T08', 'strat_filterSignals - filter by confidence', 'FAIL', ME.message, p, f);
    end

    % ---- [T09] strat_filterSignals - filter by direction ----
    try
        s1 = makeSignal('sig1', 'AAPL');
        s1.direction = 'buy'; s1.strength = 0.5; s1.confidence = 0.7;
        s2 = makeSignal('sig2', 'AAPL');
        s2.direction = 'sell'; s2.strength = 0.8; s2.confidence = 0.8;
        s3 = makeSignal('sig3', 'AAPL');
        s3.direction = 'buy'; s3.strength = 0.3; s3.confidence = 0.6;
        filtered = strat_filterSignals([s1, s2, s3], struct('direction', 'buy'));
        if numel(filtered) == 2 && strcmp(filtered(1).direction, 'buy') && ...
                strcmp(filtered(2).direction, 'buy')
            [p, f] = pr('T09', 'strat_filterSignals - filter by direction', 'PASS', '', p, f);
        else
            [p, f] = pr('T09', 'strat_filterSignals - filter by direction', 'FAIL', ...
                sprintf('count=%d', numel(filtered)), p, f);
        end
    catch ME
        [p, f] = pr('T09', 'strat_filterSignals - filter by direction', 'FAIL', ME.message, p, f);
    end

    % ---- [T10] strat_filterSignals - filter by min strength ----
    try
        s1 = makeSignal('sig1', 'AAPL');
        s1.direction = 'buy'; s1.strength = 0.8; s1.confidence = 0.7;
        s2 = makeSignal('sig2', 'AAPL');
        s2.direction = 'sell'; s2.strength = 0.2; s2.confidence = 0.6;
        s3 = makeSignal('sig3', 'AAPL');
        s3.direction = 'buy'; s3.strength = 0.6; s3.confidence = 0.65;
        filtered = strat_filterSignals([s1, s2, s3], struct('minStrength', 0.5));
        if numel(filtered) == 2 && filtered(1).strength >= 0.5 && filtered(2).strength >= 0.5
            [p, f] = pr('T10', 'strat_filterSignals - filter by min strength', 'PASS', '', p, f);
        else
            [p, f] = pr('T10', 'strat_filterSignals - filter by min strength', 'FAIL', ...
                sprintf('count=%d', numel(filtered)), p, f);
        end
    catch ME
        [p, f] = pr('T10', 'strat_filterSignals - filter by min strength', 'FAIL', ME.message, p, f);
    end

    % ---- Summary ----
    fprintf('\n=== RESULTS: %d PASS, %d FAIL ===\n', p, f);
    if f == 0
        fprintf('=== SPRINT S08: COMPLETE ===\n');
    else
        fprintf('=== SPRINT S08: INCOMPLETE - fix failures then re-run ===\n');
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
