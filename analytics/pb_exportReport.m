function result = pb_exportReport(data, format, filepath)
% PB_EXPORTREPORT Export analytics data to file (CSV, JSON, HTML)
%
% Description:
%   Exports backtest results, tearsheets, or custom data to a file.
%   Supports CSV, JSON, and HTML formats.
%
% Inputs:
%   data     - struct, data to export (backtest result or tearsheet)
%   format   - char, one of: 'csv', 'json', 'html'
%   filepath - char, output file path (optional, returns string if empty)
%
% Outputs:
%   result - struct with:
%     .success  - logical
%     .content  - char, the exported content string
%     .format   - char, format used
%     .filepath - char, file written to (empty if no file)
%
% Example:
%   r = pb_exportReport(backtestResult, 'csv', 'report.csv');

    if nargin < 3, filepath = ''; end

    switch lower(format)
        case 'csv'
            content = exportCSV(data);
        case 'json'
            content = exportJSON(data);
        case 'html'
            if ischar(data)
                content = data;  % already HTML string
            elseif isfield(data, 'metrics')
                content = pb_tearsheet(data, struct('format', 'html'));
            else
                ts = pb_tearsheet(data, struct('format', 'html'));
                content = ts;
            end
        otherwise
            error('pb_exportReport:unknownFormat', ...
                'Unknown format: %s. Use csv, json, or html.', format);
    end

    result.success  = true;
    result.content  = content;
    result.format   = format;
    result.filepath = filepath;

    if ~isempty(filepath)
        try
            fid = fopen(filepath, 'w');
            fprintf(fid, '%s', content);
            fclose(fid);
        catch ME
            result.success = false;
            result.filepath = '';
        end
    end
end


function csv = exportCSV(data)
    csv = '';
    if isfield(data, 'equity') && isfield(data, 'trades')
        % Backtest result
        csv = 'Metric,Value\n';
        csv = [csv sprintf('Total Return,%.4f\n', data.totalReturn)];
        csv = [csv sprintf('Sharpe Ratio,%.4f\n', data.sharpeRatio)];
        csv = [csv sprintf('Max Drawdown,%.4f\n', data.maxDrawdown)];
        csv = [csv sprintf('Win Rate,%.4f\n', data.winRate)];
        csv = [csv sprintf('Num Trades,%d\n', data.numTrades)];
        csv = [csv '\nBar,Equity\n'];
        for i = 1:numel(data.equity)
            csv = [csv sprintf('%d,%.2f\n', i, data.equity(i))]; %#ok<AGROW>
        end
        if ~isempty(data.trades)
            csv = [csv '\nBar,Date,Side,Qty,Price,PnL\n'];
            for i = 1:numel(data.trades)
                t = data.trades(i);
                csv = [csv sprintf('%d,%s,%s,%d,%.2f,%.2f\n', ...
                    t.bar, t.date, t.side, t.qty, t.price, t.pnl)]; %#ok<AGROW>
            end
        end
    elseif isfield(data, 'metrics')
        % Tearsheet struct
        csv = 'Metric,Value\n';
        fnames = fieldnames(data.metrics);
        for i = 1:numel(fnames)
            csv = [csv sprintf('%s,%.4f\n', fnames{i}, data.metrics.(fnames{i}))]; %#ok<AGROW>
        end
    end
    csv = sprintf(csv);
end


function json = exportJSON(data)
    json = structToJSON(data, 0);
end


function s = structToJSON(val, depth)
    indent = repmat('  ', 1, depth);
    indent2 = repmat('  ', 1, depth+1);

    if isstruct(val) && numel(val) == 1
        fnames = fieldnames(val);
        s = '{\n';
        for i = 1:numel(fnames)
            s = [s indent2 '"' fnames{i} '": ' ...
                structToJSON(val.(fnames{i}), depth+1)]; %#ok<AGROW>
            if i < numel(fnames), s = [s ',']; end %#ok<AGROW>
            s = [s '\n']; %#ok<AGROW>
        end
        s = [s indent '}'];
    elseif isnumeric(val) && numel(val) == 1
        s = sprintf('%.6g', val);
    elseif isnumeric(val)
        s = ['[' strjoin(arrayfun(@(x) sprintf('%.6g', x), val, 'UniformOutput', false), ', ') ']'];
    elseif ischar(val)
        s = ['"' strrep(val, '"', '\"') '"'];
    elseif iscell(val)
        s = '[';
        for i = 1:numel(val)
            s = [s structToJSON(val{i}, depth+1)]; %#ok<AGROW>
            if i < numel(val), s = [s ', ']; end %#ok<AGROW>
        end
        s = [s ']'];
    elseif islogical(val)
        if val, s = 'true'; else, s = 'false'; end
    elseif isstruct(val) && numel(val) > 1
        s = '[]';  % skip struct arrays for simplicity
    else
        s = '"unknown"';
    end
    s = sprintf(s);
end
