function test_S02_data_layer()
% TEST_S02_DATA_LAYER Sprint S02 test: Data Layer
%
% Tests:
%   [T01] httpGet  - function exists with correct signature
%   [T02] httpGet  - retry options accepted
%   [T03] httpPost - function exists with correct signature
%   [T04] httpPost - body encoding works
%   [T05] yf_getBars  - returns normalized OHLCV struct from fixture
%   [T06] yf_getBars  - timestamps are datetime type
%   [T07] yf_getBars  - OHLCV arrays correct length
%   [T08] yf_getQuote - returns quote struct from fixture
%   [T09] alp_getBars  - returns normalized OHLCV struct from fixture
%   [T10] alp_getBars  - timestamps are datetime type
%   [T11] alp_getBars  - OHLCV arrays correct length
%   [T12] alp_getQuote - returns quote struct from fixture
%   [T13] alp_wsSubscribe - returns valid subscription config
%   [T14] dataProvider - dispatches getBars correctly
%   [T15] dataProvider - dispatches getQuote correctly
%   [T16] normalization - both providers return identical struct format

    fprintf('=== SPRINT S02 TEST: Data Layer ===\n');
    fprintf('Sprint: S02\n');
    fprintf('File: tests/test_S02_data_layer.m\n');
    fprintf('Date: %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

    passCount = 0;
    failCount = 0;

    % Load fixtures
    fixtureDir = fullfile(fileparts(mfilename('fullpath')), 'fixtures');
    yfBarsRaw  = jsondecode(fileread(fullfile(fixtureDir, 'yf_bars_AAPL.json')));
    yfQuoteRaw = jsondecode(fileread(fullfile(fixtureDir, 'yf_quote_AAPL.json')));
    alpBarsRaw = jsondecode(fileread(fullfile(fixtureDir, 'alp_bars_AAPL.json')));
    alpQuoteRaw = jsondecode(fileread(fullfile(fixtureDir, 'alp_quote_AAPL.json')));

    % ---- [T01] httpGet - function exists with correct signature ----
    try
        info = functions(@httpGet);
        if ~isempty(info.file)
            nIn = nargin(@httpGet);
            if nIn >= 1  % at least url required
                [passCount, failCount] = pr('T01', ...
                    'httpGet - function exists with correct signature', 'PASS', '', passCount, failCount);
            else
                [passCount, failCount] = pr('T01', ...
                    'httpGet - function exists with correct signature', 'FAIL', ...
                    sprintf('Expected >= 1 input, got %d', nIn), passCount, failCount);
            end
        else
            [passCount, failCount] = pr('T01', ...
                'httpGet - function exists with correct signature', 'FAIL', ...
                'httpGet.m not found on path', passCount, failCount);
        end
    catch ME
        [passCount, failCount] = pr('T01', ...
            'httpGet - function exists with correct signature', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T02] httpGet - retry options accepted ----
    try
        opts = struct('maxRetries', 1, 'retryDelay', 0.01, 'timeout', 2);
        t1 = tic;
        [~, st] = httpGet('http://localhost:1', {}, opts);
        elapsed = toc(t1);
        if st.attempts == 1 && ~st.ok
            [passCount, failCount] = pr('T02', ...
                'httpGet - retry options accepted', 'PASS', '', passCount, failCount);
        else
            [passCount, failCount] = pr('T02', ...
                'httpGet - retry options accepted', 'FAIL', ...
                sprintf('Expected 1 attempt, got %d', st.attempts), passCount, failCount);
        end
    catch ME
        [passCount, failCount] = pr('T02', ...
            'httpGet - retry options accepted', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T03] httpPost - function exists with correct signature ----
    try
        info = functions(@httpPost);
        nIn = nargin(@httpPost);
        if ~isempty(info.file) && nIn >= 2
            [passCount, failCount] = pr('T03', ...
                'httpPost - function exists with correct signature', 'PASS', '', passCount, failCount);
        else
            [passCount, failCount] = pr('T03', ...
                'httpPost - function exists with correct signature', 'FAIL', ...
                sprintf('nargin=%d, file=%s', nIn, info.file), passCount, failCount);
        end
    catch ME
        [passCount, failCount] = pr('T03', ...
            'httpPost - function exists with correct signature', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T04] httpPost - body encoding works ----
    try
        opts = struct('maxRetries', 1, 'retryDelay', 0.01, 'timeout', 2);
        [~, st] = httpPost('http://localhost:1', struct('qty', 10, 'side', 'buy'), {}, opts);
        % We expect failure (no server), but the function should not crash
        if ~st.ok && st.attempts == 1
            [passCount, failCount] = pr('T04', ...
                'httpPost - body encoding works', 'PASS', '', passCount, failCount);
        else
            [passCount, failCount] = pr('T04', ...
                'httpPost - body encoding works', 'FAIL', ...
                'Unexpected behavior', passCount, failCount);
        end
    catch ME
        [passCount, failCount] = pr('T04', ...
            'httpPost - body encoding works', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T05] yf_getBars - normalized OHLCV struct from fixture ----
    try
        % Convert dates cell for fixture compatibility
        fx = yfBarsRaw;
        if ~iscell(fx.dates)
            fx.dates = cellstr(fx.dates);
        end
        bars = yf_getBars('AAPL', '2024-01-02', '2024-01-08', '1d', fx);
        if isstruct(bars) && strcmp(bars.symbol, 'AAPL') && strcmp(bars.provider, 'yahooFinance')
            [passCount, failCount] = pr('T05', ...
                'yf_getBars - returns normalized OHLCV struct from fixture', 'PASS', '', passCount, failCount);
        else
            [passCount, failCount] = pr('T05', ...
                'yf_getBars - returns normalized OHLCV struct from fixture', 'FAIL', ...
                'Missing symbol or provider field', passCount, failCount);
        end
    catch ME
        [passCount, failCount] = pr('T05', ...
            'yf_getBars - returns normalized OHLCV struct from fixture', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T06] yf_getBars - timestamps are datetime type ----
    try
        if exist('bars', 'var') && isdatetime(bars.timestamps)
            [passCount, failCount] = pr('T06', ...
                'yf_getBars - timestamps are datetime type', 'PASS', '', passCount, failCount);
        else
            [passCount, failCount] = pr('T06', ...
                'yf_getBars - timestamps are datetime type', 'FAIL', ...
                'timestamps field is not datetime', passCount, failCount);
        end
    catch ME
        [passCount, failCount] = pr('T06', ...
            'yf_getBars - timestamps are datetime type', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T07] yf_getBars - OHLCV arrays correct length ----
    try
        if exist('bars', 'var')
            n = length(bars.close);
            if n == 5 && length(bars.open) == n && length(bars.high) == n && ...
                    length(bars.low) == n && length(bars.volume) == n && ...
                    length(bars.timestamps) == n
                [passCount, failCount] = pr('T07', ...
                    'yf_getBars - OHLCV arrays correct length', 'PASS', '', passCount, failCount);
            else
                [passCount, failCount] = pr('T07', ...
                    'yf_getBars - OHLCV arrays correct length', 'FAIL', ...
                    sprintf('Expected 5 bars, got close=%d', n), passCount, failCount);
            end
        else
            [passCount, failCount] = pr('T07', ...
                'yf_getBars - OHLCV arrays correct length', 'FAIL', ...
                'bars variable not available (T05 failed)', passCount, failCount);
        end
    catch ME
        [passCount, failCount] = pr('T07', ...
            'yf_getBars - OHLCV arrays correct length', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T08] yf_getQuote - returns quote struct from fixture ----
    try
        q = yf_getQuote('AAPL', yfQuoteRaw);
        if isstruct(q) && strcmp(q.symbol, 'AAPL') && strcmp(q.provider, 'yahooFinance') && ...
                isnumeric(q.price) && q.price > 0 && isnumeric(q.bid) && isnumeric(q.ask)
            [passCount, failCount] = pr('T08', ...
                'yf_getQuote - returns quote struct from fixture', 'PASS', '', passCount, failCount);
        else
            [passCount, failCount] = pr('T08', ...
                'yf_getQuote - returns quote struct from fixture', 'FAIL', ...
                'Missing or invalid fields in quote struct', passCount, failCount);
        end
    catch ME
        [passCount, failCount] = pr('T08', ...
            'yf_getQuote - returns quote struct from fixture', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T09] alp_getBars - normalized OHLCV struct from fixture ----
    try
        alpBars = alp_getBars('AAPL', '2024-01-02', '2024-01-08', '1Day', alpBarsRaw);
        if isstruct(alpBars) && strcmp(alpBars.symbol, 'AAPL') && strcmp(alpBars.provider, 'alpaca')
            [passCount, failCount] = pr('T09', ...
                'alp_getBars - returns normalized OHLCV struct from fixture', 'PASS', '', passCount, failCount);
        else
            [passCount, failCount] = pr('T09', ...
                'alp_getBars - returns normalized OHLCV struct from fixture', 'FAIL', ...
                'Missing symbol or provider field', passCount, failCount);
        end
    catch ME
        [passCount, failCount] = pr('T09', ...
            'alp_getBars - returns normalized OHLCV struct from fixture', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T10] alp_getBars - timestamps are datetime type ----
    try
        if exist('alpBars', 'var') && isdatetime(alpBars.timestamps)
            [passCount, failCount] = pr('T10', ...
                'alp_getBars - timestamps are datetime type', 'PASS', '', passCount, failCount);
        else
            [passCount, failCount] = pr('T10', ...
                'alp_getBars - timestamps are datetime type', 'FAIL', ...
                'timestamps field is not datetime', passCount, failCount);
        end
    catch ME
        [passCount, failCount] = pr('T10', ...
            'alp_getBars - timestamps are datetime type', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T11] alp_getBars - OHLCV arrays correct length ----
    try
        if exist('alpBars', 'var')
            n = length(alpBars.close);
            if n == 5 && length(alpBars.open) == n && length(alpBars.high) == n && ...
                    length(alpBars.low) == n && length(alpBars.volume) == n && ...
                    length(alpBars.timestamps) == n
                [passCount, failCount] = pr('T11', ...
                    'alp_getBars - OHLCV arrays correct length', 'PASS', '', passCount, failCount);
            else
                [passCount, failCount] = pr('T11', ...
                    'alp_getBars - OHLCV arrays correct length', 'FAIL', ...
                    sprintf('Expected 5 bars, got close=%d', n), passCount, failCount);
            end
        else
            [passCount, failCount] = pr('T11', ...
                'alp_getBars - OHLCV arrays correct length', 'FAIL', ...
                'alpBars variable not available (T09 failed)', passCount, failCount);
        end
    catch ME
        [passCount, failCount] = pr('T11', ...
            'alp_getBars - OHLCV arrays correct length', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T12] alp_getQuote - returns quote struct from fixture ----
    try
        aq = alp_getQuote('AAPL', alpQuoteRaw);
        if isstruct(aq) && strcmp(aq.symbol, 'AAPL') && strcmp(aq.provider, 'alpaca') && ...
                isnumeric(aq.price) && aq.price > 0
            [passCount, failCount] = pr('T12', ...
                'alp_getQuote - returns quote struct from fixture', 'PASS', '', passCount, failCount);
        else
            [passCount, failCount] = pr('T12', ...
                'alp_getQuote - returns quote struct from fixture', 'FAIL', ...
                'Missing or invalid fields in quote struct', passCount, failCount);
        end
    catch ME
        [passCount, failCount] = pr('T12', ...
            'alp_getQuote - returns quote struct from fixture', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T13] alp_wsSubscribe - valid subscription config ----
    try
        sub = alp_wsSubscribe({'AAPL', 'MSFT'}, {'trades', 'quotes'}, true);
        if isstruct(sub) && strcmp(sub.provider, 'alpaca') && ...
                length(sub.symbols) == 2 && length(sub.channels) == 2 && ...
                contains(sub.url, 'wss://') && strcmp(sub.status, 'configured')
            [passCount, failCount] = pr('T13', ...
                'alp_wsSubscribe - returns valid subscription config', 'PASS', '', passCount, failCount);
        else
            [passCount, failCount] = pr('T13', ...
                'alp_wsSubscribe - returns valid subscription config', 'FAIL', ...
                sprintf('status=%s, symbols=%d', sub.status, length(sub.symbols)), passCount, failCount);
        end
    catch ME
        [passCount, failCount] = pr('T13', ...
            'alp_wsSubscribe - returns valid subscription config', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T14] dataProvider - dispatches getBars correctly ----
    try
        fx = yfBarsRaw;
        if ~iscell(fx.dates), fx.dates = cellstr(fx.dates); end
        dpBars = dataProvider('getBars', 'yahooFinance', 'AAPL', '2024-01-02', '2024-01-08', '1d', fx);
        if isstruct(dpBars) && strcmp(dpBars.provider, 'yahooFinance') && strcmp(dpBars.symbol, 'AAPL')
            [passCount, failCount] = pr('T14', ...
                'dataProvider - dispatches getBars correctly', 'PASS', '', passCount, failCount);
        else
            [passCount, failCount] = pr('T14', ...
                'dataProvider - dispatches getBars correctly', 'FAIL', ...
                'Dispatch returned wrong provider or symbol', passCount, failCount);
        end
    catch ME
        [passCount, failCount] = pr('T14', ...
            'dataProvider - dispatches getBars correctly', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T15] dataProvider - dispatches getQuote correctly ----
    try
        dpQuote = dataProvider('getQuote', 'alpaca', 'AAPL', alpQuoteRaw);
        if isstruct(dpQuote) && strcmp(dpQuote.provider, 'alpaca') && strcmp(dpQuote.symbol, 'AAPL')
            [passCount, failCount] = pr('T15', ...
                'dataProvider - dispatches getQuote correctly', 'PASS', '', passCount, failCount);
        else
            [passCount, failCount] = pr('T15', ...
                'dataProvider - dispatches getQuote correctly', 'FAIL', ...
                'Dispatch returned wrong provider or symbol', passCount, failCount);
        end
    catch ME
        [passCount, failCount] = pr('T15', ...
            'dataProvider - dispatches getQuote correctly', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T16] normalization - both providers return identical struct format ----
    try
        barsFields = sort({'symbol','provider','interval','timestamps','open','high','low','close','volume'});
        quoteFields = sort({'symbol','provider','price','bid','ask','volume','timestamp'});

        yfOk  = exist('bars', 'var') && isequal(sort(fieldnames(bars))', barsFields);
        alpOk = exist('alpBars', 'var') && isequal(sort(fieldnames(alpBars))', barsFields);

        qyfOk = exist('q', 'var') && isequal(sort(fieldnames(q))', quoteFields);
        qalpOk = exist('aq', 'var') && isequal(sort(fieldnames(aq))', quoteFields);

        if yfOk && alpOk && qyfOk && qalpOk
            [passCount, failCount] = pr('T16', ...
                'normalization - both providers return identical struct format', 'PASS', '', passCount, failCount);
        else
            detail = '';
            if ~yfOk, detail = [detail 'yf_bars fields mismatch. ']; end
            if ~alpOk, detail = [detail 'alp_bars fields mismatch. ']; end
            if ~qyfOk, detail = [detail 'yf_quote fields mismatch. ']; end
            if ~qalpOk, detail = [detail 'alp_quote fields mismatch. ']; end
            [passCount, failCount] = pr('T16', ...
                'normalization - both providers return identical struct format', 'FAIL', ...
                detail, passCount, failCount);
        end
    catch ME
        [passCount, failCount] = pr('T16', ...
            'normalization - both providers return identical struct format', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- Summary ----
    fprintf('\n=== RESULTS: %d PASS, %d FAIL ===\n', passCount, failCount);
    if failCount == 0
        fprintf('=== SPRINT S02: COMPLETE ===\n');
    else
        fprintf('=== SPRINT S02: INCOMPLETE - fix failures then re-run ===\n');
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
