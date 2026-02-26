function demo_02_market_data()
% DEMO_02_MARKET_DATA Tutorial: Fetching & Plotting Market Data
%
% Requirements: Internet connection, Python with yfinance installed.
% Run install_check first if unsure.
%
% Run:  demo_02_market_data
%
% What you will see:
%   - Live quote for AAPL (price, bid, ask, volume)
%   - 3 months of daily OHLCV bars fetched from Yahoo Finance
%   - Figure 1: Closing price line chart with SMA20 & SMA50 overlays
%   - Figure 2: Candlestick-style chart with volume subplot

    printHeader('DEMO 02: Fetching & Plotting Market Data');

    % ==================================================================
    % STEP 1: Fetch a live quote
    % ==================================================================
    printStep(1, 'Fetching a live quote for AAPL from Yahoo Finance');

    try
        quote = yf_getQuote('AAPL');
        fprintf('  Symbol:    %s\n', quote.symbol);
        fprintf('  Price:     $%.2f\n', quote.price);
        fprintf('  Bid:       $%.2f\n', quote.bid);
        fprintf('  Ask:       $%.2f\n', quote.ask);
        fprintf('  Volume:    %s\n', addCommas(quote.volume));
        fprintf('  Provider:  %s\n', quote.provider);
    catch ME
        fprintf('  ERROR: Could not fetch quote.\n');
        fprintf('  %s\n', ME.message);
        fprintf('  Make sure Python and yfinance are installed (run install_check).\n');
        return;
    end

    printSeparator();

    % ==================================================================
    % STEP 2: Fetch 3 months of daily bars
    % ==================================================================
    printStep(2, 'Fetching 3 months of daily OHLCV bars for AAPL');

    endDate   = datestr(now, 'yyyy-mm-dd');
    startDate = datestr(now - 90, 'yyyy-mm-dd');

    try
        bars = yf_getBars('AAPL', startDate, endDate, '1d');
        nBars = numel(bars.close);
        fprintf('  Date range:  %s to %s\n', startDate, endDate);
        fprintf('  Bars loaded: %d\n', nBars);
        fprintf('  First close: $%.2f\n', bars.close(1));
        fprintf('  Last close:  $%.2f\n', bars.close(end));
        fprintf('  High:        $%.2f\n', max(bars.high));
        fprintf('  Low:         $%.2f\n', min(bars.low));
    catch ME
        fprintf('  ERROR: Could not fetch bars.\n');
        fprintf('  %s\n', ME.message);
        return;
    end

    printSeparator();

    % ==================================================================
    % STEP 3: Plot closing prices with SMA overlays
    % ==================================================================
    printStep(3, 'Plotting closing prices with SMA20 and SMA50 overlays');

    sma20 = movmean(bars.close, 20);
    sma50 = movmean(bars.close, 50);

    scr = get(0, 'ScreenSize');
    figW = round(scr(3) * 0.55);
    figH = round(scr(4) * 0.40);
    fig1 = figure('Name', 'Demo 02 - Price Chart with SMAs', ...
        'NumberTitle', 'off', 'Position', [80 scr(4)-figH-80 figW figH]);

    plot(1:nBars, bars.close, 'b-', 'LineWidth', 1.5); hold on;
    plot(1:nBars, sma20, 'r-', 'LineWidth', 1);
    plot(1:nBars, sma50, 'g-', 'LineWidth', 1);
    hold off;

    title(sprintf('AAPL Closing Price (%s to %s)', startDate, endDate));
    xlabel('Trading Day');
    ylabel('Price ($)');
    legend('Close', 'SMA 20', 'SMA 50', 'Location', 'best');
    grid on;

    fprintf('  Figure 1 opened: Line chart with SMA20 (red) and SMA50 (green)\n');
    fprintf('  >> You should see the closing price trend with two moving averages.\n');

    printSeparator();

    % ==================================================================
    % STEP 4: Plot candlestick chart with volume
    % ==================================================================
    printStep(4, 'Plotting candlestick chart with volume bars');

    figH2 = round(scr(4) * 0.50);
    fig2 = figure('Name', 'Demo 02 - Candlestick + Volume', ...
        'NumberTitle', 'off', 'Position', [120 scr(4)-figH2-120 figW figH2]);

    % --- Top subplot: Candlestick chart ---
    subplot(2, 1, 1);
    hold on;
    for i = 1:nBars
        % High-Low wick
        plot([i i], [bars.low(i) bars.high(i)], 'k-', 'LineWidth', 0.5);

        % Open-Close body
        if bars.close(i) >= bars.open(i)
            % Green candle (up day)
            rectangle('Position', [i-0.3, bars.open(i), 0.6, max(bars.close(i)-bars.open(i), 0.01)], ...
                'FaceColor', [0.15 0.72 0.35], 'EdgeColor', [0.15 0.72 0.35]);
        else
            % Red candle (down day)
            rectangle('Position', [i-0.3, bars.close(i), 0.6, max(bars.open(i)-bars.close(i), 0.01)], ...
                'FaceColor', [0.82 0.18 0.18], 'EdgeColor', [0.82 0.18 0.18]);
        end
    end

    % Add SMA overlays
    plot(1:nBars, sma20, 'r-', 'LineWidth', 1);
    plot(1:nBars, sma50, 'Color', [0 0.6 0], 'LineWidth', 1);
    hold off;

    title(sprintf('AAPL Candlestick Chart (%d bars)', nBars));
    ylabel('Price ($)');
    xlim([0.5, nBars+0.5]);
    legend('', 'SMA 20', 'SMA 50', 'Location', 'best');
    grid on;

    % --- Bottom subplot: Volume bars ---
    subplot(2, 1, 2);
    colors = zeros(nBars, 3);
    for i = 1:nBars
        if bars.close(i) >= bars.open(i)
            colors(i,:) = [0.15 0.72 0.35];  % green
        else
            colors(i,:) = [0.82 0.18 0.18];  % red
        end
    end

    hold on;
    for i = 1:nBars
        bar(i, bars.volume(i), 0.6, 'FaceColor', colors(i,:), 'EdgeColor', 'none');
    end
    hold off;

    title('Volume');
    xlabel('Trading Day');
    ylabel('Volume');
    xlim([0.5, nBars+0.5]);
    grid on;

    fprintf('  Figure 2 opened: Candlestick chart (top) + Volume bars (bottom)\n');
    fprintf('  >> Green candles = up days, Red candles = down days.\n');
    fprintf('  >> Volume bars match the candle colors.\n');

    printSeparator();

    % ==================================================================
    % STEP 5: Summary statistics
    % ==================================================================
    printStep(5, 'Summary statistics for the fetched data');

    returns = diff(bars.close) ./ bars.close(1:end-1) * 100;

    fprintf('  Total bars:        %d\n', nBars);
    fprintf('  Period return:     %.2f%%\n', (bars.close(end)/bars.close(1) - 1)*100);
    fprintf('  Average daily:     %.3f%%\n', mean(returns));
    fprintf('  Max daily gain:    %.2f%%\n', max(returns));
    fprintf('  Max daily loss:    %.2f%%\n', min(returns));
    fprintf('  Daily volatility:  %.3f%%\n', std(returns));
    fprintf('  Average volume:    %s\n', addCommas(round(mean(bars.volume))));

    printDone();
end


% =====================================================================
%  LOCAL HELPERS
% =====================================================================

function s = addCommas(n)
    s = sprintf('%.0f', n);
    if length(s) > 3
        idx = length(s):-3:4;
        for i = 1:numel(idx)
            s = [s(1:idx(i)-1), ',', s(idx(i):end)]; %#ok<AGROW>
        end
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

function printSeparator()
    fprintf('\n%s\n', repmat('-', 1, 65));
end

function printDone()
    fprintf('\n%s\n', repmat('=', 1, 65));
    fprintf('  DEMO 02 COMPLETE\n');
    fprintf('  You have fetched live market data and created price charts.\n');
    fprintf('  Next: Run demo_03_indicators_signals to analyze this data.\n');
    fprintf('%s\n\n', repmat('=', 1, 65));
end
