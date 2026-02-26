function test_S18_portfolio_analytics()
% TEST_S18_PORTFOLIO_ANALYTICS Sprint S18 test: Portfolio Analytics
%
% 8 sub-tests: backtest execution, backtest metrics, optimize heatmap,
% tearsheet struct, tearsheet HTML, efficient frontier, export CSV/JSON,
% full analytics pipeline.

    fprintf('=== SPRINT S18 TEST: Portfolio Analytics ===\n');
    fprintf('Sprint: S18\n');
    fprintf('File: tests/test_S18_portfolio_analytics.m\n');
    fprintf('Date: %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

    p = 0; f = 0;

    % Generate synthetic bar data (100 bars with uptrend)
    rng(42);
    nBars = 100;
    bars.dates = cell(1, nBars);
    base = 180;
    bars.close = zeros(1, nBars);
    bars.open  = zeros(1, nBars);
    bars.high  = zeros(1, nBars);
    bars.low   = zeros(1, nBars);
    bars.volume = ones(1, nBars) * 1e6;
    for i = 1:nBars
        bars.dates{i} = datestr(datenum('2025-06-01') + i, 'yyyy-mm-dd');
        base = base + randn * 1.5 + 0.05;  % slight uptrend
        bars.close(i) = base;
        bars.open(i)  = base - randn * 0.5;
        bars.high(i)  = max(bars.close(i), bars.open(i)) + abs(randn) * 0.5;
        bars.low(i)   = min(bars.close(i), bars.open(i)) - abs(randn) * 0.5;
    end

    strat = strat_createStrategy('rsi_test', {'tech_rsi'}, [1]);

    % ---- [T01] Backtest execution produces valid equity curve ----
    try
        bt = pb_backtest(strat, bars);

        equityOK = numel(bt.equity) == nBars && bt.equity(1) == 1000000;
        fieldsOK = isfield(bt, 'trades') && isfield(bt, 'totalReturn') && ...
            isfield(bt, 'sharpeRatio') && isfield(bt, 'maxDrawdown') && ...
            isfield(bt, 'winRate') && isfield(bt, 'numTrades');

        if equityOK && fieldsOK
            [p, f] = pr('T01', 'Backtest execution produces valid equity curve', 'PASS', '', p, f);
        else
            [p, f] = pr('T01', 'Backtest execution produces valid equity curve', 'FAIL', ...
                sprintf('equity=%d fields=%d nEq=%d', equityOK, fieldsOK, numel(bt.equity)), p, f);
        end
    catch ME
        [p, f] = pr('T01', 'Backtest execution produces valid equity curve', 'FAIL', ME.message, p, f);
    end

    % ---- [T02] Backtest metrics are valid ranges ----
    try
        retOK = isfinite(bt.totalReturn);
        sharpeOK = isfinite(bt.sharpeRatio);
        ddOK = bt.maxDrawdown >= 0 && bt.maxDrawdown <= 100;
        wrOK = bt.winRate >= 0 && bt.winRate <= 1;
        tradesOK = bt.numTrades >= 0;

        if retOK && sharpeOK && ddOK && wrOK && tradesOK
            [p, f] = pr('T02', 'Backtest metrics are valid ranges', 'PASS', '', p, f);
        else
            [p, f] = pr('T02', 'Backtest metrics are valid ranges', 'FAIL', ...
                sprintf('ret=%d sharpe=%d dd=%d wr=%d trades=%d', ...
                retOK, sharpeOK, ddOK, wrOK, tradesOK), p, f);
        end
    catch ME
        [p, f] = pr('T02', 'Backtest metrics are valid ranges', 'FAIL', ME.message, p, f);
    end

    % ---- [T03] Optimization heatmap ----
    try
        grid.param1Name = 'qty';
        grid.param1Vals = [50, 100];
        grid.param2Name = 'commission';
        grid.param2Vals = [0, 5];
        grid.metric = 'totalReturn';

        optResult = pb_optimize(strat, bars, grid);

        hmOK = size(optResult.heatmap, 1) == 2 && size(optResult.heatmap, 2) == 2;
        bestOK = isfield(optResult, 'bestParams') && isfield(optResult, 'bestMetric');
        metricOK = strcmp(optResult.metric, 'totalReturn');

        if hmOK && bestOK && metricOK
            [p, f] = pr('T03', 'Optimization heatmap', 'PASS', '', p, f);
        else
            [p, f] = pr('T03', 'Optimization heatmap', 'FAIL', ...
                sprintf('hm=%d best=%d metric=%d', hmOK, bestOK, metricOK), p, f);
        end
    catch ME
        [p, f] = pr('T03', 'Optimization heatmap', 'FAIL', ME.message, p, f);
    end

    % ---- [T04] Tearsheet struct generation ----
    try
        ts = pb_tearsheet(bt);

        hasFields = isfield(ts, 'title') && isfield(ts, 'metrics') && ...
            isfield(ts, 'tradeAnalysis') && isfield(ts, 'equitySummary');
        metricsOK = ts.metrics.totalReturn == bt.totalReturn && ...
            ts.metrics.sharpeRatio == bt.sharpeRatio;
        eqOK = ts.equitySummary.startValue == 1000000 && ...
            ts.equitySummary.numBars == nBars;

        if hasFields && metricsOK && eqOK
            [p, f] = pr('T04', 'Tearsheet struct generation', 'PASS', '', p, f);
        else
            [p, f] = pr('T04', 'Tearsheet struct generation', 'FAIL', ...
                sprintf('fields=%d metrics=%d eq=%d', hasFields, metricsOK, eqOK), p, f);
        end
    catch ME
        [p, f] = pr('T04', 'Tearsheet struct generation', 'FAIL', ME.message, p, f);
    end

    % ---- [T05] Tearsheet HTML export ----
    try
        html = pb_tearsheet(bt, struct('format', 'html', 'title', 'Test Report'));

        isStr = ischar(html);
        hasHtml = contains(html, '<html>') && contains(html, '</html>');
        hasTitle = contains(html, 'Test Report');
        hasMetrics = contains(html, 'Total Return') && contains(html, 'Sharpe');

        if isStr && hasHtml && hasTitle && hasMetrics
            [p, f] = pr('T05', 'Tearsheet HTML export', 'PASS', '', p, f);
        else
            [p, f] = pr('T05', 'Tearsheet HTML export', 'FAIL', ...
                sprintf('str=%d html=%d title=%d metrics=%d', ...
                isStr, hasHtml, hasTitle, hasMetrics), p, f);
        end
    catch ME
        [p, f] = pr('T05', 'Tearsheet HTML export', 'FAIL', ME.message, p, f);
    end

    % ---- [T06] Efficient frontier computation ----
    try
        % 3 assets, 50 observations
        rng(123);
        rets = randn(50, 3) * 0.01;
        rets(:,1) = rets(:,1) + 0.001;  % asset 1 higher return
        rets(:,3) = rets(:,3) - 0.0005; % asset 3 lower return

        ef = pb_efficientFrontier(rets, struct('nPoints', 10, 'riskFree', 0.02));

        frontierOK = numel(ef.risks) == 10 && numel(ef.returns) == 10;
        weightsOK = size(ef.weights, 1) == 10 && size(ef.weights, 2) == 3;
        % Weights should sum to ~1
        wSumOK = all(abs(sum(ef.weights, 2) - 1) < 0.01);
        bestOK = isfield(ef.bestSharpe, 'sharpe') && isfinite(ef.bestSharpe.sharpe);

        if frontierOK && weightsOK && wSumOK && bestOK
            [p, f] = pr('T06', 'Efficient frontier computation', 'PASS', '', p, f);
        else
            [p, f] = pr('T06', 'Efficient frontier computation', 'FAIL', ...
                sprintf('front=%d wt=%d wsum=%d best=%d', ...
                frontierOK, weightsOK, wSumOK, bestOK), p, f);
        end
    catch ME
        [p, f] = pr('T06', 'Efficient frontier computation', 'FAIL', ME.message, p, f);
    end

    % ---- [T07] Export report CSV and JSON ----
    try
        csvResult = pb_exportReport(bt, 'csv');
        csvOK = csvResult.success && ~isempty(csvResult.content) && ...
            contains(csvResult.content, 'Total Return') && ...
            strcmp(csvResult.format, 'csv');

        jsonResult = pb_exportReport(bt, 'json');
        jsonOK = jsonResult.success && ~isempty(jsonResult.content) && ...
            contains(jsonResult.content, 'totalReturn') && ...
            strcmp(jsonResult.format, 'json');

        htmlResult = pb_exportReport(bt, 'html');
        htmlOK = htmlResult.success && contains(htmlResult.content, '<html>');

        if csvOK && jsonOK && htmlOK
            [p, f] = pr('T07', 'Export report CSV, JSON, HTML', 'PASS', '', p, f);
        else
            [p, f] = pr('T07', 'Export report CSV, JSON, HTML', 'FAIL', ...
                sprintf('csv=%d json=%d html=%d', csvOK, jsonOK, htmlOK), p, f);
        end
    catch ME
        [p, f] = pr('T07', 'Export report CSV, JSON, HTML', 'FAIL', ME.message, p, f);
    end

    % ---- [T08] Full analytics pipeline ----
    try
        % Backtest -> Tearsheet -> Export
        strat2 = strat_createStrategy('rsi_sma', {'tech_rsi', 'tech_sma_cross'}, [1, 1]);
        bt2 = pb_backtest(strat2, bars, struct('qty', 50, 'commission', 1));
        ts2 = pb_tearsheet(bt2, struct('format', 'struct', 'title', 'RSI+SMA'));

        pipeOK = bt2.equity(1) == 1000000 && strcmp(ts2.title, 'RSI+SMA');
        metricsOK = ts2.metrics.numTrades == bt2.numTrades;
        genOK = ~isempty(ts2.generated);

        if pipeOK && metricsOK && genOK
            [p, f] = pr('T08', 'Full analytics pipeline (backtest->tearsheet)', 'PASS', '', p, f);
        else
            [p, f] = pr('T08', 'Full analytics pipeline (backtest->tearsheet)', 'FAIL', ...
                sprintf('pipe=%d metrics=%d gen=%d', pipeOK, metricsOK, genOK), p, f);
        end
    catch ME
        [p, f] = pr('T08', 'Full analytics pipeline (backtest->tearsheet)', 'FAIL', ME.message, p, f);
    end

    % ---- Summary ----
    fprintf('\n=== RESULTS: %d PASS, %d FAIL ===\n', p, f);
    if f == 0
        fprintf('=== SPRINT S18: COMPLETE ===\n');
    else
        fprintf('=== SPRINT S18: INCOMPLETE - fix failures then re-run ===\n');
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
