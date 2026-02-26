function portfolio = psim_portfolio(portfolio, fill)
% PSIM_PORTFOLIO Update paper portfolio with a fill
%
% Description:
%   Applies a fill to the portfolio, updating positions and cash.
%   If portfolio is empty, initializes with default cash.
%
% Inputs:
%   portfolio - struct with fields:
%     .cash      - double, available cash
%     .positions - struct array with .symbol, .qty, .avgCost
%     .history   - cell array of fill records
%   fill      - struct from psim_fill (must have .filled == true)
%
% Outputs:
%   portfolio - updated portfolio struct
%
% Example:
%   port = psim_portfolio([], fill);  % initialize + apply first fill

    % Initialize portfolio if empty
    if isempty(portfolio) || ~isstruct(portfolio) || ~isfield(portfolio, 'cash')
        portfolio = struct();
        portfolio.cash = 1000000;  % $1M paper cash
        portfolio.positions = struct('symbol', {}, 'qty', {}, 'avgCost', {});
        portfolio.history = {};
    end

    if ~fill.filled
        return;  % nothing to do
    end

    % Find existing position
    posIdx = 0;
    for i = 1:length(portfolio.positions)
        if strcmp(portfolio.positions(i).symbol, fill.symbol)
            posIdx = i;
            break;
        end
    end

    if strcmpi(fill.side, 'buy')
        % Deduct cash
        portfolio.cash = portfolio.cash - fill.fillValue;

        if posIdx > 0
            % Update existing position (average cost)
            oldQty  = portfolio.positions(posIdx).qty;
            oldCost = portfolio.positions(posIdx).avgCost;
            newQty  = oldQty + fill.qty;
            newCost = (oldQty * oldCost + fill.qty * fill.fillPrice) / newQty;
            portfolio.positions(posIdx).qty     = newQty;
            portfolio.positions(posIdx).avgCost = newCost;
        else
            % Add new position
            newPos = struct('symbol', fill.symbol, 'qty', fill.qty, ...
                'avgCost', fill.fillPrice);
            if isempty(portfolio.positions)
                portfolio.positions = newPos;
            else
                portfolio.positions(end + 1) = newPos;
            end
        end

    elseif strcmpi(fill.side, 'sell')
        % Add cash
        portfolio.cash = portfolio.cash + fill.fillValue;

        if posIdx > 0
            portfolio.positions(posIdx).qty = portfolio.positions(posIdx).qty - fill.qty;
            % Remove position if qty reaches 0
            if portfolio.positions(posIdx).qty <= 0
                portfolio.positions(posIdx) = [];
            end
        end
    end

    % Record in history
    portfolio.history{end + 1} = fill;
end
