function result = ui_equityCurve(action, varargin)
% UI_EQUITYCURVE Track and manage equity curve data over time
%
% Description:
%   Maintains a time series of portfolio values for plotting.
%   Supports adding snapshots, computing drawdown and returns.
%
% Inputs:
%   action   - char, one of: 'create', 'addSnapshot', 'getDrawdown', 'getReturns'
%   varargin - action-specific arguments
%
%   'create':
%     arg1 - double, initial portfolio value (default 1000000)
%   'addSnapshot':
%     arg1 - equityCurve struct
%     arg2 - double, current portfolio value
%   'getDrawdown':
%     arg1 - equityCurve struct
%   'getReturns':
%     arg1 - equityCurve struct
%
% Outputs:
%   result - equityCurve struct or numeric data
%
% Example:
%   ec = ui_equityCurve('create', 1000000);
%   ec = ui_equityCurve('addSnapshot', ec, 1005000);

    switch lower(action)
        case 'create'
            initVal = 1000000;
            if nargin >= 2, initVal = varargin{1}; end

            result.values     = initVal;
            result.timestamps = {datestr(now, 'yyyy-mm-dd HH:MM:SS')};
            result.initialValue = initVal;
            result.peakValue    = initVal;
            result.maxDrawdown  = 0;

        case 'addsnapshot'
            ec  = varargin{1};
            val = varargin{2};

            ec.values(end+1)     = val;
            ec.timestamps{end+1} = datestr(now, 'yyyy-mm-dd HH:MM:SS');

            if val > ec.peakValue
                ec.peakValue = val;
            end

            dd = (ec.peakValue - val) / ec.peakValue;
            if dd > ec.maxDrawdown
                ec.maxDrawdown = dd;
            end
            result = ec;

        case 'getdrawdown'
            ec = varargin{1};
            vals = ec.values;
            peak = vals(1);
            dd = zeros(size(vals));
            for i = 1:numel(vals)
                if vals(i) > peak
                    peak = vals(i);
                end
                dd(i) = (peak - vals(i)) / peak;
            end
            result = dd;

        case 'getreturns'
            ec = varargin{1};
            vals = ec.values;
            if numel(vals) < 2
                result = [];
                return;
            end
            result = diff(vals) ./ vals(1:end-1);

        otherwise
            error('ui_equityCurve:unknownAction', 'Unknown action: %s', action);
    end
end
