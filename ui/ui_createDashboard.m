function dash = ui_createDashboard(profile, options)
% UI_CREATEDASHBOARD Create the main trading dashboard
%
% Description:
%   Builds the core dashboard struct with layout configuration,
%   panel definitions, and optionally creates the uifigure.
%   Supports headless mode for testing (no figure created).
%
% Inputs:
%   profile - struct, user profile from um_createProfile
%   options - struct (optional) with fields:
%     .headless  - logical, skip figure creation (default false)
%     .provider  - char, initial data provider (default 'yahooFinance')
%     .symbols   - cell, initial watchlist symbols (default {'AAPL','MSFT','SPY'})
%     .title     - char, window title (default 'Trading Platform')
%
% Outputs:
%   dash - struct with fields:
%     .profile    - user profile
%     .provider   - active data provider name
%     .watchlist  - watchlist struct from ui_watchlist('create',...)
%     .priceChart - price chart struct from ui_priceChart('create',...)
%     .panels     - struct with panel layout definitions
%     .fig        - figure handle ([] if headless)
%     .handles    - struct of UI component handles (empty if headless)
%     .state      - char, 'active' or 'closed'
%     .created    - char, timestamp
%
% Example:
%   dash = ui_createDashboard(profile, struct('headless', true));

    if nargin < 2, options = struct(); end
    if ~isfield(options, 'headless'),  options.headless = false; end
    if ~isfield(options, 'provider'),  options.provider = 'yahooFinance'; end
    if ~isfield(options, 'symbols'),   options.symbols = {'AAPL', 'MSFT', 'SPY'}; end
    if ~isfield(options, 'title'),     options.title = 'Trading Platform'; end

    dash.profile  = profile;
    dash.provider = options.provider;
    dash.state    = 'active';
    dash.created  = datestr(now, 'yyyy-mm-dd HH:MM:SS');

    % Define panel layout (normalized positions for programmatic access)
    dash.panels.priceChart = struct('name', 'Price Chart', ...
        'position', [0.01 0.35 0.65 0.64], 'visible', true);
    dash.panels.watchlist  = struct('name', 'Watchlist', ...
        'position', [0.67 0.35 0.32 0.64], 'visible', true);
    dash.panels.orderEntry = struct('name', 'Order Entry', ...
        'position', [0.01 0.01 0.32 0.33], 'visible', true);
    dash.panels.positions  = struct('name', 'Positions', ...
        'position', [0.34 0.01 0.32 0.33], 'visible', true);
    dash.panels.status     = struct('name', 'Status Bar', ...
        'position', [0.67 0.01 0.32 0.33], 'visible', true);

    % Initialize sub-components (data layer)
    dash.watchlist  = ui_watchlist('create', options.symbols);
    dash.priceChart = ui_priceChart('create', struct());

    % Create figure if not headless
    dash.fig     = [];
    dash.handles = struct();
    if ~options.headless
        try
            [dash.fig, dash.handles] = buildFigure(dash, options);
        catch
            % Batch mode or no display — leave fig empty
        end
    end
end


% =========================================================================
%  FIGURE BUILDER — populates the uifigure with all visual components
% =========================================================================

function [fig, h] = buildFigure(dash, options)
    % Dark trading-terminal color palette
    C.bg      = [0.10 0.12 0.17];
    C.panel   = [0.14 0.16 0.22];
    C.input   = [0.18 0.20 0.27];
    C.text    = [0.90 0.90 0.92];
    C.dim     = [0.50 0.52 0.58];
    C.accent  = [0.25 0.58 1.00];
    C.green   = [0.15 0.72 0.35];
    C.red     = [0.82 0.18 0.18];
    C.yellow  = [1.00 0.78 0.18];
    C.tblRow1 = [0.13 0.15 0.20];
    C.tblRow2 = [0.16 0.18 0.24];

    h = struct();

    % --- Main Figure ---
    % Size to 80% of screen, centered
    screenSize = get(0, 'ScreenSize');
    figW = round(screenSize(3) * 0.80);
    figH = round(screenSize(4) * 0.75);
    figX = round((screenSize(3) - figW) / 2);
    figY = round((screenSize(4) - figH) / 2);
    fig = uifigure('Name', options.title, ...
        'Position', [figX figY figW figH], ...
        'Color', C.bg, 'Resize', 'on');

    mainGrid = uigridlayout(fig, [3 1], ...
        'RowHeight', {40, '1x', 240}, ...
        'ColumnWidth', {'1x'}, ...
        'Padding', [6 6 6 6], 'RowSpacing', 4, ...
        'BackgroundColor', C.bg);

    % =====================================================================
    %  ROW 1 — HEADER BAR
    % =====================================================================
    headerPanel = uipanel(mainGrid, ...
        'BackgroundColor', C.panel, 'BorderType', 'none');
    headerPanel.Layout.Row = 1;

    hGrid = uigridlayout(headerPanel, [1 3], ...
        'ColumnWidth', {'2x', '1.5x', 140}, ...
        'Padding', [14 4 14 4], ...
        'BackgroundColor', C.panel);

    h.titleLabel = uilabel(hGrid, ...
        'Text', options.title, ...
        'FontSize', 17, 'FontWeight', 'bold', 'FontColor', C.text);
    h.titleLabel.Layout.Column = 1;

    roleStr = sprintf('Role: %s   |   User: %s   |   Provider: %s', ...
        upper(dash.profile.role), dash.profile.username, options.provider);
    h.infoLabel = uilabel(hGrid, ...
        'Text', roleStr, ...
        'FontSize', 11, 'FontColor', C.accent, ...
        'HorizontalAlignment', 'center');
    h.infoLabel.Layout.Column = 2;

    h.clockLabel = uilabel(hGrid, ...
        'Text', datestr(now, 'HH:MM:SS'), ...
        'FontSize', 13, 'FontColor', C.dim, ...
        'HorizontalAlignment', 'right');
    h.clockLabel.Layout.Column = 3;

    % Live clock timer
    clockTimer = timer('ExecutionMode', 'fixedRate', 'Period', 1, ...
        'TimerFcn', @(~,~) updateClockSafe(h.clockLabel));
    start(clockTimer);
    fig.CloseRequestFcn = @(~,~) cleanupAndClose(fig, clockTimer);

    % =====================================================================
    %  ROW 2 — PRICE CHART + WATCHLIST
    % =====================================================================
    midGrid = uigridlayout(mainGrid, [1 2], ...
        'ColumnWidth', {'2.5x', '1x'}, ...
        'Padding', [0 0 0 0], 'ColumnSpacing', 4, ...
        'BackgroundColor', C.bg);
    midGrid.Layout.Row = 2;

    % --- Price Chart Panel ---
    chartPanel = uipanel(midGrid, ...
        'Title', '  Price Chart  ', ...
        'BackgroundColor', C.panel, ...
        'ForegroundColor', C.text, ...
        'FontWeight', 'bold', 'FontSize', 11);
    chartPanel.Layout.Column = 1;

    chartGrid = uigridlayout(chartPanel, [1 1], ...
        'Padding', [8 8 8 35], ...
        'BackgroundColor', C.panel);

    h.chartAxes = uiaxes(chartGrid);
    set(h.chartAxes, 'Color', [0.08 0.10 0.14], ...
        'XColor', C.dim, 'YColor', C.dim, ...
        'GridColor', [0.22 0.24 0.30], 'GridAlpha', 0.6, ...
        'XGrid', 'on', 'YGrid', 'on', 'Box', 'on');
    title(h.chartAxes, 'Select a symbol to view price data', ...
        'Color', C.dim, 'FontSize', 12);
    xlabel(h.chartAxes, ''); ylabel(h.chartAxes, 'Price ($)');
    h.chartAxes.YLabel.Color = C.dim;

    % --- Watchlist Panel ---
    wlPanel = uipanel(midGrid, ...
        'Title', '  Watchlist  ', ...
        'BackgroundColor', C.panel, ...
        'ForegroundColor', C.text, ...
        'FontWeight', 'bold', 'FontSize', 11);
    wlPanel.Layout.Column = 2;

    wlGrid = uigridlayout(wlPanel, [1 1], ...
        'Padding', [5 5 5 5], ...
        'BackgroundColor', C.panel);

    nSym = numel(dash.watchlist.symbols);
    wlData = cell(nSym, 4);
    for i = 1:nSym
        wlData{i,1} = dash.watchlist.symbols{i};
        wlData{i,2} = '---';
        wlData{i,3} = '0.00%';
        wlData{i,4} = '---';
    end

    h.watchlistTable = uitable(wlGrid, ...
        'Data', wlData, ...
        'ColumnName', {'Symbol', 'Last', 'Chg%', 'Volume'}, ...
        'RowName', {}, ...
        'ColumnWidth', {55, 60, 55, 65}, ...
        'BackgroundColor', [C.tblRow1; C.tblRow2], ...
        'ForegroundColor', C.text, ...
        'FontSize', 11);

    % =====================================================================
    %  ROW 3 — ORDER ENTRY + POSITIONS + STATUS
    % =====================================================================
    botGrid = uigridlayout(mainGrid, [1 3], ...
        'ColumnWidth', {'1x', '1.5x', '1x'}, ...
        'Padding', [0 0 0 0], 'ColumnSpacing', 4, ...
        'BackgroundColor', C.bg);
    botGrid.Layout.Row = 3;

    % --- Order Entry Panel ---
    oePanel = uipanel(botGrid, ...
        'Title', '  Order Entry  ', ...
        'BackgroundColor', C.panel, ...
        'ForegroundColor', C.text, ...
        'FontWeight', 'bold', 'FontSize', 11);
    oePanel.Layout.Column = 1;

    oeGrid = uigridlayout(oePanel, [6 2], ...
        'RowHeight', {26, 26, 26, 26, 26, 36}, ...
        'ColumnWidth', {72, '1x'}, ...
        'Padding', [8 6 8 6], 'RowSpacing', 4, ...
        'BackgroundColor', C.panel);

    uilabel(oeGrid, 'Text', 'Symbol', 'FontColor', C.dim, 'FontSize', 11);
    h.oeSymbol = uieditfield(oeGrid, 'text', ...
        'Value', 'AAPL', 'BackgroundColor', C.input, 'FontColor', C.text);

    uilabel(oeGrid, 'Text', 'Side', 'FontColor', C.dim, 'FontSize', 11);
    h.oeSide = uidropdown(oeGrid, ...
        'Items', {'buy', 'sell'}, ...
        'BackgroundColor', C.input, 'FontColor', C.text);

    uilabel(oeGrid, 'Text', 'Quantity', 'FontColor', C.dim, 'FontSize', 11);
    h.oeQty = uieditfield(oeGrid, 'numeric', ...
        'Value', 100, 'BackgroundColor', C.input, 'FontColor', C.text);

    uilabel(oeGrid, 'Text', 'Type', 'FontColor', C.dim, 'FontSize', 11);
    h.oeType = uidropdown(oeGrid, ...
        'Items', {'market', 'limit', 'stop'}, ...
        'BackgroundColor', C.input, 'FontColor', C.text);

    uilabel(oeGrid, 'Text', 'Mode', 'FontColor', C.dim, 'FontSize', 11);
    h.oeMode = uilabel(oeGrid, 'Text', 'PAPER', ...
        'FontColor', C.yellow, 'FontWeight', 'bold', 'FontSize', 12);

    h.oeSubmit = uibutton(oeGrid, 'push', ...
        'Text', 'Place Order', ...
        'BackgroundColor', C.green, 'FontColor', 'white', ...
        'FontWeight', 'bold', 'FontSize', 12);
    h.oeSubmit.Layout.Row = 6;
    h.oeSubmit.Layout.Column = [1 2];

    % Note: Place Order callback is wired at the end of buildFigure

    % --- Positions Panel ---
    posPanel = uipanel(botGrid, ...
        'Title', '  Positions  ', ...
        'BackgroundColor', C.panel, ...
        'ForegroundColor', C.text, ...
        'FontWeight', 'bold', 'FontSize', 11);
    posPanel.Layout.Column = 2;

    posInner = uigridlayout(posPanel, [2 1], ...
        'RowHeight', {'1x', 22}, ...
        'Padding', [5 5 5 5], 'RowSpacing', 3, ...
        'BackgroundColor', C.panel);

    h.posTable = uitable(posInner, ...
        'Data', cell(0, 6), ...
        'ColumnName', {'Symbol', 'Side', 'Qty', 'Avg Cost', 'Price', 'P&L'}, ...
        'RowName', {}, ...
        'BackgroundColor', [C.tblRow1; C.tblRow2], ...
        'ForegroundColor', C.text, ...
        'FontSize', 11);
    h.posTable.Layout.Row = 1;

    h.posSummary = uilabel(posInner, ...
        'Text', 'No open positions', ...
        'FontColor', C.dim, 'FontSize', 10, ...
        'HorizontalAlignment', 'center');
    h.posSummary.Layout.Row = 2;

    % --- Status Panel ---
    statPanel = uipanel(botGrid, ...
        'Title', '  Status  ', ...
        'BackgroundColor', C.panel, ...
        'ForegroundColor', C.text, ...
        'FontWeight', 'bold', 'FontSize', 11);
    statPanel.Layout.Column = 3;

    statGrid = uigridlayout(statPanel, [6 1], ...
        'RowHeight', {22, 22, 22, 22, '1x', 38}, ...
        'Padding', [10 6 10 6], 'RowSpacing', 4, ...
        'BackgroundColor', C.panel);

    h.statProvider = uilabel(statGrid, ...
        'Text', sprintf('Provider:  %s', options.provider), ...
        'FontColor', C.text, 'FontSize', 11);
    h.statCash = uilabel(statGrid, ...
        'Text', 'Cash:  $1,000,000.00', ...
        'FontColor', C.green, 'FontSize', 11);
    h.statPositions = uilabel(statGrid, ...
        'Text', 'Positions:  0', ...
        'FontColor', C.text, 'FontSize', 11);
    h.statPnl = uilabel(statGrid, ...
        'Text', 'P&L:  $0.00', ...
        'FontColor', C.text, 'FontSize', 11);
    h.statEngine = uilabel(statGrid, ...
        'Text', 'Engine:  idle', ...
        'FontColor', C.dim, 'FontSize', 11);

    h.stopBtn = uibutton(statGrid, 'push', ...
        'Text', 'EMERGENCY STOP', ...
        'BackgroundColor', C.red, 'FontColor', 'white', ...
        'FontWeight', 'bold', 'FontSize', 12);
    h.stopBtn.Layout.Row = 6;

    % Wire callbacks now that all handles exist
    h.oeSubmit.ButtonPushedFcn = @(~,~) onPlaceOrder(fig, h);
end


% =========================================================================
%  CALLBACKS
% =========================================================================

function onPlaceOrder(fig, h)
    symbol = h.oeSymbol.Value;
    side   = h.oeSide.Value;
    qty    = h.oeQty.Value;
    otype  = h.oeType.Value;

    if isempty(symbol) || qty <= 0
        uialert(fig, 'Enter a valid symbol and quantity.', 'Invalid Order');
        return;
    end

    msg = sprintf('Paper %s: %d shares of %s (%s)', ...
        upper(side), qty, upper(symbol), otype);

    % Add row to positions table
    curData = h.posTable.Data;
    newRow = {upper(symbol), side, num2str(qty), '---', '---', '$0.00'};
    h.posTable.Data = [curData; newRow];
    h.posSummary.Text = sprintf('%d open position(s)', size(h.posTable.Data, 1));

    uialert(fig, msg, 'Order Placed');
end


function updateClockSafe(lbl)
    try
        if isvalid(lbl)
            lbl.Text = datestr(now, 'HH:MM:SS');
        end
    catch
    end
end


function cleanupAndClose(fig, tmr)
    try stop(tmr); delete(tmr); catch, end
    delete(fig);
end
