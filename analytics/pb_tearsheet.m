function result = pb_tearsheet(backtestResult, options)
% PB_TEARSHEET Generate a performance tearsheet from backtest results
%
% Description:
%   Creates a structured tearsheet report with key metrics,
%   performance summary, and trade analysis. Optionally exports
%   to HTML string.
%
% Inputs:
%   backtestResult - struct from pb_backtest
%   options        - struct (optional) with:
%     .format - char, 'struct' or 'html' (default 'struct')
%     .title  - char, report title
%
% Outputs:
%   result - struct (if format='struct') or char (if format='html')
%     struct fields: .title, .metrics, .tradeAnalysis, .equitySummary
%
% Example:
%   ts = pb_tearsheet(btResult, struct('format', 'html'));

    if nargin < 2, options = struct(); end
    if ~isfield(options, 'format'), options.format = 'struct'; end
    if ~isfield(options, 'title'),  options.title = 'Backtest Tearsheet'; end

    bt = backtestResult;

    % Core metrics
    metrics.totalReturn  = bt.totalReturn;
    metrics.sharpeRatio  = bt.sharpeRatio;
    metrics.maxDrawdown  = bt.maxDrawdown;
    metrics.winRate      = bt.winRate;
    metrics.numTrades    = bt.numTrades;
    metrics.finalEquity  = bt.equity(end);
    metrics.initialEquity = bt.equity(1);

    % Trade analysis
    ta.totalTrades = bt.numTrades;
    ta.buyTrades = 0; ta.sellTrades = 0;
    ta.totalPnl = 0; ta.avgPnl = 0;
    ta.bestTrade = 0; ta.worstTrade = 0;

    for i = 1:numel(bt.trades)
        if strcmp(bt.trades(i).side, 'buy')
            ta.buyTrades = ta.buyTrades + 1;
        else
            ta.sellTrades = ta.sellTrades + 1;
            ta.totalPnl = ta.totalPnl + bt.trades(i).pnl;
            if bt.trades(i).pnl > ta.bestTrade
                ta.bestTrade = bt.trades(i).pnl;
            end
            if bt.trades(i).pnl < ta.worstTrade
                ta.worstTrade = bt.trades(i).pnl;
            end
        end
    end
    if ta.sellTrades > 0
        ta.avgPnl = ta.totalPnl / ta.sellTrades;
    end

    % Equity summary
    eq.startValue = bt.equity(1);
    eq.endValue   = bt.equity(end);
    eq.peakValue  = max(bt.equity);
    eq.troughValue = min(bt.equity(bt.equity > 0));
    eq.numBars    = numel(bt.equity);

    report.title         = options.title;
    report.metrics       = metrics;
    report.tradeAnalysis = ta;
    report.equitySummary = eq;
    report.generated     = datestr(now, 'yyyy-mm-dd HH:MM:SS');

    if strcmp(options.format, 'html')
        result = generateHTML(report);
    else
        result = report;
    end
end


function html = generateHTML(report)
    m = report.metrics;
    ta = report.tradeAnalysis;
    eq = report.equitySummary;

    html = ['<html><head><title>' report.title '</title>' ...
        '<style>body{font-family:Arial;margin:20px}' ...
        'table{border-collapse:collapse;width:100%;margin:10px 0}' ...
        'td,th{border:1px solid #ddd;padding:8px;text-align:right}' ...
        'th{background:#4472C4;color:white}' ...
        'h1{color:#2F5496}h2{color:#4472C4}</style></head><body>'];
    html = [html '<h1>' report.title '</h1>'];
    html = [html '<p>Generated: ' report.generated '</p>'];

    % Performance metrics table
    html = [html '<h2>Performance Metrics</h2><table>'];
    html = [html '<tr><th>Metric</th><th>Value</th></tr>'];
    html = [html sprintf('<tr><td>Total Return</td><td>%.2f%%</td></tr>', m.totalReturn)];
    html = [html sprintf('<tr><td>Sharpe Ratio</td><td>%.4f</td></tr>', m.sharpeRatio)];
    html = [html sprintf('<tr><td>Max Drawdown</td><td>%.2f%%</td></tr>', m.maxDrawdown)];
    html = [html sprintf('<tr><td>Win Rate</td><td>%.1f%%</td></tr>', m.winRate*100)];
    html = [html sprintf('<tr><td>Total Trades</td><td>%d</td></tr>', m.numTrades)];
    html = [html sprintf('<tr><td>Final Equity</td><td>$%s</td></tr>', formatNum(m.finalEquity))];
    html = [html '</table>'];

    % Trade analysis
    html = [html '<h2>Trade Analysis</h2><table>'];
    html = [html '<tr><th>Metric</th><th>Value</th></tr>'];
    html = [html sprintf('<tr><td>Buy Trades</td><td>%d</td></tr>', ta.buyTrades)];
    html = [html sprintf('<tr><td>Sell Trades</td><td>%d</td></tr>', ta.sellTrades)];
    html = [html sprintf('<tr><td>Total P&L</td><td>$%s</td></tr>', formatNum(ta.totalPnl))];
    html = [html sprintf('<tr><td>Avg Trade P&L</td><td>$%s</td></tr>', formatNum(ta.avgPnl))];
    html = [html sprintf('<tr><td>Best Trade</td><td>$%s</td></tr>', formatNum(ta.bestTrade))];
    html = [html sprintf('<tr><td>Worst Trade</td><td>$%s</td></tr>', formatNum(ta.worstTrade))];
    html = [html '</table>'];

    % Equity summary
    html = [html '<h2>Equity Summary</h2><table>'];
    html = [html '<tr><th>Metric</th><th>Value</th></tr>'];
    html = [html sprintf('<tr><td>Start</td><td>$%s</td></tr>', formatNum(eq.startValue))];
    html = [html sprintf('<tr><td>End</td><td>$%s</td></tr>', formatNum(eq.endValue))];
    html = [html sprintf('<tr><td>Peak</td><td>$%s</td></tr>', formatNum(eq.peakValue))];
    html = [html sprintf('<tr><td>Bars</td><td>%d</td></tr>', eq.numBars)];
    html = [html '</table></body></html>'];
end


function s = formatNum(n)
    s = sprintf('%.2f', n);
end
