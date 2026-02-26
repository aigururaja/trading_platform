function run_test(sprintId)
% RUN_TEST Master test runner for the MATLAB Trading Platform
%
% Description:
%   Runs the named test file for a given sprint and displays
%   formatted output suitable for pasting to Claude.
%
% Inputs:
%   sprintId - char, sprint identifier: 'S01', 'S02', ..., 'all'
%
% Outputs:
%   Displays formatted test results to the command window.
%
% Example:
%   run_test('S01')
%   run_test('all')

    if nargin < 1
        error('run_test:noInput', 'Usage: run_test(''S01'')');
    end

    % Add all project subdirectories to path
    projectRoot = fileparts(mfilename('fullpath'));
    addpath(genpath(projectRoot));

    sprintId = upper(strtrim(sprintId));

    if strcmp(sprintId, 'ALL')
        testDir = fullfile(projectRoot, 'tests');
        testFiles = dir(fullfile(testDir, 'test_S*.m'));
        if isempty(testFiles)
            fprintf('No test files found in %s\n', testDir);
            return;
        end
        for i = 1:length(testFiles)
            [~, fname, ~] = fileparts(testFiles(i).name);
            fprintf('\n');
            feval(fname);
            fprintf('\n');
        end
    else
        % Find matching test file for this sprint
        testDir = fullfile(projectRoot, 'tests');
        testFiles = dir(fullfile(testDir, ['test_' sprintId '_*.m']));
        if isempty(testFiles)
            error('run_test:notFound', ...
                'No test file found for sprint %s in %s', sprintId, testDir);
        end
        [~, fname, ~] = fileparts(testFiles(1).name);
        feval(fname);
    end
end
