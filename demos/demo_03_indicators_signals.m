function demo_03_indicators_signals()
% DEMO_03_INDICATORS_SIGNALS Tutorial: Technical Indicators & Signals
%
% Requirements: Internet connection, Python with yfinance + pandas-ta.
%
% Run:  demo_03_indicators_signals
%
% What you will see:
%   - 6 months of AAPL data fetched
%   - Technical indicators computed via Python (RSI, SMA, MACD, etc.)
%   - 5 signals dispatched and compared in a table
%   - Signal panel with ranked suggestions
%   - Drill-down on the top signal suggestion
%   - Figure: Price + RSI subplot

    printHeader('DEMO 03: Technical Indicators & Signal Generation');

    % ==================================================================
    % STEP 1: Fetch 6 months of bars
    % ==================================================================
    printStep(1, 'Fetching 6 months of AAPL daily bars from Yahoo Finance');

    endDate   = datestr(now, 'yyyy-mm-dd');
    startDate = datestr(now - 180, 'yyyy-mm-dd');

    try
        bars = yf_getBars('AAPL', startDate, endDate, '1d');
        nBars = numel(bars.close);
        fprintf('  Bars loaded: %d (from %s to %s)\n', nBars, startDate, endDate);
        fprintf('  Last close:  $%.2f\n', bars.close(end));
    catch ME
        fprintf('  ERROR: Could not fetch bars. %s\n', ME.message);
        fprintf('  Ensure Python + yfinance are installed (run install_check).\n');
        return;
    end

    printSeparator();

    % ==================================================================
    % STEP 2: Compute technical indicators via Python bridge
    % ==================================================================
    printStep(2, 'Computing technical indicators via pb_indicators (Python pandas-ta)');

    try
        ind = pb_indicators(bars.close, bars.high, bars.low, bars.open, bars.volume);

        fprintf('  Key indicator values (latest bar):\n\n');

        results = {
            'RSI (14)',        sprintf('%.2f', ind.rsi14(end));
            'SMA (20)',        sprintf('$%.2f', ind.sma20(end));
            'SMA (50)',        sprintf('$%.2f', ind.sma50(end));
            'MACD Histogram',  sprintf('%.4f', ind.macd_hist(end));
            'Bollinger Upper', sprintf('$%.2f', ind.bb_upper(end));
            'Bollinger Lower', sprintf('$%.2f', ind.bb_lower(end));
            'ATR (14)',        sprintf('%.4f', ind.atr14(end));
            'Stochastic %K',   sprintf('%.2f', ind.stoch_k(end));
            'ADX (14)',        sprintf('%.2f', ind.adx14(end));
            'MFI (14)',        sprintf('%.2f', ind.mfi14(end));
        };

        for i = 1:size(results, 1)
            fprintf('    %-20s %s\n', results{i,1}, results{i,2});
        end

        fprintf('\n  Interpreting RSI: <30 = oversold (buy), >70 = overbought (sell)\n');
        fprintf('  Current RSI = %.1f --> %s\n', ind.rsi14(end), ...
            interpretRSI(ind.rsi14(end)));
    catch ME
        fprintf('  ERROR: Could not compute indicators. %s\n', ME.message);
        return;
    end

    printSeparator();

    % ==================================================================
    % STEP 3: Dispatch 5 signals and compare
    % ==================================================================
    printStep(3, 'Dispatching 5 different signals via sf_dispatch');

    signalNames = {'tech_rsi', 'tech_macd', 'tech_sma_cross', ...
                   'tech_bollinger', 'stat_momentum'};

    signals = [];
    tableData = cell(numel(signalNames), 4);

    for i = 1:numel(signalNames)
        try
            sig = sf_dispatch(signalNames{i}, ind, [], 'AAPL');
            signals = [signals, sig]; %#ok<AGROW>
            tableData{i,1} = sig.name;
            tableData{i,2} = sig.direction;
            tableData{i,3} = sprintf('%.3f', sig.strength);
            tableData{i,4} = sprintf('%.3f', sig.confidence);
        catch ME
            tableData{i,1} = signalNames{i};
            tableData{i,2} = 'ERROR';
            tableData{i,3} = '---';
            tableData{i,4} = ME.message(1:min(30, end));
        end
    end

    printTable({'Signal', 'Direction', 'Strength', 'Confidence'}, tableData);

    fprintf('\n  Direction: buy/sell/neutral based on indicator thresholds.\n');
    fprintf('  Strength: how strong the signal is (0-1).\n');
    fprintf('  Confidence: how reliable the signal is (0-1).\n');

    printSeparator();

    % ==================================================================
    % STEP 4: Signal panel - ranked suggestions
    % ==================================================================
    printStep(4, 'Generating ranked signal suggestions via ui_signalPanel');

    try
        sp = ui_signalPanel('create', signalNames);
        sp = ui_signalPanel('generate', sp, ind, [], 'AAPL');

        nSugg = numel(sp.suggestions);
        fprintf('  Generated %d ranked suggestions (sorted by strength x confidence):\n\n', nSugg);

        suggData = cell(min(nSugg, 5), 4);
        for i = 1:min(nSugg, 5)
            s = sp.suggestions(i);
            suggData{i,1} = sprintf('#%d', i);
            suggData{i,2} = s.signalName;
            suggData{i,3} = s.direction;
            suggData{i,4} = sprintf('%.4f', s.rankScore);
        end

        printTable({'Rank', 'Signal', 'Direction', 'Score'}, suggData);
    catch ME
        fprintf('  Note: Signal panel error: %s\n', ME.message);
    end

    printSeparator();

    % ==================================================================
    % STEP 5: Drill down on top suggestion
    % ==================================================================
    printStep(5, 'Drilling down on the #1 ranked suggestion');

    try
        if nSugg > 0
            detail = ui_signalPanel('drillDown', sp, 1);
            fprintf('  Signal:      %s\n', detail.signalName);
            fprintf('  Symbol:      %s\n', detail.symbol);
            fprintf('  Direction:   %s\n', detail.direction);
            fprintf('  Strength:    %.3f\n', detail.strength);
            fprintf('  Confidence:  %.3f\n', detail.confidence);
            fprintf('  Category:    %s\n', detail.category);
            fprintf('  Rank Score:  %.4f (strength x confidence)\n', detail.rankScore);
        else
            fprintf('  No suggestions available to drill down on.\n');
        end
    catch ME
        fprintf('  Drill-down error: %s\n', ME.message);
    end

    printSeparator();

    % ==================================================================
    % STEP 6: Plot price chart + RSI subplot
    % ==================================================================
    printStep(6, 'Plotting price chart with RSI subplot');

    scr = get(0, 'ScreenSize');
    figW = round(scr(3) * 0.55);
    figH = round(scr(4) * 0.50);
    figure('Name', 'Demo 03 - Price + RSI', ...
        'NumberTitle', 'off', 'Position', [80 scr(4)-figH-80 figW figH]);

    % Price chart
    subplot(2, 1, 1);
    plot(1:nBars, bars.close, 'b-', 'LineWidth', 1.2); hold on;
    plot(1:nBars, ind.sma20, 'r-', 'LineWidth', 1);
    plot(1:nBars, ind.sma50, 'Color', [0 0.6 0], 'LineWidth', 1);
    if isfield(ind, 'bb_upper')
        plot(1:nBars, ind.bb_upper, 'm--', 'LineWidth', 0.7);
        plot(1:nBars, ind.bb_lower, 'm--', 'LineWidth', 0.7);
    end
    hold off;
    title(sprintf('AAPL Price with Indicators (%d bars)', nBars));
    ylabel('Price ($)');
    legend('Close', 'SMA20', 'SMA50', 'BB Upper', 'BB Lower', 'Location', 'best');
    grid on;

    % RSI subplot
    subplot(2, 1, 2);
    plot(1:nBars, ind.rsi14, 'b-', 'LineWidth', 1.2); hold on;
    yline(70, 'r--', 'Overbought (70)', 'LineWidth', 1);
    yline(30, 'g--', 'Oversold (30)', 'LineWidth', 1);
    hold off;
    title('RSI (14-period)');
    xlabel('Trading Day');
    ylabel('RSI');
    ylim([0 100]);
    grid on;

    fprintf('  Figure opened: Price chart (top) + RSI (bottom)\n');
    fprintf('  >> RSI above 70 (red line) = overbought, below 30 (green line) = oversold\n');
    fprintf('  >> Bollinger Bands shown as magenta dashed lines\n');

    printDone();
end


% =====================================================================
%  LOCAL HELPERS
% =====================================================================

function s = interpretRSI(rsi)
    if rsi < 30
        s = 'OVERSOLD (potential buy signal)';
    elseif rsi > 70
        s = 'OVERBOUGHT (potential sell signal)';
    else
        s = 'NEUTRAL (no strong signal)';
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

    fmt = '  ';
    for c = 1:nCols
        fmt = [fmt, '%-', num2str(widths(c)), 's']; %#ok<AGROW>
    end
    fmt = [fmt, '\n'];
    fprintf(fmt, headers{:});

    sep = '  ';
    for c = 1:nCols
        sep = [sep, repmat('-', 1, widths(c))]; %#ok<AGROW>
    end
    fprintf('%s\n', sep);

    for r = 1:size(data, 1)
        fprintf(fmt, data{r,:});
    end
end

function printSeparator()
    fprintf('\n%s\n', repmat('-', 1, 65));
end

function printDone()
    fprintf('\n%s\n', repmat('=', 1, 65));
    fprintf('  DEMO 03 COMPLETE\n');
    fprintf('  You have computed indicators and generated trading signals.\n');
    fprintf('  Next: Run demo_04_strategy_backtest to build and test strategies.\n');
    fprintf('%s\n\n', repmat('=', 1, 65));
end
