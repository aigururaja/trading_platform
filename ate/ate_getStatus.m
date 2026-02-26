function status = ate_getStatus(engine)
% ATE_GETSTATUS Get a summary of the ATE engine status
%
% Description:
%   Returns a summary struct with engine state, strategy count,
%   trade counts, and bar count.
%
% Inputs:
%   engine - struct, ATE instance
%
% Outputs:
%   status - struct with: name, state, numStrategies, numTrades,
%            barCount, lastUpdated
%
% Example:
%   s = ate_getStatus(engine);

    status.name          = engine.name;
    status.state         = engine.state;
    status.numStrategies = numel(engine.strategies);
    status.numTrades     = numel(engine.tradeLog);
    status.barCount      = engine.barCount;

    % Count by direction
    numBuy = 0; numSell = 0;
    for i = 1:numel(engine.tradeLog)
        if strcmp(engine.tradeLog{i}.direction, 'buy')
            numBuy = numBuy + 1;
        elseif strcmp(engine.tradeLog{i}.direction, 'sell')
            numSell = numSell + 1;
        end
    end
    status.numBuyTrades  = numBuy;
    status.numSellTrades = numSell;
    status.lastUpdated   = datestr(now, 'yyyy-mm-dd HH:MM:SS');
end
