function test_S14_signal_suggestion_panel()
% TEST_S14_SIGNAL_SUGGESTION_PANEL Sprint S14 test: Signal Suggestion Panel
%
% 6 sub-tests: panel creation, signal generation & ranking, drill-down,
% filtering, signal quality tracking, send-to-ATE.

    fprintf('=== SPRINT S14 TEST: Signal Suggestion Panel ===\n');
    fprintf('Sprint: S14\n');
    fprintf('File: tests/test_S14_signal_suggestion_panel.m\n');
    fprintf('Date: %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

    p = 0; f = 0;

    profile = um_createProfile('test_s14', 'trainer');

    % ---- [T01] Signal panel creation and generation ----
    try
        sp = ui_signalPanel('create', {'tech_rsi', 'tech_macd', 'stat_momentum'});
        createOK = numel(sp.signalNames) == 3 && isempty(sp.suggestions);

        % Generate with strong buy indicators
        ind.rsi14 = 22; ind.macd_hist = 1.0; ind.sma20 = 185; ind.sma50 = 180;
        prevInd.macd_hist = -0.5; prevInd.sma20 = 178;
        sp = ui_signalPanel('generate', sp, ind, prevInd, 'AAPL');

        genOK = numel(sp.suggestions) >= 2 && strcmp(sp.symbol, 'AAPL') && ...
            ~isempty(sp.lastGenerated);

        % Verify sorted by rankScore descending
        sortOK = true;
        for i = 2:numel(sp.suggestions)
            if sp.suggestions{i}.rankScore > sp.suggestions{i-1}.rankScore
                sortOK = false; break;
            end
        end

        if createOK && genOK && sortOK
            [p, f] = pr('T01', 'Signal panel creation and generation', 'PASS', '', p, f);
        else
            [p, f] = pr('T01', 'Signal panel creation and generation', 'FAIL', ...
                sprintf('create=%d gen=%d sort=%d nSugg=%d', ...
                createOK, genOK, sortOK, numel(sp.suggestions)), p, f);
        end
    catch ME
        [p, f] = pr('T01', 'Signal panel creation and generation', 'FAIL', ME.message, p, f);
    end

    % ---- [T02] Drill-down into suggestion details ----
    try
        detail = ui_signalPanel('drillDown', sp, 1);

        hasFields = isfield(detail, 'signalName') && isfield(detail, 'direction') && ...
            isfield(detail, 'strength') && isfield(detail, 'confidence') && ...
            isfield(detail, 'category') && isfield(detail, 'rankScore') && ...
            isfield(detail, 'details');
        nameOK = ~isempty(detail.signalName);
        catOK = ismember(detail.category, {'technical', 'statistical', 'fundamental', 'ml', 'macro'});

        if hasFields && nameOK && catOK
            [p, f] = pr('T02', 'Drill-down into suggestion details', 'PASS', '', p, f);
        else
            [p, f] = pr('T02', 'Drill-down into suggestion details', 'FAIL', ...
                sprintf('fields=%d name=%d cat=%d', hasFields, nameOK, catOK), p, f);
        end
    catch ME
        [p, f] = pr('T02', 'Drill-down into suggestion details', 'FAIL', ME.message, p, f);
    end

    % ---- [T03] Signal filtering by strength and direction ----
    try
        % Regenerate with more signals for filtering
        sp2 = ui_signalPanel('create', {'tech_rsi', 'stat_zscore', 'macro_gdp_growth'});
        ind2.rsi14 = 22; ind2.sma20 = 170; ind2.sma50 = 185;
        ind2.stdDev = 5; ind2.gdpGrowth = 4.0;
        sp2 = ui_signalPanel('generate', sp2, ind2, [], 'AAPL');
        totalBefore = numel(sp2.suggestions);

        % Filter: only buy signals with strength > 0.3
        spFiltered = ui_signalPanel('filter', sp2, struct('minStrength', 0.3, 'direction', 'buy'));
        totalAfter = numel(spFiltered.suggestions);

        % All remaining should be buy with strength >= 0.3
        allMatch = true;
        for i = 1:totalAfter
            sig = spFiltered.suggestions{i}.signal;
            if sig.strength < 0.3 || ~strcmp(sig.direction, 'buy')
                allMatch = false; break;
            end
        end

        if totalBefore >= 3 && totalAfter <= totalBefore && allMatch
            [p, f] = pr('T03', 'Signal filtering by strength and direction', 'PASS', '', p, f);
        else
            [p, f] = pr('T03', 'Signal filtering by strength and direction', 'FAIL', ...
                sprintf('before=%d after=%d match=%d', totalBefore, totalAfter, allMatch), p, f);
        end
    catch ME
        [p, f] = pr('T03', 'Signal filtering by strength and direction', 'FAIL', ME.message, p, f);
    end

    % ---- [T04] Signal quality tracking and metrics ----
    try
        sq = ui_signalQuality('create');

        % Record outcomes for tech_rsi
        sig1 = makeSignal('tech_rsi', 'AAPL');
        sig1.direction = 'buy'; sig1.strength = 0.7; sig1.confidence = 0.8;

        sq = ui_signalQuality('record', sq, sig1, 'correct');
        sq = ui_signalQuality('record', sq, sig1, 'correct');
        sq = ui_signalQuality('record', sq, sig1, 'incorrect');

        % Record for tech_macd
        sig2 = makeSignal('tech_macd', 'AAPL');
        sig2.direction = 'buy'; sig2.strength = 0.5;
        sq = ui_signalQuality('record', sq, sig2, 'correct');

        m = ui_signalQuality('getMetrics', sq, 'tech_rsi');
        metricsOK = m.total == 3 && m.correct == 2 && m.incorrect == 1 && ...
            abs(m.hitRate - 2/3) < 0.01;

        ranking = ui_signalQuality('getRanking', sq);
        rankOK = numel(ranking) == 2 && ...
            ranking{1}.hitRate >= ranking{2}.hitRate;

        if metricsOK && rankOK
            [p, f] = pr('T04', 'Signal quality tracking and metrics', 'PASS', '', p, f);
        else
            [p, f] = pr('T04', 'Signal quality tracking and metrics', 'FAIL', ...
                sprintf('metrics=%d rank=%d total=%d hit=%.2f', ...
                metricsOK, rankOK, m.total, m.hitRate), p, f);
        end
    catch ME
        [p, f] = pr('T04', 'Signal quality tracking and metrics', 'FAIL', ME.message, p, f);
    end

    % ---- [T05] Send-to-ATE: prepare and send ----
    try
        % Use sp2 from T03 (before filtering)
        sp3 = ui_signalPanel('create', {'tech_rsi', 'macro_gdp_growth'});
        ind3.rsi14 = 22; ind3.gdpGrowth = 4.0;
        sp3 = ui_signalPanel('generate', sp3, ind3, [], 'AAPL');

        pkg = ui_sendToATE('prepare', sp3);
        prepOK = pkg.numSignals >= 1 && ~isempty(pkg.strategyName) && ...
            strcmp(pkg.symbol, 'AAPL') && abs(sum(pkg.weights) - 1.0) < 0.001;

        % Send to ATE engine
        eng = ate_create('panel_test', profile);
        eng = ui_sendToATE('send', pkg, eng);
        sendOK = numel(eng.strategies) == 1 && ...
            strcmp(eng.strategies{1}.name, pkg.strategyName);

        if prepOK && sendOK
            [p, f] = pr('T05', 'Send-to-ATE prepare and send', 'PASS', '', p, f);
        else
            [p, f] = pr('T05', 'Send-to-ATE prepare and send', 'FAIL', ...
                sprintf('prep=%d send=%d nSig=%d', prepOK, sendOK, pkg.numSignals), p, f);
        end
    catch ME
        [p, f] = pr('T05', 'Send-to-ATE prepare and send', 'FAIL', ME.message, p, f);
    end

    % ---- [T06] Full pipeline: generate, select, send, execute ----
    try
        sp4 = ui_signalPanel('create', {'tech_rsi', 'fund_earnings'});
        ind4.rsi14 = 20; ind4.epsGrowth = 25;
        sp4 = ui_signalPanel('generate', sp4, ind4, [], 'NVDA');

        pkg4 = ui_sendToATE('prepare', sp4);
        eng4 = ate_create('full_pipeline', profile);
        eng4 = ui_sendToATE('send', pkg4, eng4);
        eng4 = ate_setState(eng4, 'running');

        [eng4, results] = ate_executeBar(eng4, ind4, [], 'NVDA', 900.00);

        pipeOK = numel(results) == 1 && strcmp(results{1}.status, 'filled') && ...
            strcmp(results{1}.symbol, 'NVDA');
        logOK = numel(eng4.tradeLog) == 1;

        if pipeOK && logOK
            [p, f] = pr('T06', 'Full pipeline: generate -> send -> execute', 'PASS', '', p, f);
        else
            [p, f] = pr('T06', 'Full pipeline: generate -> send -> execute', 'FAIL', ...
                sprintf('pipe=%d log=%d nRes=%d', pipeOK, logOK, numel(results)), p, f);
        end
    catch ME
        [p, f] = pr('T06', 'Full pipeline: generate -> send -> execute', 'FAIL', ME.message, p, f);
    end

    % ---- Summary ----
    fprintf('\n=== RESULTS: %d PASS, %d FAIL ===\n', p, f);
    if f == 0
        fprintf('=== SPRINT S14: COMPLETE ===\n');
    else
        fprintf('=== SPRINT S14: INCOMPLETE - fix failures then re-run ===\n');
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
