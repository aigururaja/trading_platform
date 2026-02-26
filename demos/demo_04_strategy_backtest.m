function demo_04_strategy_backtest()
% DEMO_04_STRATEGY_BACKTEST Tutorial: Strategies & Backtesting
%
% Requirements: Internet connection, Python with yfinance + pandas-ta.
%
% Run:  demo_04_strategy_backtest
%
% What you will see:
%   - 3 strategies created with different signal combinations
%   - Each strategy evaluated on current market data
%   - Backtest results compared in a table
%   - Figure: Equity curves + drawdown comparison

    printHeader('DEMO 04: Strategy Creation & Backtesting');

    % ==================================================================
    % STEP 1: Fetch 1 year of SPY data
    % ==================================================================
    printStep(1, 'Fetching 1 year of SPY daily bars for backtesting');

    endDate   = datestr(now, 'yyyy-mm-dd');
    startDate = datestr(now - 365, 'yyyy-mm-dd');

    try
        bars = yf_getBars('SPY', startDate, endDate, '1d');
        nBars = numel(bars.close);
        fprintf('  Bars loaded: %d\n', nBars);
        fprintf('  Date range:  %s to %s\n', startDate, endDate);
        fprintf('  Start price: $%.2f\n', bars.close(1));
        fprintf('  End price:   $%.2f\n', bars.close(end));
        fprintf('  Buy & hold:  %.1f%%\n', (bars.close(end)/bars.close(1) - 1)*100);
    catch ME
        fprintf('  ERROR: Could not fetch bars. %s\n', ME.message);
        return;
    end

    printSeparator();

    % ==================================================================
    % STEP 2: Create 3 different strategies
    % ==================================================================
    printStep(2, 'Creating 3 strategies with different signal combinations');

    strat1 = strat_createStrategy('RSI_Only', ...
        {'tech_rsi'}, [1.0]);
    fprintf('  Strategy 1: "%s"\n', strat1.name);
    fprintf('    Signals: tech_rsi (weight: 1.00)\n');

    strat2 = strat_createStrategy('MACD_Momentum', ...
        {'tech_macd', 'stat_momentum'}, [0.6, 0.4]);
    fprintf('  Strategy 2: "%s"\n', strat2.name);
    fprintf('    Signals: tech_macd (0.60), stat_momentum (0.40)\n');

    strat3 = strat_createStrategy('Multi_Signal', ...
        {'tech_rsi', 'tech_macd', 'tech_bollinger', 'stat_momentum'}, ...
        [0.3, 0.3, 0.2, 0.2]);
    fprintf('  Strategy 3: "%s"\n', strat3.name);
    fprintf('    Signals: tech_rsi (0.30), tech_macd (0.30),\n');
    fprintf('             tech_bollinger (0.20), stat_momentum (0.20)\n');

    strategies = {strat1, strat2, strat3};

    printSeparator();

    % ==================================================================
    % STEP 3: Evaluate strategies on latest data
    % ==================================================================
    printStep(3, 'Evaluating all strategies on the latest bar');

    try
        ind = pb_indicators(bars.close, bars.high, bars.low, bars.open, bars.volume);

        for i = 1:3
            rec = strat_evaluate(strategies{i}, ind, [], 'SPY');
            fprintf('  %-16s -> Direction: %-8s  Score: %+.3f  Confidence: %.3f\n', ...
                strategies{i}.name, rec.direction, rec.score, rec.avgConfidence);
        end

        fprintf('\n  Score > +0.1 = buy signal, Score < -0.1 = sell signal\n');
    catch ME
        fprintf('  Evaluation error: %s\n', ME.message);
    end

    printSeparator();

    % ==================================================================
    % STEP 4: Backtest all 3 strategies
    % ==================================================================
    printStep(4, 'Backtesting all 3 strategies over the historical data');

    % pb_backtest expects bars.dates (cell array), but yf_getBars returns
    % bars.timestamps (datetime). Convert:
    btBars = bars;
    btBars.dates = cellstr(datestr(bars.timestamps, 'yyyy-mm-dd'));

    btResults = cell(1, 3);
    for i = 1:3
        try
            btResults{i} = pb_backtest(strategies{i}, btBars);
        catch ME
            fprintf('  Backtest error for %s: %s\n', strategies{i}.name, ME.message);
            btResults{i} = struct('totalReturn', 0, 'sharpeRatio', 0, ...
                'maxDrawdown', 0, 'winRate', 0, 'numTrades', 0, ...
                'equity', ones(1, nBars) * 1000000);
        end
    end

    printSeparator();

    % ==================================================================
    % STEP 5: Display comparison table
    % ==================================================================
    printStep(5, 'Comparing backtest results');

    fprintf('  Initial capital: $1,000,000\n\n');

    headers = {'Strategy', 'Return', 'Sharpe', 'Max DD', 'Win Rate', 'Trades'};
    tableData = cell(3, 6);
    for i = 1:3
        r = btResults{i};
        tableData{i,1} = strategies{i}.name;
        tableData{i,2} = sprintf('%.2f%%', r.totalReturn);
        tableData{i,3} = sprintf('%.3f', r.sharpeRatio);
        tableData{i,4} = sprintf('%.2f%%', r.maxDrawdown);
        tableData{i,5} = sprintf('%.1f%%', r.winRate * 100);
        tableData{i,6} = sprintf('%d', r.numTrades);
    end

    printTable(headers, tableData);

    fprintf('\n  Key metrics explained:\n');
    fprintf('    Return:   Total profit/loss as %% of initial capital\n');
    fprintf('    Sharpe:   Risk-adjusted return (higher is better, >1 is good)\n');
    fprintf('    Max DD:   Largest peak-to-trough decline (lower is better)\n');
    fprintf('    Win Rate: %% of sell trades that were profitable\n');

    printSeparator();

    % ==================================================================
    % STEP 6: Plot equity curves and drawdowns
    % ==================================================================
    printStep(6, 'Plotting equity curves and drawdown comparison');

    scr = get(0, 'ScreenSize');
    figW = round(scr(3) * 0.55);
    figH = round(scr(4) * 0.55);
    figure('Name', 'Demo 04 - Strategy Comparison', ...
        'NumberTitle', 'off', 'Position', [80 scr(4)-figH-80 figW figH]);

    colors = {[0.20 0.47 0.93], [0.85 0.32 0.10], [0.13 0.70 0.30]};
    names = {strat1.name, strat2.name, strat3.name};

    % --- Top subplot: Equity curves ---
    subplot(2, 1, 1);
    hold on;
    for i = 1:3
        plot(btResults{i}.equity, 'Color', colors{i}, 'LineWidth', 1.5);
    end
    yline(1000000, 'k--', 'Initial Capital', 'LineWidth', 0.8);
    hold off;

    title('Equity Curves - Strategy Comparison');
    ylabel('Portfolio Value ($)');
    legend([names, {'Initial Capital'}], 'Location', 'best');
    grid on;

    % --- Bottom subplot: Drawdown curves ---
    subplot(2, 1, 2);
    hold on;
    for i = 1:3
        eq = btResults{i}.equity;
        peak = eq(1);
        dd = zeros(size(eq));
        for j = 2:numel(eq)
            if eq(j) > peak, peak = eq(j); end
            dd(j) = (peak - eq(j)) / peak * 100;
        end
        plot(dd, 'Color', colors{i}, 'LineWidth', 1.2);
    end
    hold off;

    title('Drawdown Comparison');
    xlabel('Trading Day');
    ylabel('Drawdown (%)');
    legend(names, 'Location', 'best');
    set(gca, 'YDir', 'reverse');
    grid on;

    fprintf('  Figure opened: Equity curves (top) + Drawdowns (bottom)\n');
    fprintf('  >> Compare how each strategy grows capital and manages risk.\n');
    fprintf('  >> Lower drawdown = better risk management.\n');

    printDone();
end


% =====================================================================
%  LOCAL HELPERS
% =====================================================================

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
    fprintf('  DEMO 04 COMPLETE\n');
    fprintf('  You have created strategies, backtested them, and compared results.\n');
    fprintf('  Next: Run demo_05_paper_trading to simulate live trading.\n');
    fprintf('%s\n\n', repmat('=', 1, 65));
end
