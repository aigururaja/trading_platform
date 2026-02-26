function result = pb_backtest(strategy, bars, options)
% PB_BACKTEST Run a strategy backtest over historical bar data
%
% Description:
%   Simulates a strategy over historical OHLCV bars. Tracks equity
%   curve, trades, drawdown, and performance metrics. Pure MATLAB.
%
% Inputs:
%   strategy - struct from strat_createStrategy
%   bars     - struct with .dates, .open, .high, .low, .close, .volume
%   options  - struct (optional) with:
%     .initialCash - double (default 1000000)
%     .qty         - double, shares per trade (default 100)
%     .commission  - double, per-trade cost (default 0)
%
% Outputs:
%   result - struct with:
%     .equity      - double array, equity curve
%     .trades      - struct array of executed trades
%     .totalReturn - double, total return percentage
%     .sharpeRatio - double, annualized Sharpe ratio
%     .maxDrawdown - double, max drawdown percentage
%     .winRate     - double, fraction of winning trades
%     .numTrades   - double, total trades
%     .dates       - cell array of dates
%
% Example:
%   result = pb_backtest(strat, bars);

    if nargin < 3, options = struct(); end
    if ~isfield(options, 'initialCash'), options.initialCash = 1000000; end
    if ~isfield(options, 'qty'),         options.qty = 100; end
    if ~isfield(options, 'commission'),  options.commission = 0; end

    nBars = numel(bars.close);
    equity = zeros(1, nBars);
    cash = options.initialCash;
    position = 0;  % shares held
    avgCost = 0;
    trades = struct('bar', {}, 'date', {}, 'side', {}, 'qty', {}, ...
        'price', {}, 'pnl', {});

    for i = 2:nBars
        % Build indicators from available data
        ind = buildIndicators(bars, i);
        prevInd = buildIndicators(bars, i-1);

        % Evaluate strategy
        try
            rec = strat_evaluate(strategy, ind, prevInd, 'BACKTEST');
        catch
            equity(i) = cash + position * bars.close(i);
            continue;
        end

        price = bars.close(i);

        % Execute based on recommendation
        if strcmp(rec.direction, 'buy') && rec.score > 0.1 && position == 0
            buyQty = min(options.qty, floor((cash - options.commission) / price));
            if buyQty > 0
                cost = buyQty * price + options.commission;
                cash = cash - cost;
                position = buyQty;
                avgCost = price;
                t.bar = i; t.date = bars.dates{i}; t.side = 'buy';
                t.qty = buyQty; t.price = price; t.pnl = 0;
                trades(end+1) = t; %#ok<AGROW>
            end
        elseif strcmp(rec.direction, 'sell') && position > 0
            proceeds = position * price - options.commission;
            tradePnl = (price - avgCost) * position - options.commission;
            cash = cash + proceeds;
            t.bar = i; t.date = bars.dates{i}; t.side = 'sell';
            t.qty = position; t.price = price; t.pnl = tradePnl;
            trades(end+1) = t; %#ok<AGROW>
            position = 0;
            avgCost = 0;
        end

        equity(i) = cash + position * price;
    end
    equity(1) = options.initialCash;

    % Compute metrics
    result.equity      = equity;
    result.trades      = trades;
    result.dates       = bars.dates;
    result.numTrades   = numel(trades);
    result.totalReturn = (equity(end) - options.initialCash) / options.initialCash * 100;

    % Sharpe ratio (annualized, assuming daily bars)
    returns = diff(equity) ./ max(equity(1:end-1), 1);
    if std(returns) > 0
        result.sharpeRatio = (mean(returns) / std(returns)) * sqrt(252);
    else
        result.sharpeRatio = 0;
    end

    % Max drawdown
    peak = equity(1);
    maxDD = 0;
    for i = 2:nBars
        if equity(i) > peak, peak = equity(i); end
        dd = (peak - equity(i)) / peak;
        if dd > maxDD, maxDD = dd; end
    end
    result.maxDrawdown = maxDD * 100;

    % Win rate
    wins = 0;
    sellTrades = 0;
    for i = 1:numel(trades)
        if strcmp(trades(i).side, 'sell')
            sellTrades = sellTrades + 1;
            if trades(i).pnl > 0, wins = wins + 1; end
        end
    end
    if sellTrades > 0
        result.winRate = wins / sellTrades;
    else
        result.winRate = 0;
    end
end


function ind = buildIndicators(bars, idx)
% Build a minimal indicator struct from bar data up to index idx
    n = min(idx, numel(bars.close));
    c = bars.close(1:n);

    ind.rsi14 = 50;  % default neutral
    if n >= 15
        gains = max(diff(c(end-14:end)), 0);
        losses = max(-diff(c(end-14:end)), 0);
        avgGain = mean(gains);
        avgLoss = mean(losses);
        if avgLoss > 0
            rs = avgGain / avgLoss;
            ind.rsi14 = 100 - 100/(1+rs);
        else
            ind.rsi14 = 100;
        end
    end

    if n >= 20, ind.sma20 = mean(c(end-19:end)); else, ind.sma20 = c(end); end
    if n >= 50, ind.sma50 = mean(c(end-49:end)); else, ind.sma50 = c(end); end
    ind.currentPrice = c(end);
    ind.stdDev = std(c(max(1,end-19):end));
end
