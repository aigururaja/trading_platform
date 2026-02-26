function demo_05_paper_trading()
% DEMO_05_PAPER_TRADING Tutorial: Paper Trading Simulation
%
% Requirements: Internet connection, Python with yfinance.
%
% Run:  demo_05_paper_trading
%
% What you will see:
%   - User profile created with risk limits
%   - Live quotes fetched for 3 stocks
%   - Market buy orders placed and filled
%   - Portfolio tracked after each trade
%   - P&L calculated per position
%   - Sell order executed, portfolio updated
%   - Limit order that fails to fill (with reason)
%   - Final portfolio summary

    printHeader('DEMO 05: Paper Trading Simulation');

    % ==================================================================
    % STEP 1: Create a trainer profile
    % ==================================================================
    printStep(1, 'Creating a trainer profile for paper trading');

    profile = um_createProfile('demo_trader', 'trainer');
    fprintf('  Username: %s\n', profile.username);
    fprintf('  Role:     %s\n', profile.role);
    fprintf('  Max order value:    $%s\n', addCommas(profile.riskLimits.max_order_value));
    fprintf('  Max position size:  $%s\n', addCommas(profile.riskLimits.max_position_size));

    [allowed, ~] = um_isAllowed(profile, 'paper_trade');
    fprintf('  Paper trade allowed: %s\n', mat2str(allowed));

    printSeparator();

    % ==================================================================
    % STEP 2: Fetch live quotes for 3 stocks
    % ==================================================================
    printStep(2, 'Fetching live quotes for AAPL, MSFT, and GOOGL');

    symbols = {'AAPL', 'MSFT', 'GOOGL'};
    prices = struct();

    for i = 1:numel(symbols)
        try
            q = yf_getQuote(symbols{i});
            prices.(symbols{i}) = q.price;
            fprintf('  %s:  $%.2f  (bid: $%.2f, ask: $%.2f)\n', ...
                symbols{i}, q.price, q.bid, q.ask);
        catch ME
            fprintf('  %s:  ERROR - %s\n', symbols{i}, ME.message);
            prices.(symbols{i}) = 0;
        end
    end

    if prices.AAPL == 0 || prices.MSFT == 0 || prices.GOOGL == 0
        fprintf('\n  Cannot continue without valid prices.\n');
        return;
    end

    printSeparator();

    % ==================================================================
    % STEP 3: Initialize portfolio and place buy orders
    % ==================================================================
    printStep(3, 'Placing 3 market BUY orders');

    portfolio = [];  % Will be initialized with $1M cash

    orders = {
        struct('symbol', 'AAPL',  'side', 'buy', 'qty', 50,  'type', 'market');
        struct('symbol', 'MSFT',  'side', 'buy', 'qty', 30,  'type', 'market');
        struct('symbol', 'GOOGL', 'side', 'buy', 'qty', 20,  'type', 'market');
    };

    for i = 1:numel(orders)
        order = orders{i};
        mktPrice = prices.(order.symbol);

        fill = psim_fill(order, mktPrice);

        if fill.filled
            portfolio = psim_portfolio(portfolio, fill);
            fprintf('  [FILLED] BUY %d shares of %s @ $%.2f = $%s\n', ...
                fill.qty, fill.symbol, fill.fillPrice, addCommas(fill.fillValue));
        else
            fprintf('  [REJECTED] %s: %s\n', order.symbol, fill.reason);
        end
    end

    printSeparator();

    % ==================================================================
    % STEP 4: Display portfolio state
    % ==================================================================
    printStep(4, 'Current portfolio state after buys');

    fprintf('  Cash remaining: $%s\n\n', addCommas(portfolio.cash));

    posHeaders = {'Symbol', 'Qty', 'Avg Cost', 'Market Value'};
    posData = cell(numel(portfolio.positions), 4);
    for i = 1:numel(portfolio.positions)
        pos = portfolio.positions(i);
        mktVal = pos.qty * prices.(pos.symbol);
        posData{i,1} = pos.symbol;
        posData{i,2} = sprintf('%.0f', pos.qty);
        posData{i,3} = sprintf('$%.2f', pos.avgCost);
        posData{i,4} = sprintf('$%s', addCommas(mktVal));
    end

    printTable(posHeaders, posData);

    fprintf('\n  Total positions: %d\n', numel(portfolio.positions));
    fprintf('  Trade history:   %d fills recorded\n', numel(portfolio.history));

    printSeparator();

    % ==================================================================
    % STEP 5: Calculate P&L
    % ==================================================================
    printStep(5, 'Calculating P&L (Profit & Loss) at current prices');

    pnl = psim_pnl(portfolio, prices);

    fprintf('  Portfolio breakdown:\n\n');

    pnlHeaders = {'Symbol', 'Qty', 'Avg Cost', 'Price', 'P&L'};
    pnlData = cell(numel(pnl.positions), 5);
    for i = 1:numel(pnl.positions)
        p = pnl.positions(i);
        pnlData{i,1} = p.symbol;
        pnlData{i,2} = sprintf('%.0f', p.qty);
        pnlData{i,3} = sprintf('$%.2f', p.avgCost);
        pnlData{i,4} = sprintf('$%.2f', p.currentPrice);
        if p.unrealizedPnl >= 0
            pnlData{i,5} = sprintf('+$%.2f', p.unrealizedPnl);
        else
            pnlData{i,5} = sprintf('-$%.2f', abs(p.unrealizedPnl));
        end
    end

    printTable(pnlHeaders, pnlData);

    fprintf('\n  Cash:            $%s\n', addCommas(pnl.cash));
    fprintf('  Total exposure:  $%s\n', addCommas(pnl.totalExposure));
    fprintf('  Unrealized P&L:  $%.2f\n', pnl.unrealized);
    fprintf('  Portfolio value:  $%s\n', addCommas(pnl.portfolioValue));

    printSeparator();

    % ==================================================================
    % STEP 6: Sell one position
    % ==================================================================
    printStep(6, 'Selling entire AAPL position');

    sellOrder = struct('symbol', 'AAPL', 'side', 'sell', ...
        'qty', 50, 'type', 'market');

    sellFill = psim_fill(sellOrder, prices.AAPL);

    if sellFill.filled
        portfolio = psim_portfolio(portfolio, sellFill);
        fprintf('  [FILLED] SELL %d shares of AAPL @ $%.2f = $%s\n', ...
            sellFill.qty, sellFill.fillPrice, addCommas(sellFill.fillValue));
        fprintf('  Cash after sell: $%s\n', addCommas(portfolio.cash));
        fprintf('  Remaining positions: %d\n', numel(portfolio.positions));
    end

    printSeparator();

    % ==================================================================
    % STEP 7: Place a limit order that does NOT fill
    % ==================================================================
    printStep(7, 'Placing a limit BUY order that will NOT fill');

    % Set limit price well below current market
    limitPrice = round(prices.AAPL * 0.80, 2);  % 20% below market
    limitOrder = struct('symbol', 'AAPL', 'side', 'buy', 'qty', 25, ...
        'type', 'limit', 'limitPrice', limitPrice);

    fprintf('  Order: BUY 25 shares of AAPL\n');
    fprintf('  Type:  LIMIT @ $%.2f\n', limitPrice);
    fprintf('  Market price: $%.2f\n', prices.AAPL);
    fprintf('  (Limit is 20%% below market, so it should NOT fill)\n\n');

    limitFill = psim_fill(limitOrder, prices.AAPL);

    if limitFill.filled
        fprintf('  [FILLED] Unexpected - order filled at $%.2f\n', limitFill.fillPrice);
    else
        fprintf('  [NOT FILLED] Reason: %s\n', limitFill.reason);
        fprintf('  >> This is expected! The market price ($%.2f) is above\n', prices.AAPL);
        fprintf('     the limit price ($%.2f), so the buy order waits.\n', limitPrice);
    end

    printSeparator();

    % ==================================================================
    % STEP 8: Final portfolio summary
    % ==================================================================
    printStep(8, 'Final portfolio summary');

    pnlFinal = psim_pnl(portfolio, prices);

    fprintf('  ---- FINAL PORTFOLIO ----\n\n');
    fprintf('  Cash:            $%s\n', addCommas(pnlFinal.cash));
    fprintf('  Total exposure:  $%s\n', addCommas(pnlFinal.totalExposure));
    fprintf('  Unrealized P&L:  $%.2f\n', pnlFinal.unrealized);
    fprintf('  Portfolio value:  $%s\n', addCommas(pnlFinal.portfolioValue));
    fprintf('  Open positions:  %d\n', numel(portfolio.positions));
    fprintf('  Total fills:     %d\n', numel(portfolio.history));

    if numel(portfolio.positions) > 0
        fprintf('\n  Open positions:\n');
        for i = 1:numel(portfolio.positions)
            pos = portfolio.positions(i);
            fprintf('    %s: %d shares @ $%.2f avg cost\n', ...
                pos.symbol, pos.qty, pos.avgCost);
        end
    end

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
    fprintf('  DEMO 05 COMPLETE\n');
    fprintf('  You have simulated a full paper trading session:\n');
    fprintf('  buy orders, portfolio tracking, P&L, selling, and limit orders.\n');
    fprintf('  Next: Run demo_06_ate_engine to automate trading with the ATE.\n');
    fprintf('%s\n\n', repmat('=', 1, 65));
end
