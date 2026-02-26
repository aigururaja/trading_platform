function install()
% INSTALL One-time setup for the MATLAB Trading Platform
%
% Description:
%   Detects MATLAB and Python installations, creates required
%   directories, installs Python dependencies, generates
%   config/local_config.m with machine-specific paths, and runs
%   a quick smoke test to verify everything works.
%
%   Safe to run multiple times (idempotent).
%
% Inputs:
%   None
%
% Outputs:
%   Displays formatted progress to the command window.
%
% Example:
%   cd('C:\dev\trading_platform');
%   install

    projectRoot = fileparts(mfilename('fullpath'));
    addpath(genpath(projectRoot));

    fprintf('\n');
    fprintf('  ============================================================\n');
    fprintf('  MATLAB Trading Platform - Installer\n');
    fprintf('  ============================================================\n');
    fprintf('  Date:     %s\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
    fprintf('  Platform: %s\n', computer);
    fprintf('  ============================================================\n\n');

    allOK = true;

    % ---- Step 1: Detect MATLAB ----
    printStep(1, 'Detecting MATLAB installation');
    matlabDir = matlabroot;
    matlabVer = version;
    printOK(sprintf('MATLAB %s at %s', matlabVer, matlabDir));

    % ---- Step 2: Detect Python ----
    printStep(2, 'Detecting Python installation');
    pythonPath = findPython(projectRoot);
    if isempty(pythonPath)
        printFAIL('Python 3.8+ not found.');
        fprintf('    --> Install Python 3.8+ from https://www.python.org/downloads/\n');
        fprintf('    --> Then re-run: install\n');
        allOK = false;
        printSummary(allOK);
        return;
    end

    % Verify version >= 3.8
    [status, verStr] = system(sprintf('"%s" --version', pythonPath));
    if status ~= 0
        printFAIL(sprintf('Cannot run Python at: %s', pythonPath));
        allOK = false;
        printSummary(allOK);
        return;
    end
    verStr = strtrim(verStr);
    parts = regexp(verStr, '(\d+)\.(\d+)', 'tokens', 'once');
    if ~isempty(parts)
        major = str2double(parts{1});
        minor = str2double(parts{2});
        if major < 3 || (major == 3 && minor < 8)
            printFAIL(sprintf('Python %d.%d found, but 3.8+ is required.', major, minor));
            allOK = false;
            printSummary(allOK);
            return;
        end
    end
    printOK(sprintf('%s at %s', verStr, pythonPath));

    % ---- Step 3: Create required directories ----
    printStep(3, 'Creating required directories');
    dirs = {'data', 'logs', 'profiles'};
    for i = 1:numel(dirs)
        d = fullfile(projectRoot, dirs{i});
        if ~exist(d, 'dir')
            mkdir(d);
            printOK(sprintf('Created %s/', dirs{i}));
        else
            printOK(sprintf('%s/ already exists', dirs{i}));
        end
    end

    % ---- Step 4: Generate config/local_config.m ----
    printStep(4, 'Generating config/local_config.m');
    localCfgPath = fullfile(projectRoot, 'config', 'local_config.m');
    writeLocalConfig(localCfgPath, matlabDir, pythonPath);
    printOK(sprintf('Written to config/local_config.m'));

    % ---- Step 5: Update .gitignore ----
    printStep(5, 'Updating .gitignore');
    ensureGitignore(projectRoot);
    printOK('.gitignore up to date');

    % ---- Step 6: Configure pyenv ----
    printStep(6, 'Configuring MATLAB-Python bridge (OutOfProcess)');
    try
        pe = pyenv;
        if pe.Status == "NotLoaded"
            pyenv('Version', pythonPath, 'ExecutionMode', 'OutOfProcess');
        end
        pe = pyenv;
        printOK(sprintf('pyenv: Python %s, %s mode', ...
            char(pe.Version), char(pe.ExecutionMode)));
    catch ME
        if contains(ME.message, 'cannot be changed')
            pe = pyenv;
            printOK(sprintf('pyenv already loaded: Python %s', char(pe.Version)));
        else
            printFAIL(sprintf('pyenv failed: %s', ME.message));
            allOK = false;
        end
    end

    % ---- Step 7: Install Python packages ----
    printStep(7, 'Installing Python packages');
    reqFile = fullfile(projectRoot, 'requirements.txt');
    if exist(reqFile, 'file')
        fprintf('    Running: pip install -r requirements.txt\n');
        [status, ~] = system(sprintf('"%s" -m pip install -r "%s" --quiet', ...
            pythonPath, reqFile));
        if status == 0
            printOK('pip install completed');
        else
            printWARN('pip install had issues (will verify individually)');
        end
    else
        printWARN('requirements.txt not found, using pySetup fallback');
    end

    % Verify all packages via pySetup (handles empyrical local shim)
    fprintf('    Verifying packages via pySetup...\n');
    try
        r = pySetup(true);
        if r.allInstalled
            printOK(sprintf('All %d packages verified', numel(fieldnames(r.packages))));
        else
            missing = {};
            fnames = fieldnames(r.packages);
            for i = 1:numel(fnames)
                if ~r.packages.(fnames{i})
                    missing{end+1} = fnames{i}; %#ok<AGROW>
                end
            end
            printFAIL(sprintf('Missing packages: %s', strjoin(missing, ', ')));
            allOK = false;
        end
    catch ME
        printFAIL(sprintf('pySetup failed: %s', ME.message));
        allOK = false;
    end

    % ---- Step 8: Smoke test ----
    printStep(8, 'Running smoke test');
    smokeOK = runSmokeTest(projectRoot);
    if ~smokeOK
        allOK = false;
    end

    printSummary(allOK);
end


% =========================================================================
%  HELPER FUNCTIONS
% =========================================================================

function pythonPath = findPython(projectRoot)
% Find Python executable across platforms
    pythonPath = '';

    % (A) Check existing local_config
    localCfg = fullfile(projectRoot, 'config', 'local_config.m');
    if exist(localCfg, 'file')
        try
            tmpCfg = struct('pythonPath', '');
            tmpCfg = local_config(tmpCfg);
            if ~isempty(tmpCfg.pythonPath) && exist(tmpCfg.pythonPath, 'file')
                pythonPath = tmpCfg.pythonPath;
                return;
            end
        catch
        end
    end

    % (B) Check pyenv
    try
        pe = pyenv;
        if strlength(pe.Executable) > 0 && exist(char(pe.Executable), 'file')
            pythonPath = char(pe.Executable);
            return;
        end
    catch
    end

    % (C) Platform-specific locations
    if ispc
        candidates = {};
        localApp = getenv('LOCALAPPDATA');
        progFiles = getenv('PROGRAMFILES');
        userProf = getenv('USERPROFILE');
        for base = {fullfile(localApp, 'Programs', 'Python'), ...
                    fullfile(progFiles)}
            if exist(base{1}, 'dir')
                d = dir(fullfile(base{1}, 'Python3*'));
                for j = 1:numel(d)
                    if d(j).isdir
                        candidates{end+1} = fullfile(d(j).folder, d(j).name, 'python.exe'); %#ok<AGROW>
                    end
                end
            end
        end
        candidates{end+1} = fullfile(userProf, 'anaconda3', 'python.exe');
        candidates{end+1} = fullfile(userProf, 'miniconda3', 'python.exe');
    elseif ismac
        candidates = { ...
            '/usr/local/bin/python3', '/opt/homebrew/bin/python3', ...
            fullfile(getenv('HOME'), 'anaconda3', 'bin', 'python3'), ...
            fullfile(getenv('HOME'), 'miniconda3', 'bin', 'python3')};
    else
        candidates = { ...
            '/usr/bin/python3', '/usr/local/bin/python3', ...
            fullfile(getenv('HOME'), 'anaconda3', 'bin', 'python3'), ...
            fullfile(getenv('HOME'), 'miniconda3', 'bin', 'python3')};
    end

    for i = 1:numel(candidates)
        if exist(candidates{i}, 'file')
            pythonPath = candidates{i};
            return;
        end
    end

    % (D) System PATH
    if ispc
        [s, r] = system('where python 2>nul');
    else
        [s, r] = system('which python3 2>/dev/null');
    end
    if s == 0
        lines = strsplit(strtrim(r), newline);
        pythonPath = strtrim(lines{1});
        if exist(pythonPath, 'file'), return; end
    end

    % (E) Interactive prompt
    fprintf('\n');
    printWARN('Could not auto-detect Python.');
    userPath = input('    Enter full path to python executable (or Enter to abort): ', 's');
    userPath = strtrim(userPath);
    if ~isempty(userPath) && exist(userPath, 'file')
        pythonPath = userPath;
    end
end


function writeLocalConfig(filePath, matlabDir, pythonPath)
% Generate config/local_config.m with machine-specific paths
    fid = fopen(filePath, 'w');
    if fid == -1
        error('install:writeError', 'Cannot write to %s', filePath);
    end
    fprintf(fid, 'function cfg = local_config(cfg)\n');
    fprintf(fid, '%% LOCAL_CONFIG Machine-specific path overrides\n');
    fprintf(fid, '%%\n');
    fprintf(fid, '%% Description:\n');
    fprintf(fid, '%%   Generated by install.m on %s.\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));
    fprintf(fid, '%%   Edit this file to override auto-detected paths.\n');
    fprintf(fid, '%%   This file is gitignored.\n');
    fprintf(fid, '\n');
    fprintf(fid, '    cfg.matlabRoot = ''%s'';\n', strrep(matlabDir, '''', ''''''));
    fprintf(fid, '    cfg.pythonPath = ''%s'';\n', strrep(pythonPath, '''', ''''''));
    fprintf(fid, 'end\n');
    fclose(fid);
end


function ensureGitignore(projectRoot)
% Add installer-related entries to .gitignore if not present
    gitignorePath = fullfile(projectRoot, '.gitignore');
    entries = {'config/local_config.m', 'data/'};

    if exist(gitignorePath, 'file')
        content = fileread(gitignorePath);
    else
        content = '';
    end

    fid = fopen(gitignorePath, 'a');
    for i = 1:numel(entries)
        if ~contains(content, entries{i})
            fprintf(fid, '%s\n', entries{i});
        end
    end
    fclose(fid);
end


function ok = runSmokeTest(projectRoot)
% Quick verification that critical subsystems work
    ok = true;
    checks = 0; passed = 0;

    % (1) config() loads
    checks = checks + 1;
    try
        cfg = config();
        if isfield(cfg, 'projectRoot') && isfield(cfg, 'pythonPath')
            printSmoke('config() loads correctly', true);
            passed = passed + 1;
        else
            printSmoke('config() loads correctly', false); ok = false;
        end
    catch ME
        printSmoke(sprintf('config() - %s', ME.message), false); ok = false;
    end

    % (2) Python bridge: numpy round-trip
    checks = checks + 1;
    try
        testArr = [1.5, 2.5, 3.5];
        pyArr = py.numpy.array(testArr);
        backArr = double(pyArr);
        if max(abs(testArr - backArr)) < 1e-10
            printSmoke('Python bridge round-trip', true);
            passed = passed + 1;
        else
            printSmoke('Python bridge round-trip', false); ok = false;
        end
    catch ME
        printSmoke(sprintf('Python bridge - %s', ME.message), false); ok = false;
    end

    % (3) pb_indicators
    checks = checks + 1;
    try
        rng(42);
        n = 50;
        c = cumsum(randn(n,1)*0.5) + 100;
        ind = pb_indicators(c, c+1, c-1, c+0.5, ones(n,1)*1e6);
        if isfield(ind, 'sma20') && isfield(ind, 'rsi14')
            printSmoke('pb_indicators computes indicators', true);
            passed = passed + 1;
        else
            printSmoke('pb_indicators computes indicators', false); ok = false;
        end
    catch ME
        printSmoke(sprintf('pb_indicators - %s', ME.message), false); ok = false;
    end

    % (4) Directories exist
    checks = checks + 1;
    dirs = {'data', 'logs', 'profiles'};
    dirOK = true;
    for i = 1:numel(dirs)
        if ~exist(fullfile(projectRoot, dirs{i}), 'dir')
            dirOK = false;
        end
    end
    if dirOK
        printSmoke('Required directories exist', true); passed = passed + 1;
    else
        printSmoke('Required directories exist', false); ok = false;
    end

    % (5) um_createProfile
    checks = checks + 1;
    try
        prof = um_createProfile('install_test', 'trainer');
        if strcmp(prof.role, 'trainer')
            printSmoke('um_createProfile works', true); passed = passed + 1;
        else
            printSmoke('um_createProfile works', false); ok = false;
        end
    catch ME
        printSmoke(sprintf('um_createProfile - %s', ME.message), false); ok = false;
    end

    fprintf('    Smoke test: %d/%d passed\n', passed, checks);
end


% =========================================================================
%  OUTPUT HELPERS
% =========================================================================

function printStep(n, msg)
    fprintf('  [Step %d] %s\n', n, msg);
end

function printOK(msg)
    fprintf('    [OK] %s\n', msg);
end

function printFAIL(msg)
    fprintf(2, '    [FAIL] %s\n', msg);
end

function printWARN(msg)
    fprintf('    [WARN] %s\n', msg);
end

function printSmoke(name, passed)
    if passed
        fprintf('    [OK]   %s\n', name);
    else
        fprintf(2, '    [FAIL] %s\n', name);
    end
end

function printSummary(allOK)
    fprintf('\n');
    fprintf('  ============================================================\n');
    if allOK
        fprintf('  INSTALLATION COMPLETE\n');
        fprintf('  ============================================================\n');
        fprintf('  To get started:\n');
        fprintf('    1. Run:  run_test(''S01'')   - verify Python bridge\n');
        fprintf('    2. Run:  run_test(''all'')   - run full test suite (214 tests)\n');
        fprintf('    3. Run:  install_check      - detailed environment check\n');
        fprintf('  ============================================================\n');
    else
        fprintf('  INSTALLATION INCOMPLETE - see errors above\n');
        fprintf('  ============================================================\n');
        fprintf('  Fix the issues above, then re-run:  install\n');
        fprintf('  ============================================================\n');
    end
    fprintf('\n');
end
