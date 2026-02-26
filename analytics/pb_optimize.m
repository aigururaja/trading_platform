function result = pb_optimize(strategy, bars, paramGrid)
% PB_OPTIMIZE Optimize strategy parameters over a grid (heatmap data)
%
% Description:
%   Runs backtest for each combination of two parameters, producing
%   a performance heatmap. Returns the grid results and best params.
%
% Inputs:
%   strategy  - struct from strat_createStrategy
%   bars      - struct with OHLCV data
%   paramGrid - struct with:
%     .param1Name  - char, first parameter name
%     .param1Vals  - double array, values to test
%     .param2Name  - char, second parameter name
%     .param2Vals  - double array, values to test
%     .metric      - char, optimization target ('totalReturn', 'sharpeRatio', 'winRate')
%
% Outputs:
%   result - struct with:
%     .heatmap   - matrix (n1 x n2) of metric values
%     .param1Vals, .param2Vals - tested values
%     .bestParams - struct with best parameter combination
%     .bestMetric - double, best metric value
%     .metric     - char, which metric was optimized
%
% Example:
%   grid.param1Name = 'qty'; grid.param1Vals = [50 100 200];
%   grid.param2Name = 'commission'; grid.param2Vals = [0 5 10];
%   grid.metric = 'totalReturn';
%   result = pb_optimize(strategy, bars, grid);

    n1 = numel(paramGrid.param1Vals);
    n2 = numel(paramGrid.param2Vals);
    heatmap = zeros(n1, n2);

    bestMetric = -inf;
    bestI = 1; bestJ = 1;

    for i = 1:n1
        for j = 1:n2
            opts = struct();
            opts.(paramGrid.param1Name) = paramGrid.param1Vals(i);
            opts.(paramGrid.param2Name) = paramGrid.param2Vals(j);

            bt = pb_backtest(strategy, bars, opts);
            val = bt.(paramGrid.metric);
            heatmap(i, j) = val;

            if val > bestMetric
                bestMetric = val;
                bestI = i; bestJ = j;
            end
        end
    end

    result.heatmap    = heatmap;
    result.param1Vals = paramGrid.param1Vals;
    result.param2Vals = paramGrid.param2Vals;
    result.param1Name = paramGrid.param1Name;
    result.param2Name = paramGrid.param2Name;
    result.metric     = paramGrid.metric;
    result.bestMetric = bestMetric;
    result.bestParams = struct( ...
        paramGrid.param1Name, paramGrid.param1Vals(bestI), ...
        paramGrid.param2Name, paramGrid.param2Vals(bestJ));
end
