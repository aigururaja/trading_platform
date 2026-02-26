function result = pb_indicators(close, high, low, open_, volume)
% PB_INDICATORS Compute technical indicators via Python bridge
%
% Description:
%   Calls bridge/python/indicators.py to compute technical indicators
%   from OHLCV data using the pandas-ta library.
%
% Inputs:
%   close  - double array of close prices
%   high   - double array of high prices
%   low    - double array of low prices
%   open_  - double array of open prices
%   volume - double array of volume data
%
% Outputs:
%   result - struct with fields:
%     .sma20, .sma50, .ema12, .ema26, .rsi14
%     .macd, .macd_signal, .macd_hist
%     .bb_upper, .bb_middle, .bb_lower
%     .atr14, .vwap, .stoch_k, .stoch_d
%     .adx14, .obv, .mfi14
%
% Example:
%   close = cumsum(randn(100,1)) + 100;
%   r = pb_indicators(close, close+1, close-1, close+0.5, ones(100,1)*1e6);
%   disp(r.rsi14);

    % Ensure Python bridge is ready
    pySetup();

    % Add bridge/python to Python sys.path
    bridgePyDir = fullfile(fileparts(mfilename('fullpath')), 'python');
    bridgePyDir = strrep(bridgePyDir, '\', '/');
    if count(py.sys.path, bridgePyDir) == 0
        insert(py.sys.path, int64(0), bridgePyDir);
    end

    try
        % Import and reload to pick up any changes
        indicators = py.importlib.import_module('indicators');
        py.importlib.reload(indicators);

        % Convert MATLAB column vectors to Python-friendly row arrays
        pyClose  = py.numpy.array(double(close(:)'));
        pyHigh   = py.numpy.array(double(high(:)'));
        pyLow    = py.numpy.array(double(low(:)'));
        pyOpen   = py.numpy.array(double(open_(:)'));
        pyVolume = py.numpy.array(double(volume(:)'));

        % Call Python
        pyResult = indicators.compute_indicators(pyClose, pyHigh, pyLow, pyOpen, pyVolume);

        % Convert Python dict to MATLAB struct
        result = struct();
        keys = cell(py.list(pyResult.keys()));
        for i = 1:length(keys)
            key = char(keys{i});
            result.(key) = double(pyResult{key});
        end

    catch ME
        error('pb_indicators:pythonError', 'Python bridge error: %s', ME.message);
    end
end
