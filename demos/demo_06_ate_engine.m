function demo_06_ate_engine()
% DEMO_06_ATE_ENGINE Tutorial: Automated Trading Engine (ATE)
%
% Requirements: Internet connection, Python with yfinance + pandas-ta.
%
% Run:  demo_06_ate_engine
%
% What you will see:
%   - ATE engine created with a user profile
%   - 2 strategies added to the engine
%   - Engine processes historical bars one-by-one
%   - Status updates every 10 bars
%   - Engine paused and resumed mid-run
%   - Final trade log displayed in a table

    printHeader('DEMO 06: Automated Trading Engine (ATE)');

    % ==================================================================
    % STEP 1: Create profile and ATE engine
    % ==================================================================
    printStep(1, 'Creating a live_trader profile and ATE engine');

    profile = um_createProfile('ate_demo_user', 'live_trader');
    fprintf('  Profile: %s (role: %s)\n', profile.username, profile.role);

    eng = ate_create('demo_engine', profile, struct( ...
        'maxOpenPositions', 5, ...
        'defaultQty', 50, ...
        'minScore', 0.1, ...
        'cooldownBars', 3));

    fprintf('  Engine name:         %s\n', eng.name);
    fprintf('  State:               %s\n', eng.state);
    fprintf('  Max open positions:  %d\n', eng.options.maxOpenPositions);
    fprintf('  Default quantity:    %d shares\n', eng.options.defaultQty);
    fprintf('  Min score:           %.2f\n', eng.options.minScore);
    fprintf('  Cooldown bars:       %d\n', eng.options.cooldownBars);

    printSeparator();

    % ==================================================================
    % STEP 2: Create and add 2 strategies
    % ==================================================================
    printStep(2, 'Adding 2 strategies to the ATE engine');

    strat1 = strat_createStrategy('RSI_MACD', ...
        {'tech_rsi', 'tech_macd'}, [0.6, 0.4]);
    eng = ate_addStrategy(eng, strat1);
    fprintf('  Added: "%s" (tech_rsi: 0.60, tech_macd: 0.40)\n', strat1.name);

    strat2 = strat_createStrategy('Momentum_Bollinger', ...
        {'stat_momentum', 'tech_bollinger'}, [0.5, 0.5]);
    eng = ate_addStrategy(eng, strat2);
    fprintf('  Added: "%s" (stat_momentum: 0.50, tech_bollinger: 0.50)\n', strat2.name);

    fprintf('  Total strategies: %d\n', numel(eng.strategies));

    printSeparator();

    % ==================================================================
    % STEP 3: Fetch historical data
    % ==================================================================
    printStep(3, 'Fetching 3 months of AAPL bars for the ATE to process');

    endDate   = datestr(now, 'yyyy-mm-dd');
    startDate = datestr(now - 90, 'yyyy-mm-dd');

    try
        bars = yf_getBars('AAPL', startDate, endDate, '1d');
        nBars = numel(bars.close);
        fprintf('  Bars loaded: %d\n', nBars);
        fprintf('  Price range: $%.2f - $%.2f\n', min(bars.low), max(bars.high));
    catch ME
        fprintf('  ERROR: %s\n', ME.message);
        return;
    end

    printSeparator();

    % ==================================================================
    % STEP 4: Start engine and process bars
    % ==================================================================
    printStep(4, 'Starting the ATE engine and processing bars');

    eng = ate_setState(eng, 'running');
    fprintf('  Engine state: %s\n\n', eng.state);

    % We need enough data for indicators (at least 50 bars)
    startBar = max(51, 2);
    pauseBar = startBar + round((nBars - startBar) / 2);  % Pause halfway

    fprintf('  Processing bars %d to %d...\n\n', startBar, nBars);

    for i = startBar:nBars
        % Compute indicators from data up to bar i
        try
            ind = pb_indicators(bars.close(1:i), bars.high(1:i), ...
                bars.low(1:i), bars.open(1:i), bars.volume(1:i));

            % Previous indicators
            if i > startBar
                prevInd = pb_indicators(bars.close(1:i-1), bars.high(1:i-1), ...
                    bars.low(1:i-1), bars.open(1:i-1), bars.volume(1:i-1));
            else
                prevInd = [];
            end

            % Execute bar
            [eng, results] = ate_executeBar(eng, ind, prevInd, 'AAPL', bars.close(i));
        catch
            % Some bars may fail indicator computation — skip silently
            continue;
        end

        % Print status every 10 bars
        if mod(i - startBar, 10) == 0
            status = ate_getStatus(eng);
            fprintf('  Bar %3d/%d | Price: $%.2f | Trades: %d | State: %s\n', ...
                i, nBars, bars.close(i), status.numTrades, status.state);
        end

        % STEP 5: Pause mid-run
        if i == pauseBar
            fprintf('\n');
            printStep(5, 'Pausing the engine mid-run');

            eng = ate_setState(eng, 'paused');
            status = ate_getStatus(eng);
            fprintf('  Engine PAUSED at bar %d\n', i);
            fprintf('  State: %s | Bars processed: %d | Trades so far: %d\n', ...
                status.state, status.barCount, status.numTrades);

            fprintf('\n  Resuming engine...\n\n');
            eng = ate_setState(eng, 'running');
        end
    end

    printSeparator();

    % ==================================================================
    % STEP 6: Final engine status
    % ==================================================================
    printStep(6, 'Final engine status after processing all bars');

    status = ate_getStatus(eng);
    fprintf('  Engine name:     %s\n', status.name);
    fprintf('  Final state:     %s\n', status.state);
    fprintf('  Strategies:      %d\n', status.numStrategies);
    fprintf('  Bars processed:  %d\n', status.barCount);
    fprintf('  Total trades:    %d\n', status.numTrades);
    fprintf('    Buy trades:    %d\n', status.numBuyTrades);
    fprintf('    Sell trades:   %d\n', status.numSellTrades);

    printSeparator();

    % ==================================================================
    % STEP 7: Display trade log
    % ==================================================================
    printStep(7, 'Displaying the full trade log');

    try
        tradeLog = ate_getTradeLog(eng);
        nTrades = numel(tradeLog);

        if nTrades == 0
            fprintf('  No trades were generated.\n');
            fprintf('  This can happen if the minimum score threshold was not met.\n');
            fprintf('  Try lowering minScore or using different strategies.\n');
        else
            fprintf('  %d trades recorded:\n\n', nTrades);

            maxShow = min(nTrades, 20);
            logHeaders = {'#', 'Direction', 'Symbol', 'Qty', 'Price', 'Bar'};
            logData = cell(maxShow, 6);

            for i = 1:maxShow
                t = tradeLog{i};
                logData{i,1} = sprintf('%d', i);
                if isfield(t, 'direction')
                    logData{i,2} = t.direction;
                elseif isfield(t, 'side')
                    logData{i,2} = t.side;
                else
                    logData{i,2} = '?';
                end
                logData{i,3} = t.symbol;
                if isfield(t, 'qty')
                    logData{i,4} = sprintf('%d', t.qty);
                else
                    logData{i,4} = '---';
                end
                if isfield(t, 'price')
                    logData{i,5} = sprintf('$%.2f', t.price);
                else
                    logData{i,5} = '---';
                end
                if isfield(t, 'bar')
                    logData{i,6} = sprintf('%d', t.bar);
                else
                    logData{i,6} = '---';
                end
            end

            printTable(logHeaders, logData);

            if nTrades > maxShow
                fprintf('\n  ... and %d more trades (showing first %d)\n', ...
                    nTrades - maxShow, maxShow);
            end
        end
    catch ME
        fprintf('  Could not retrieve trade log: %s\n', ME.message);
    end

    printSeparator();

    % ==================================================================
    % STEP 8: Stop the engine
    % ==================================================================
    printStep(8, 'Stopping the ATE engine (Emergency Stop)');

    eng = ate_setState(eng, 'stopped');
    fprintf('  Engine state: %s\n', eng.state);
    fprintf('  The engine is now fully stopped.\n');
    fprintf('  In the dashboard, this is triggered by the EMERGENCY STOP button.\n');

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
    fprintf('  DEMO 06 COMPLETE\n');
    fprintf('  You have run the Automated Trading Engine bar-by-bar,\n');
    fprintf('  including pause/resume and trade log review.\n\n');
    fprintf('  === ALL 6 TUTORIALS COMPLETE ===\n');
    fprintf('  You have explored every major feature of the platform:\n');
    fprintf('    Demo 01: User profiles, permissions, risk limits\n');
    fprintf('    Demo 02: Market data fetching and charting\n');
    fprintf('    Demo 03: Technical indicators and signal generation\n');
    fprintf('    Demo 04: Strategy creation and backtesting\n');
    fprintf('    Demo 05: Paper trading simulation\n');
    fprintf('    Demo 06: Automated Trading Engine\n\n');
    fprintf('  To open the full dashboard:\n');
    fprintf('    profile = um_createProfile(''your_name'', ''trainer'');\n');
    fprintf('    dash = ui_createDashboard(profile, struct(''headless'', false));\n');
    fprintf('%s\n\n', repmat('=', 1, 65));
end
