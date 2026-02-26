function cfg = config()
% CONFIG Return project configuration struct
%
% Description:
%   Returns a struct containing all project paths and settings.
%   All code should use this instead of hardcoded paths.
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
    cfg.matlabRoot  = 'C:\Program Files\MATLAB\R2025b';
    cfg.pythonPath  = 'C:\Users\mehaa\AppData\Local\Programs\Python\Python312\python.exe';
    cfg.dataDir     = fullfile(cfg.projectRoot, 'data');
    cfg.logDir      = fullfile(cfg.projectRoot, 'logs');
end
