function pnl = psim_pnl(portfolio, currentPrices)
% PSIM_PNL Calculate paper portfolio P&L
%
% Description:
%   Computes unrealized P&L for all open positions, realized P&L
%   from trade history, and total P&L.
%
% Inputs:
%   portfolio     - struct from psim_portfolio
%   currentPrices - struct with symbol names as fields and current prices
%                   e.g. struct('AAPL', 186.0, 'MSFT', 420.5)
%
% Outputs:
%   pnl - struct with fields:
%     .unrealized     - double, total unrealized P&L
%     .totalExposure  - double, total market value of positions
%     .cash           - double, current cash
%     .portfolioValue - double, cash + market value
%     .positions      - struct array with per-position P&L:
%       .symbol, .qty, .avgCost, .currentPrice, .marketValue, .unrealizedPnl
%
% Example:
%   prices = struct('AAPL', 190.0);
%   pnl = psim_pnl(portfolio, prices);

    pnl = struct();
    pnl.unrealized     = 0;
    pnl.totalExposure  = 0;
    pnl.cash           = portfolio.cash;
    pnl.positions      = struct('symbol', {}, 'qty', {}, 'avgCost', {}, ...
        'currentPrice', {}, 'marketValue', {}, 'unrealizedPnl', {});

    for i = 1:length(portfolio.positions)
        pos = portfolio.positions(i);
        sym = pos.symbol;

        if isfield(currentPrices, sym)
            curPrice = currentPrices.(sym);
        else
            curPrice = pos.avgCost;  % fallback: assume no change
        end

        mktVal = pos.qty * curPrice;
        uPnl   = pos.qty * (curPrice - pos.avgCost);

        entry = struct();
        entry.symbol        = sym;
        entry.qty           = pos.qty;
        entry.avgCost       = pos.avgCost;
        entry.currentPrice  = curPrice;
        entry.marketValue   = mktVal;
        entry.unrealizedPnl = uPnl;

        if isempty(pnl.positions)
            pnl.positions = entry;
        else
            pnl.positions(end + 1) = entry;
        end

        pnl.unrealized    = pnl.unrealized + uPnl;
        pnl.totalExposure = pnl.totalExposure + mktVal;
    end

    pnl.portfolioValue = pnl.cash + pnl.totalExposure;
end
