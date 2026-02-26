function engine = ate_create(name, profile, options)
% ATE_CREATE Create an Automated Trading Engine instance
%
% Description:
%   Initializes an ATE with a name, user profile, and configuration.
%   The engine holds strategies, state, and trade log.
%
% Inputs:
%   name    - char, engine instance name
%   profile - struct, user profile from um_createProfile
%   options - struct (optional) with fields:
%     .maxOpenPositions - int, max simultaneous positions (default 10)
%     .defaultQty      - int, default order quantity (default 100)
%     .minScore        - double, min |score| to generate order (default 0.1)
%     .cooldownBars    - int, bars between trades per symbol (default 1)
%
% Outputs:
%   engine - struct with all ATE state
%
% Example:
%   eng = ate_create('my_engine', profile);

    if nargin < 3, options = struct(); end
    if ~isfield(options, 'maxOpenPositions'), options.maxOpenPositions = 10; end
    if ~isfield(options, 'defaultQty'),       options.defaultQty = 100; end
    if ~isfield(options, 'minScore'),         options.minScore = 0.1; end
    if ~isfield(options, 'cooldownBars'),     options.cooldownBars = 1; end

    engine.name              = name;
    engine.profile           = profile;
    engine.strategies        = {};
    engine.options           = options;
    engine.state             = 'idle';   % idle, running, paused, stopped
    engine.tradeLog          = {};
    engine.barCount          = 0;
    engine.lastTradeBar      = struct();  % symbol -> last bar number
    engine.created           = datestr(now, 'yyyy-mm-dd HH:MM:SS');
end
