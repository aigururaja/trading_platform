function test_S01_python_bridge()
% TEST_S01_PYTHON_BRIDGE Sprint S01 test: Python Bridge Foundation
%
% Tests:
%   [T01] pySetup.m  - Python 3.9+ detected
%   [T02] pySetup.m  - pandas-ta installed
%   [T03] pySetup.m  - scikit-learn installed
%   [T04] pb_indicators - SMA20 correct value
%   [T05] pb_indicators - RSI14 in valid range
%   [T06] pb_indicators - returns struct with all fields
%   [T07] Serialization round-trip
%   [T08] OutOfProcess mode - stable over 10 calls
%   [T09] OutOfProcess crash recovery
%   [T10] pySetup.m  - scipy installed
%   [T11] pySetup.m  - empyrical installed
%   [T12] pySetup.m  - backtrader installed

    fprintf('=== SPRINT S01 TEST: Python Bridge ===\n');
    fprintf('Sprint: S01\n');
    fprintf('File: tests/test_S01_python_bridge.m\n');
    fprintf('Date: %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

    passCount = 0;
    failCount = 0;

    % ---- [T01] Python 3.9+ detected ----
    try
        r = pySetup();
        ver = r.pythonVersion;
        parts = strsplit(ver, '.');
        major = str2double(parts{1});
        minor = str2double(parts{2});
        if major >= 3 && minor >= 9
            [passCount, failCount] = printResult('T01', ...
                'pySetup.m - Python 3.9+ detected', 'PASS', '', passCount, failCount);
        else
            [passCount, failCount] = printResult('T01', ...
                'pySetup.m - Python 3.9+ detected', 'FAIL', ...
                sprintf('Expected: Python >= 3.9, Got: %s', ver), passCount, failCount);
        end
    catch ME
        [passCount, failCount] = printResult('T01', ...
            'pySetup.m - Python 3.9+ detected', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T02] pandas-ta installed ----
    try
        py.importlib.import_module('pandas_ta');
        [passCount, failCount] = printResult('T02', ...
            'pySetup.m - pandas-ta installed', 'PASS', '', passCount, failCount);
    catch ME
        [passCount, failCount] = printResult('T02', ...
            'pySetup.m - pandas-ta installed', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T03] scikit-learn installed ----
    try
        py.importlib.import_module('sklearn');
        [passCount, failCount] = printResult('T03', ...
            'pySetup.m - scikit-learn installed', 'PASS', '', passCount, failCount);
    catch ME
        [passCount, failCount] = printResult('T03', ...
            'pySetup.m - scikit-learn installed', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- Generate test OHLCV data for T04-T09 ----
    rng(42);  % reproducible
    n = 100;
    close = cumsum(randn(n, 1) * 0.5) + 100;
    high   = close + abs(randn(n, 1)) * 0.5;
    low    = close - abs(randn(n, 1)) * 0.5;
    open_  = close + randn(n, 1) * 0.2;
    volume = randi([100000, 1000000], n, 1);

    % ---- [T04] SMA20 correct value ----
    try
        ind = pb_indicators(close, high, low, open_, volume);
        expectedSma20 = mean(close(end-19:end));
        if abs(ind.sma20 - expectedSma20) < 0.01
            [passCount, failCount] = printResult('T04', ...
                'pb_indicators - SMA20 correct value', 'PASS', '', passCount, failCount);
        else
            [passCount, failCount] = printResult('T04', ...
                'pb_indicators - SMA20 correct value', 'FAIL', ...
                sprintf('Expected: %.4f, Got: %.4f', expectedSma20, ind.sma20), ...
                passCount, failCount);
        end
    catch ME
        [passCount, failCount] = printResult('T04', ...
            'pb_indicators - SMA20 correct value', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T05] RSI14 in valid range ----
    try
        if ~exist('ind', 'var')
            ind = pb_indicators(close, high, low, open_, volume);
        end
        if ind.rsi14 >= 0 && ind.rsi14 <= 100
            [passCount, failCount] = printResult('T05', ...
                'pb_indicators - RSI14 in valid range', 'PASS', '', passCount, failCount);
        else
            [passCount, failCount] = printResult('T05', ...
                'pb_indicators - RSI14 in valid range', 'FAIL', ...
                sprintf('Expected: 0-100, Got: %.4f', ind.rsi14), passCount, failCount);
        end
    catch ME
        [passCount, failCount] = printResult('T05', ...
            'pb_indicators - RSI14 in valid range', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T06] Returns struct with all fields ----
    try
        if ~exist('ind', 'var')
            ind = pb_indicators(close, high, low, open_, volume);
        end
        requiredFields = {'sma20','sma50','rsi14','macd','bb_upper','bb_lower', ...
            'bb_middle','ema12','ema26','macd_signal','macd_hist','atr14', ...
            'vwap','stoch_k','stoch_d','adx14','obv','mfi14'};
        missingFields = {};
        for i = 1:length(requiredFields)
            if ~isfield(ind, requiredFields{i})
                missingFields{end+1} = requiredFields{i}; %#ok<AGROW>
            end
        end
        if isempty(missingFields)
            [passCount, failCount] = printResult('T06', ...
                'pb_indicators - returns struct with all fields', 'PASS', '', ...
                passCount, failCount);
        else
            [passCount, failCount] = printResult('T06', ...
                'pb_indicators - returns struct with all fields', 'FAIL', ...
                sprintf('Missing fields: %s', strjoin(missingFields, ', ')), ...
                passCount, failCount);
        end
    catch ME
        [passCount, failCount] = printResult('T06', ...
            'pb_indicators - returns struct with all fields', 'FAIL', ME.message, ...
            passCount, failCount);
    end

    % ---- [T07] Serialization round-trip ----
    try
        testArr = [1.1, 2.2, 3.3, 4.4, 5.5];
        pyArr = py.numpy.array(testArr);
        backArr = double(pyArr);
        maxErr = max(abs(testArr - backArr));
        if maxErr < 1e-10
            [passCount, failCount] = printResult('T07', ...
                'Serialization round-trip', 'PASS', '', passCount, failCount);
        else
            [passCount, failCount] = printResult('T07', ...
                'Serialization round-trip', 'FAIL', ...
                sprintf('Max round-trip error: %.2e (expected < 1e-10)', maxErr), ...
                passCount, failCount);
        end
    catch ME
        [passCount, failCount] = printResult('T07', ...
            'Serialization round-trip', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T08] OutOfProcess mode - stable over 10 calls ----
    try
        successCount = 0;
        for k = 1:10
            r = pb_indicators(close, high, low, open_, volume);
            if isfield(r, 'sma20') && ~isnan(r.sma20)
                successCount = successCount + 1;
            end
        end
        if successCount == 10
            [passCount, failCount] = printResult('T08', ...
                'OutOfProcess mode - stable over 10 calls', 'PASS', '', ...
                passCount, failCount);
        else
            [passCount, failCount] = printResult('T08', ...
                'OutOfProcess mode - stable over 10 calls', 'FAIL', ...
                sprintf('Only %d/10 calls succeeded', successCount), ...
                passCount, failCount);
        end
    catch ME
        [passCount, failCount] = printResult('T08', ...
            'OutOfProcess mode - stable over 10 calls', 'FAIL', ME.message, ...
            passCount, failCount);
    end

    % ---- [T09] OutOfProcess crash recovery ----
    try
        % Intentionally cause a Python error, then verify bridge recovers
        try
            py.eval('1/0', py.dict());  %#ok<NASGU> - deliberate ZeroDivisionError
        catch
            % Expected to fail
        end
        % Now call a valid function - bridge should recover
        r = pb_indicators(close, high, low, open_, volume);
        if isfield(r, 'sma20') && ~isnan(r.sma20)
            [passCount, failCount] = printResult('T09', ...
                'OutOfProcess crash recovery', 'PASS', '', passCount, failCount);
        else
            [passCount, failCount] = printResult('T09', ...
                'OutOfProcess crash recovery', 'FAIL', ...
                'Bridge did not recover after Python error', passCount, failCount);
        end
    catch ME
        [passCount, failCount] = printResult('T09', ...
            'OutOfProcess crash recovery', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T10] scipy installed ----
    try
        py.importlib.import_module('scipy');
        [passCount, failCount] = printResult('T10', ...
            'pySetup.m - scipy installed', 'PASS', '', passCount, failCount);
    catch ME
        [passCount, failCount] = printResult('T10', ...
            'pySetup.m - scipy installed', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T11] empyrical installed ----
    try
        py.importlib.import_module('empyrical');
        [passCount, failCount] = printResult('T11', ...
            'pySetup.m - empyrical installed', 'PASS', '', passCount, failCount);
    catch ME
        [passCount, failCount] = printResult('T11', ...
            'pySetup.m - empyrical installed', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- [T12] backtrader installed ----
    try
        py.importlib.import_module('backtrader');
        [passCount, failCount] = printResult('T12', ...
            'pySetup.m - backtrader installed', 'PASS', '', passCount, failCount);
    catch ME
        [passCount, failCount] = printResult('T12', ...
            'pySetup.m - backtrader installed', 'FAIL', ME.message, passCount, failCount);
    end

    % ---- Summary ----
    fprintf('\n=== RESULTS: %d PASS, %d FAIL ===\n', passCount, failCount);
    if failCount == 0
        fprintf('=== SPRINT S01: COMPLETE ===\n');
    else
        fprintf('=== SPRINT S01: INCOMPLETE - fix failures then re-run ===\n');
    end
end


function [passCount, failCount] = printResult(id, name, status, detail, passCount, failCount)
% PRINTRESULT Print a formatted test result line
    dots = repmat('.', 1, max(1, 60 - length(name)));
    fprintf('[%s] %s %s %s\n', id, name, dots, status);
    if strcmp(status, 'FAIL') && ~isempty(detail)
        fprintf('       FAIL DETAIL: %s\n', detail);
        failCount = failCount + 1;
    elseif strcmp(status, 'PASS')
        passCount = passCount + 1;
    end
end
