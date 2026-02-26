function demo_helpers()
% DEMO_HELPERS Shared utility functions for tutorial demo scripts
%
% Usage:
%   Call individual helpers as local functions from any demo script.
%   To use, copy the needed helper into your script or call:
%     demo_helpers  (displays available helpers)

    fprintf('Demo Helper Functions:\n');
    fprintf('  printHeader(title)          - Print section header with timestamp\n');
    fprintf('  printStep(n, desc)          - Print numbered step\n');
    fprintf('  printTable(headers, data)   - Print formatted text table\n');
    fprintf('  printResult(label, value)   - Print label: value pair\n');
    fprintf('  printDone()                 - Print completion message\n');
    fprintf('  printSeparator()            - Print divider line\n');
    fprintf('\nThese are embedded as local functions inside each demo script.\n');
end
