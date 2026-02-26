function result = pySetup(forceReinstall)
% PYSETUP Detect Python, configure pyenv OutOfProcess, verify packages
%
% Description:
%   Detects Python installation, configures MATLAB's pyenv to use
%   OutOfProcess execution mode, and verifies all required Python
%   packages are installed. Auto-installs missing packages via pip.
%
% Inputs:
%   forceReinstall - (optional) logical, if true re-check all packages
%
% Outputs:
%   result - struct with fields:
%     .pythonVersion  - char, Python version detected
%     .executionMode  - char, 'OutOfProcess' or 'InProcess'
%     .packages       - struct, package names as fields (true/false)
%     .allInstalled   - logical, true if all required packages installed
%
% Example:
%   r = pySetup();
%   fprintf('Python %s, all packages: %d\n', r.pythonVersion, r.allInstalled);

    if nargin < 1
        forceReinstall = false;
    end

    cfg = config();

    % Configure pyenv if not yet loaded
    pe = pyenv;
    if pe.Status == "NotLoaded"
        try
            pyenv('Version', cfg.pythonPath, 'ExecutionMode', 'OutOfProcess');
        catch ME
            if contains(ME.message, 'cannot be changed')
                % Already configured, just proceed
            else
                rethrow(ME);
            end
        end
        pe = pyenv;
    end

    result.pythonVersion = char(pe.Version);
    result.executionMode = char(pe.ExecutionMode);

    % Add bridge/python to Python path (for local shims like empyrical)
    bridgePyDir = fullfile(cfg.projectRoot, 'bridge', 'python');
    bridgePyDir = strrep(bridgePyDir, '\', '/');
    if count(py.sys.path, bridgePyDir) == 0
        insert(py.sys.path, int64(0), bridgePyDir);
    end

    % Required packages: {pipName, importName}
    % empyrical: upstream broken on Py3.12+, local shim in bridge/python/
    packages = {
        'numpy',            'numpy';
        'pandas',           'pandas';
        'pandas-ta',        'pandas_ta';
        'scikit-learn',     'sklearn';
        'scipy',            'scipy';
        'empyrical',        'empyrical';
        'backtrader',       'backtrader';
        'requests',         'requests';
        'yfinance',         'yfinance';
        'websocket-client', 'websocket';
        'finnhub-python',   'finnhub';
        'joblib',           'joblib';
    };

    result.packages = struct();
    allOk = true;

    for i = 1:size(packages, 1)
        pipName    = packages{i, 1};
        importName = packages{i, 2};
        fieldName  = matlab.lang.makeValidName(pipName);

        installed = false;
        if ~forceReinstall
            try
                py.importlib.import_module(importName);
                installed = true;
            catch
                installed = false;
            end
        end

        if ~installed
            % Try pip install first
            fprintf('Installing %s ... ', pipName);
            [status, ~] = system(sprintf('"%s" -m pip install %s --quiet', ...
                cfg.pythonPath, pipName));
            if status == 0
                try
                    py.importlib.import_module(importName);
                    installed = true;
                    fprintf('OK\n');
                catch
                    installed = false;
                    fprintf('FAIL (import)\n');
                end
            else
                % pip failed — check if local shim exists in bridge/python
                try
                    py.importlib.import_module(importName);
                    installed = true;
                    fprintf('OK (local shim)\n');
                catch
                    installed = false;
                    fprintf('FAIL (pip + no local shim)\n');
                end
            end
        end

        result.packages.(fieldName) = installed;
        if ~installed
            allOk = false;
        end
    end

    result.allInstalled = allOk;
end
