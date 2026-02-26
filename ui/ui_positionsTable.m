function result = ui_positionsTable(action, varargin)
% UI_POSITIONSTABLE Manage positions table data for dashboard display
%
% Description:
%   Creates and updates a positions table from portfolio data.
%   Formats position data into display-ready rows with P&L.
%
% Inputs:
%   action   - char, one of: 'create', 'update', 'getRow', 'sort'
%   varargin - action-specific arguments
%
%   'create':
%     (no args) creates empty table struct
%   'update':
%     arg1 - posTable struct
%     arg2 - struct, portfolio from psim_portfolio
%     arg3 - struct, current prices (symbol fields -> prices)
%   'getRow':
%     arg1 - posTable struct
%     arg2 - char, symbol
%   'sort':
%     arg1 - posTable struct
%     arg2 - char, field to sort by (symbol, qty, pnl, value)
%
% Outputs:
%   result - posTable struct with .rows (struct array), .summary
%
% Example:
%   pt = ui_positionsTable('create');
%   pt = ui_positionsTable('update', pt, portfolio, prices);

    switch lower(action)
        case 'create'
            result.rows    = struct('symbol', {}, 'qty', {}, 'avgCost', {}, ...
                'currentPrice', {}, 'marketValue', {}, 'pnl', {}, 'pnlPct', {});
            result.summary = struct('totalValue', 0, 'totalPnl', 0, ...
                'cash', 0, 'numPositions', 0);
            result.lastUpdated = '';

        case 'update'
            pt        = varargin{1};
            portfolio = varargin{2};
            prices    = varargin{3};

            pnlData = psim_pnl(portfolio, prices);

            pt.rows = struct('symbol', {}, 'qty', {}, 'avgCost', {}, ...
                'currentPrice', {}, 'marketValue', {}, 'pnl', {}, 'pnlPct', {});

            for i = 1:numel(pnlData.positions)
                pos = pnlData.positions(i);
                pnlPct = 0;
                if pos.avgCost > 0
                    pnlPct = ((pos.currentPrice - pos.avgCost) / pos.avgCost) * 100;
                end
                row = struct('symbol', pos.symbol, 'qty', pos.qty, ...
                    'avgCost', pos.avgCost, 'currentPrice', pos.currentPrice, ...
                    'marketValue', pos.marketValue, 'pnl', pos.unrealizedPnl, ...
                    'pnlPct', pnlPct);
                if isempty(pt.rows)
                    pt.rows = row;
                else
                    pt.rows(end+1) = row;
                end
            end

            pt.summary.totalValue    = pnlData.portfolioValue;
            pt.summary.totalPnl      = pnlData.unrealized;
            pt.summary.cash          = pnlData.cash;
            pt.summary.numPositions  = numel(pnlData.positions);
            pt.lastUpdated = datestr(now, 'yyyy-mm-dd HH:MM:SS');
            result = pt;

        case 'getrow'
            pt     = varargin{1};
            symbol = varargin{2};
            result = [];
            for i = 1:numel(pt.rows)
                if strcmp(pt.rows(i).symbol, symbol)
                    result = pt.rows(i);
                    return;
                end
            end

        case 'sort'
            pt    = varargin{1};
            field = varargin{2};

            if isempty(pt.rows)
                result = pt;
                return;
            end

            switch field
                case 'symbol'
                    [~, idx] = sort({pt.rows.symbol});
                case 'qty'
                    [~, idx] = sort([pt.rows.qty], 'descend');
                case 'pnl'
                    [~, idx] = sort([pt.rows.pnl], 'descend');
                case 'value'
                    [~, idx] = sort([pt.rows.marketValue], 'descend');
                otherwise
                    idx = 1:numel(pt.rows);
            end
            pt.rows = pt.rows(idx);
            result = pt;

        otherwise
            error('ui_positionsTable:unknownAction', 'Unknown action: %s', action);
    end
end
