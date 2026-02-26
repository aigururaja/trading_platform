function cfg = config()
% CONFIG Return project configuration struct
%
% Description:
%   Returns a struct containing all project paths and settings.
%   Auto-detects MATLAB root and Python path. If config/local_config.m
%   exists, it is called to override any auto-detected values
%   (machine-specific paths that should not be committed to git).
%
% Inputs:
%   None
%
% Outputs:
%   cfg - struct with fields:
%     .projectRoot - project root directory
%     .matlabRoot  - MATLAB installation root
%     .pythonPath  - Python executable path
%     .dataDir     - data directory
%     .logDir      - log directory
%
% Example:
%   cfg = config();
%   fprintf('Project root: %s\n', cfg.projectRoot);

    cfg.projectRoot = fileparts(fileparts(mfilename('fullpath')));
    cfg.matlabRoot  = matlabroot;
    cfg.pythonPath  = detectPython();
    cfg.dataDir     = fullfile(cfg.projectRoot, 'data');
    cfg.logDir      = fullfile(cfg.projectRoot, 'logs');

    % Override with local_config.m if it exists
    localCfgFile = fullfile(cfg.projectRoot, 'config', 'local_config.m');
    if exist(localCfgFile, 'file')
        cfg = local_config(cfg);
    end
end


function pythonPath = detectPython()
% DETECTPYTHON Auto-detect Python executable path
    pythonPath = '';

    % (1) Check pyenv first
    try
        pe = pyenv;
        if strlength(pe.Executable) > 0
            pythonPath = char(pe.Executable);
            return;
        end
    catch
    end

    % (2) Platform-specific well-known locations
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
            '/usr/local/bin/python3', ...
            '/opt/homebrew/bin/python3', ...
            fullfile(getenv('HOME'), 'anaconda3', 'bin', 'python3'), ...
            fullfile(getenv('HOME'), 'miniconda3', 'bin', 'python3')};
    else
        candidates = { ...
            '/usr/bin/python3', ...
            '/usr/local/bin/python3', ...
            fullfile(getenv('HOME'), 'anaconda3', 'bin', 'python3'), ...
            fullfile(getenv('HOME'), 'miniconda3', 'bin', 'python3')};
    end

    for i = 1:numel(candidates)
        if exist(candidates{i}, 'file')
            pythonPath = candidates{i};
            return;
        end
    end

    % (3) System PATH fallback
    if ispc
        [s, r] = system('where python 2>nul');
    else
        [s, r] = system('which python3 2>/dev/null');
    end
    if s == 0
        lines = strsplit(strtrim(r), newline);
        pythonPath = strtrim(lines{1});
    end
end
