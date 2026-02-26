function test_S12_core_dashboard()
% TEST_S12_CORE_DASHBOARD Sprint S12 test: Core Dashboard Components
%
% 6 sub-tests: dashboard creation, price chart OHLCV, watchlist
% management, provider switching, layout config, dashboard state.

    fprintf('=== SPRINT S12 TEST: Core Dashboard ===\n');
    fprintf('Sprint: S12\n');
    fprintf('File: tests/test_S12_core_dashboard.m\n');
    fprintf('Date: %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

    p = 0; f = 0;

    profile = um_createProfile('test_s12', 'trainer');

    % ---- [T01] Dashboard creation with all panels ----
    try
        dash = ui_createDashboard(profile, struct('headless', true, ...
            'provider', 'yahooFinance', 'symbols', {{'AAPL', 'MSFT', 'SPY'}}));

        hasAllPanels = isfield(dash.panels, 'priceChart') && ...
            isfield(dash.panels, 'watchlist') && ...
            isfield(dash.panels, 'orderEntry') && ...
            isfield(dash.panels, 'positions') && ...
            isfield(dash.panels, 'status');
        hasComponents = isstruct(dash.watchlist) && isstruct(dash.priceChart);
        validState = strcmp(dash.state, 'active') && ...
            strcmp(dash.provider, 'yahooFinance') && isempty(dash.fig);

        if hasAllPanels && hasComponents && validState
            [p, f] = pr('T01', 'Dashboard creation with all panels', 'PASS', '', p, f);
        else
            [p, f] = pr('T01', 'Dashboard creation with all panels', 'FAIL', ...
                sprintf('panels=%d comp=%d state=%d', hasAllPanels, hasComponents, validState), p, f);
        end
    catch ME
        [p, f] = pr('T01', 'Dashboard creation with all panels', 'FAIL', ME.message, p, f);
    end

    % ---- [T02] Price chart OHLCV data handling ----
    try
        chart = ui_priceChart('create', struct('symbol', 'AAPL', 'interval', '1d'));

        % Build sample OHLCV data
        ohlcv.dates  = {'2026-02-20', '2026-02-21', '2026-02-22'};
        ohlcv.open   = [180.00, 182.00, 181.50];
        ohlcv.high   = [183.00, 184.00, 185.00];
        ohlcv.low    = [179.00, 181.00, 180.50];
        ohlcv.close  = [182.00, 181.50, 184.00];
        ohlcv.volume = [1000000, 1200000, 950000];
        chart = ui_priceChart('update', chart, ohlcv);

        % Add overlay
        chart = ui_priceChart('addOverlay', chart, 'sma20', [181.0, 181.5, 182.0]);

        % Switch mode
        chart = ui_priceChart('setMode', chart, 'line');

        dataOK = numel(chart.data.close) == 3 && chart.data.close(3) == 184.00;
        overlayOK = numel(chart.overlays) == 1 && strcmp(chart.overlays(1).name, 'sma20');
        modeOK = strcmp(chart.mode, 'line');

        if dataOK && overlayOK && modeOK
            [p, f] = pr('T02', 'Price chart OHLCV data handling', 'PASS', '', p, f);
        else
            [p, f] = pr('T02', 'Price chart OHLCV data handling', 'FAIL', ...
                sprintf('data=%d overlay=%d mode=%d', dataOK, overlayOK, modeOK), p, f);
        end
    catch ME
        [p, f] = pr('T02', 'Price chart OHLCV data handling', 'FAIL', ME.message, p, f);
    end

    % ---- [T03] Watchlist add/remove/update ----
    try
        wl = ui_watchlist('create', {'AAPL', 'MSFT'});

        % Verify initial state
        initOK = numel(wl.symbols) == 2 && strcmp(wl.selected, 'AAPL');

        % Add symbol
        wl = ui_watchlist('add', wl, 'GOOGL');
        addOK = numel(wl.symbols) == 3;

        % Update with quote data
        wl = ui_watchlist('update', wl, 'AAPL', struct('price', 185.50, ...
            'change', 2.30, 'changePct', 1.26, 'volume', 5000000));
        updateOK = wl.data(1).price == 185.50 && wl.data(1).volume == 5000000;

        % Remove symbol
        wl = ui_watchlist('remove', wl, 'MSFT');
        removeOK = numel(wl.symbols) == 2 && ~any(strcmp(wl.symbols, 'MSFT'));

        % List
        syms = ui_watchlist('list', wl);
        listOK = numel(syms) == 2 && strcmp(syms{1}, 'AAPL') && strcmp(syms{2}, 'GOOGL');

        if initOK && addOK && updateOK && removeOK && listOK
            [p, f] = pr('T03', 'Watchlist add/remove/update', 'PASS', '', p, f);
        else
            [p, f] = pr('T03', 'Watchlist add/remove/update', 'FAIL', ...
                sprintf('init=%d add=%d upd=%d rem=%d list=%d', ...
                initOK, addOK, updateOK, removeOK, listOK), p, f);
        end
    catch ME
        [p, f] = pr('T03', 'Watchlist add/remove/update', 'FAIL', ME.message, p, f);
    end

    % ---- [T04] Provider switching ----
    try
        ps = ui_providerSwitch('create', 'yahooFinance');
        createOK = strcmp(ps.active, 'yahooFinance');

        % Switch to alpaca
        ps = ui_providerSwitch('switch', ps, 'alpaca');
        switchOK = strcmp(ps.active, 'alpaca') && numel(ps.history) == 2;

        % Get active
        active = ui_providerSwitch('getActive', ps);
        getOK = strcmp(active, 'alpaca');

        % List providers
        provList = ui_providerSwitch('list', ps);
        listOK = numel(provList) == 2 && ...
            any(strcmp(provList, 'yahooFinance')) && any(strcmp(provList, 'alpaca'));

        % Switch back — no-op if same
        ps = ui_providerSwitch('switch', ps, 'alpaca');
        noopOK = numel(ps.history) == 2;  % no new history entry

        if createOK && switchOK && getOK && listOK && noopOK
            [p, f] = pr('T04', 'Provider switching', 'PASS', '', p, f);
        else
            [p, f] = pr('T04', 'Provider switching', 'FAIL', ...
                sprintf('create=%d switch=%d get=%d list=%d noop=%d', ...
                createOK, switchOK, getOK, listOK, noopOK), p, f);
        end
    catch ME
        [p, f] = pr('T04', 'Provider switching', 'FAIL', ME.message, p, f);
    end

    % ---- [T05] Dashboard layout panel positions valid ----
    try
        dash2 = ui_createDashboard(profile, struct('headless', true));
        panelNames = fieldnames(dash2.panels);
        allValid = true;
        for i = 1:numel(panelNames)
            panel = dash2.panels.(panelNames{i});
            pos = panel.position;
            % Position must be [x y w h], all in [0,1], w>0, h>0
            if numel(pos) ~= 4 || any(pos < 0) || any(pos > 1) || pos(3) <= 0 || pos(4) <= 0
                allValid = false;
                break;
            end
            if ~isfield(panel, 'name') || ~isfield(panel, 'visible')
                allValid = false;
                break;
            end
        end

        if allValid && numel(panelNames) == 5
            [p, f] = pr('T05', 'Dashboard layout panel positions valid', 'PASS', '', p, f);
        else
            [p, f] = pr('T05', 'Dashboard layout panel positions valid', 'FAIL', ...
                sprintf('valid=%d panels=%d', allValid, numel(panelNames)), p, f);
        end
    catch ME
        [p, f] = pr('T05', 'Dashboard layout panel positions valid', 'FAIL', ME.message, p, f);
    end

    % ---- [T06] Dashboard with provider integration ----
    try
        dash3 = ui_createDashboard(profile, struct('headless', true, ...
            'provider', 'alpaca', 'symbols', {{'NVDA', 'TSLA'}}));

        provOK = strcmp(dash3.provider, 'alpaca');
        wlOK = numel(dash3.watchlist.symbols) == 2 && ...
            strcmp(dash3.watchlist.symbols{1}, 'NVDA') && ...
            strcmp(dash3.watchlist.symbols{2}, 'TSLA');
        chartOK = isstruct(dash3.priceChart) && strcmp(dash3.priceChart.mode, 'candle');
        profileOK = strcmp(dash3.profile.role, 'trainer');

        if provOK && wlOK && chartOK && profileOK
            [p, f] = pr('T06', 'Dashboard with provider integration', 'PASS', '', p, f);
        else
            [p, f] = pr('T06', 'Dashboard with provider integration', 'FAIL', ...
                sprintf('prov=%d wl=%d chart=%d prof=%d', ...
                provOK, wlOK, chartOK, profileOK), p, f);
        end
    catch ME
        [p, f] = pr('T06', 'Dashboard with provider integration', 'FAIL', ME.message, p, f);
    end

    % ---- Summary ----
    fprintf('\n=== RESULTS: %d PASS, %d FAIL ===\n', p, f);
    if f == 0
        fprintf('=== SPRINT S12: COMPLETE ===\n');
    else
        fprintf('=== SPRINT S12: INCOMPLETE - fix failures then re-run ===\n');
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
