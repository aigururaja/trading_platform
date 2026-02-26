function install_check()
% INSTALL_CHECK Post-install verification for the MATLAB Trading Platform
%
% Description:
%   Verifies that the platform is correctly installed and configured.
%   Checks MATLAB, Python, packages, directories, and bridge.
%   Run after install.m or to diagnose environment issues.
%
% Inputs:
%   None
%
% Outputs:
%   Displays formatted pass/fail results to the command window.
%
% Example:
%   install_check

    projectRoot = fileparts(mfilename('fullpath'));
    addpath(genpath(projectRoot));

    fprintf('\n=== INSTALL CHECK: MATLAB Trading Platform ===\n');
    fprintf('Date: %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
    fprintf('Platform: %s\n\n', computer);

    p = 0; f = 0;

    % ---- [C01] MATLAB version ----
    try
        v = version;
        [p, f] = pr('C01', sprintf('MATLAB version: %s', v), 'PASS', '', p, f);
    catch ME
        [p, f] = pr('C01', 'MATLAB version', 'FAIL', ME.message, p, f);
    end

    % ---- [C02] config.m loads with all fields ----
    try
        cfg = config();
        reqFields = {'projectRoot', 'matlabRoot', 'pythonPath', 'dataDir', 'logDir'};
        missing = {};
        for i = 1:numel(reqFields)
            if ~isfield(cfg, reqFields{i})
                missing{end+1} = reqFields{i}; %#ok<AGROW>
            end
        end
        if isempty(missing)
            [p, f] = pr('C02', 'config.m loads with all fields', 'PASS', '', p, f);
        else
            [p, f] = pr('C02', 'config.m loads', 'FAIL', ...
                sprintf('Missing: %s', strjoin(missing, ', ')), p, f);
        end
    catch ME
        [p, f] = pr('C02', 'config.m loads', 'FAIL', ME.message, p, f);
    end

    % ---- [C03] local_config.m exists ----
    try
        lcPath = fullfile(projectRoot, 'config', 'local_config.m');
        if exist(lcPath, 'file')
            [p, f] = pr('C03', 'config/local_config.m exists', 'PASS', '', p, f);
        else
            [p, f] = pr('C03', 'config/local_config.m exists', 'FAIL', ...
                'Run install first', p, f);
        end
    catch ME
        [p, f] = pr('C03', 'local_config.m', 'FAIL', ME.message, p, f);
    end

    % ---- [C04] Python executable exists and runs ----
    try
        cfg = config();
        if ~isempty(cfg.pythonPath) && exist(cfg.pythonPath, 'file')
            [status, verStr] = system(sprintf('"%s" --version', cfg.pythonPath));
            if status == 0
                [p, f] = pr('C04', sprintf('Python found: %s', strtrim(verStr)), 'PASS', '', p, f);
            else
                [p, f] = pr('C04', 'Python runs', 'FAIL', 'Cannot execute', p, f);
            end
        else
            [p, f] = pr('C04', 'Python exists', 'FAIL', ...
                sprintf('Not found: %s', cfg.pythonPath), p, f);
        end
    catch ME
        [p, f] = pr('C04', 'Python check', 'FAIL', ME.message, p, f);
    end

    % ---- [C05] Python version >= 3.8 ----
    try
        cfg = config();
        [~, verStr] = system(sprintf('"%s" --version', cfg.pythonPath));
        parts = regexp(strtrim(verStr), '(\d+)\.(\d+)', 'tokens', 'once');
        major = str2double(parts{1});
        minor = str2double(parts{2});
        if major >= 3 && minor >= 8
            [p, f] = pr('C05', sprintf('Python %d.%d >= 3.8', major, minor), 'PASS', '', p, f);
        else
            [p, f] = pr('C05', sprintf('Python %d.%d', major, minor), 'FAIL', ...
                'Requires 3.8+', p, f);
        end
    catch ME
        [p, f] = pr('C05', 'Python version', 'FAIL', ME.message, p, f);
    end

    % ---- [C06] All Python packages installed (runs pySetup which configures pyenv) ----
    try
        r = pySetup();
        if r.allInstalled
            [p, f] = pr('C06', sprintf('All %d Python packages installed', ...
                numel(fieldnames(r.packages))), 'PASS', '', p, f);
        else
            missing = {};
            fnames = fieldnames(r.packages);
            for i = 1:numel(fnames)
                if ~r.packages.(fnames{i})
                    missing{end+1} = fnames{i}; %#ok<AGROW>
                end
            end
            [p, f] = pr('C06', 'Python packages', 'FAIL', ...
                sprintf('Missing: %s', strjoin(missing, ', ')), p, f);
        end
    catch ME
        [p, f] = pr('C06', 'Python packages', 'FAIL', ME.message, p, f);
    end

    % ---- [C07] pyenv configured OutOfProcess ----
    try
        pe = pyenv;
        mode = char(pe.ExecutionMode);
        if strcmp(mode, 'OutOfProcess')
            [p, f] = pr('C07', 'pyenv ExecutionMode = OutOfProcess', 'PASS', '', p, f);
        else
            [p, f] = pr('C07', sprintf('pyenv mode = %s (OutOfProcess recommended)', mode), 'PASS', '', p, f);
        end
    catch ME
        [p, f] = pr('C07', 'pyenv check', 'FAIL', ME.message, p, f);
    end

    % ---- [C08] Required directories exist ----
    try
        dirs = {'data', 'logs', 'profiles'};
        missingDirs = {};
        for i = 1:numel(dirs)
            if ~exist(fullfile(projectRoot, dirs{i}), 'dir')
                missingDirs{end+1} = dirs{i}; %#ok<AGROW>
            end
        end
        if isempty(missingDirs)
            [p, f] = pr('C08', 'Required directories (data, logs, profiles)', 'PASS', '', p, f);
        else
            [p, f] = pr('C08', 'Directories', 'FAIL', ...
                sprintf('Missing: %s', strjoin(missingDirs, ', ')), p, f);
        end
    catch ME
        [p, f] = pr('C08', 'Directories', 'FAIL', ME.message, p, f);
    end

    % ---- [C09] Python bridge: numpy round-trip ----
    try
        testArr = [1.1, 2.2, 3.3];
        pyArr = py.numpy.array(testArr);
        backArr = double(pyArr);
        if max(abs(testArr - backArr)) < 1e-10
            [p, f] = pr('C09', 'Python bridge: numpy round-trip', 'PASS', '', p, f);
        else
            [p, f] = pr('C09', 'numpy round-trip', 'FAIL', 'Data mismatch', p, f);
        end
    catch ME
        [p, f] = pr('C09', 'numpy round-trip', 'FAIL', ME.message, p, f);
    end

    % ---- [C10] pb_indicators smoke test ----
    try
        rng(42);
        n = 50;
        c = cumsum(randn(n,1)*0.5) + 100;
        ind = pb_indicators(c, c+1, c-1, c+0.5, ones(n,1)*1e6);
        if isfield(ind, 'sma20') && isfield(ind, 'rsi14')
            [p, f] = pr('C10', 'pb_indicators smoke test', 'PASS', '', p, f);
        else
            [p, f] = pr('C10', 'pb_indicators', 'FAIL', 'Missing fields', p, f);
        end
    catch ME
        [p, f] = pr('C10', 'pb_indicators', 'FAIL', ME.message, p, f);
    end

    % ---- [C11] requirements.txt exists ----
    try
        reqFile = fullfile(projectRoot, 'requirements.txt');
        if exist(reqFile, 'file')
            [p, f] = pr('C11', 'requirements.txt exists', 'PASS', '', p, f);
        else
            [p, f] = pr('C11', 'requirements.txt', 'FAIL', 'File missing', p, f);
        end
    catch ME
        [p, f] = pr('C11', 'requirements.txt', 'FAIL', ME.message, p, f);
    end

    % ---- [C12] .gitignore includes local_config.m ----
    try
        giPath = fullfile(projectRoot, '.gitignore');
        if exist(giPath, 'file')
            content = fileread(giPath);
            if contains(content, 'local_config.m')
                [p, f] = pr('C12', '.gitignore includes local_config.m', 'PASS', '', p, f);
            else
                [p, f] = pr('C12', '.gitignore local_config.m entry', 'FAIL', ...
                    'Missing from .gitignore', p, f);
            end
        else
            [p, f] = pr('C12', '.gitignore exists', 'FAIL', 'No .gitignore', p, f);
        end
    catch ME
        [p, f] = pr('C12', '.gitignore check', 'FAIL', ME.message, p, f);
    end

    % ---- Summary ----
    fprintf('\n=== RESULTS: %d PASS, %d FAIL ===\n', p, f);
    if f == 0
        fprintf('=== INSTALLATION VERIFIED ===\n\n');
    else
        fprintf('=== FIX ISSUES ABOVE, THEN RE-RUN: install_check ===\n\n');
    end
end


function [passCount, failCount] = pr(id, name, status, detail, passCount, failCount)
    dots = repmat('.', 1, max(1, 60 - length(name)));
    fprintf('[%s] %s %s %s\n', id, name, dots, status);
    if strcmp(status, 'FAIL') && ~isempty(detail)
        fprintf('       DETAIL: %s\n', detail);
        failCount = failCount + 1;
    elseif strcmp(status, 'PASS')
        passCount = passCount + 1;
    end
end
