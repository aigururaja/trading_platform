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

    % Define panel layout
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

    % Initialize sub-components
    dash.watchlist  = ui_watchlist('create', options.symbols);
    dash.priceChart = ui_priceChart('create', struct());

    % Create figure if not headless
    dash.fig = [];
    if ~options.headless
        try
            dash.fig = uifigure('Name', options.title, ...
                'Position', [100 100 1400 800], 'Visible', 'on');
        catch
            % Batch mode or no display — leave fig empty
        end
    end
end
