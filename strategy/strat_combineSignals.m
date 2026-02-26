function recommendation = strat_combineSignals(signals, weights)
% STRAT_COMBINESIGNALS Combine multiple signals into one recommendation
%
% Description:
%   Computes a weighted score from an array of signal structs.
%   Each signal's contribution = weight * strength * directionSign.
%   directionSign: buy=+1, sell=-1, neutral=0.
%   Final score > 0 = buy, < 0 = sell, == 0 = neutral.
%
% Inputs:
%   signals - 1xN struct array of standardized signals
%   weights - 1xN numeric array of normalized weights
%
% Outputs:
%   recommendation - struct with: direction, score, avgConfidence,
%                    numSignals, numBuy, numSell, numNeutral, details
%
% Example:
%   rec = strat_combineSignals([s1, s2, s3], [0.5, 0.3, 0.2]);

    n = numel(signals);
    score = 0;
    totalConf = 0;
    numBuy = 0; numSell = 0; numNeutral = 0;

    for i = 1:n
        switch signals(i).direction
            case 'buy'
                dirSign = 1;
                numBuy = numBuy + 1;
            case 'sell'
                dirSign = -1;
                numSell = numSell + 1;
            otherwise
                dirSign = 0;
                numNeutral = numNeutral + 1;
        end
        score = score + weights(i) * signals(i).strength * dirSign;
        totalConf = totalConf + signals(i).confidence;
    end

    recommendation.score         = score;
    recommendation.avgConfidence = totalConf / n;
    recommendation.numSignals    = n;
    recommendation.numBuy        = numBuy;
    recommendation.numSell       = numSell;
    recommendation.numNeutral    = numNeutral;

    if score > 0
        recommendation.direction = 'buy';
    elseif score < 0
        recommendation.direction = 'sell';
    else
        recommendation.direction = 'neutral';
    end

    recommendation.strength = min(1.0, abs(score));
end
