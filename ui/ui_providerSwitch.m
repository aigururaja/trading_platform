function result = ui_providerSwitch(action, varargin)
% UI_PROVIDERSWITCH Manage data provider switching for the dashboard
%
% Description:
%   Handles switching between data providers (yahooFinance, alpaca).
%   Validates provider availability, updates dashboard provider state,
%   and returns provider configuration.
%
% Inputs:
%   action   - char, one of: 'create', 'switch', 'getActive', 'list'
%   varargin - action-specific arguments (see below)
%
%   'create':
%     arg1 - char, initial provider name (default 'yahooFinance')
%   'switch':
%     arg1 - providerSwitch struct
%     arg2 - char, target provider name
%   'getActive':
%     arg1 - providerSwitch struct
%   'list':
%     arg1 - providerSwitch struct
%
% Outputs:
%   result - providerSwitch struct or char/cell (for getActive/list)
%
% Example:
%   ps = ui_providerSwitch('create', 'yahooFinance');
%   ps = ui_providerSwitch('switch', ps, 'alpaca');

    % Available providers and their configurations
    providers = struct();
    providers.yahooFinance = struct('name', 'Yahoo Finance', ...
        'code', 'yahooFinance', 'needsAuth', false, 'realtime', false);
    providers.alpaca = struct('name', 'Alpaca', ...
        'code', 'alpaca', 'needsAuth', true, 'realtime', true);

    switch lower(action)
        case 'create'
            initProvider = 'yahooFinance';
            if nargin >= 2, initProvider = varargin{1}; end

            if ~isfield(providers, initProvider)
                error('ui_providerSwitch:unknownProvider', ...
                    'Unknown provider: %s', initProvider);
            end

            result.active    = initProvider;
            result.providers = providers;
            result.history   = {struct('provider', initProvider, ...
                'timestamp', datestr(now, 'yyyy-mm-dd HH:MM:SS'))};

        case 'switch'
            ps       = varargin{1};
            target   = varargin{2};

            if ~isfield(providers, target)
                error('ui_providerSwitch:unknownProvider', ...
                    'Unknown provider: %s', target);
            end

            if strcmp(ps.active, target)
                result = ps;
                return;
            end

            ps.active = target;
            ps.history{end+1} = struct('provider', target, ...
                'timestamp', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
            result = ps;

        case 'getactive'
            ps = varargin{1};
            result = ps.active;

        case 'list'
            ps = varargin{1};
            names = fieldnames(ps.providers);
            result = names;

        otherwise
            error('ui_providerSwitch:unknownAction', ...
                'Unknown action: %s', action);
    end
end
