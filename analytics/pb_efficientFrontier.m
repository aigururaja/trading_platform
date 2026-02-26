function result = pb_efficientFrontier(returns, options)
% PB_EFFICIENTFRONTIER Compute efficient frontier from asset returns
%
% Description:
%   Computes the mean-variance efficient frontier from a matrix of
%   asset returns. Generates portfolios along the frontier by varying
%   target return. Pure MATLAB (no toolboxes).
%
% Inputs:
%   returns - matrix (T x N), T time periods, N assets
%   options - struct (optional) with:
%     .nPoints    - double, number of frontier points (default 20)
%     .riskFree   - double, risk-free rate (default 0.02)
%     .assetNames - cell array of asset names
%
% Outputs:
%   result - struct with:
%     .risks      - double array, portfolio std devs
%     .returns    - double array, portfolio expected returns
%     .weights    - matrix (nPoints x N), portfolio weights
%     .sharpeRatios - double array, Sharpe ratios
%     .bestSharpe - struct with best Sharpe portfolio
%
% Example:
%   rets = randn(252, 3) * 0.01 + 0.0003;
%   result = pb_efficientFrontier(rets);

    if nargin < 2, options = struct(); end
    if ~isfield(options, 'nPoints'),    options.nPoints = 20; end
    if ~isfield(options, 'riskFree'),   options.riskFree = 0.02; end
    if ~isfield(options, 'assetNames'), options.assetNames = {}; end

    [~, nAssets] = size(returns);

    % Compute annualized mean returns and covariance
    mu = mean(returns)' * 252;
    covMat = cov(returns) * 252;

    % Generate target returns along range
    minRet = min(mu);
    maxRet = max(mu);
    targetRets = linspace(minRet, maxRet, options.nPoints);

    risks   = zeros(1, options.nPoints);
    rets    = zeros(1, options.nPoints);
    weights = zeros(options.nPoints, nAssets);
    sharpes = zeros(1, options.nPoints);

    for i = 1:options.nPoints
        w = solveMinVariance(mu, covMat, targetRets(i), nAssets);
        portRet = w' * mu;
        portVar = w' * covMat * w;
        portStd = sqrt(max(portVar, 0));

        weights(i, :) = w';
        rets(i)   = portRet;
        risks(i)  = portStd;

        if portStd > 0
            sharpes(i) = (portRet - options.riskFree) / portStd;
        end
    end

    [bestSharpeVal, bestIdx] = max(sharpes);

    result.risks        = risks;
    result.returns      = rets;
    result.weights      = weights;
    result.sharpeRatios = sharpes;
    result.nAssets      = nAssets;
    result.assetNames   = options.assetNames;
    result.bestSharpe   = struct( ...
        'risk', risks(bestIdx), ...
        'return', rets(bestIdx), ...
        'sharpe', bestSharpeVal, ...
        'weights', weights(bestIdx, :));
end


function w = solveMinVariance(mu, covMat, targetRet, n)
% Simple analytical min-variance with target return (long-only approx)
% Uses the analytical two-fund theorem solution, then clamps to [0,1]

    ones_n = ones(n, 1);

    % Inverse covariance
    invCov = inv(covMat + eye(n) * 1e-8);  % regularize

    A = ones_n' * invCov * mu;
    B = mu' * invCov * mu;
    C = ones_n' * invCov * ones_n;
    D = B * C - A^2;

    if abs(D) < 1e-12
        w = ones_n / n;  % equal weight fallback
    else
        lambda = (C * targetRet - A) / D;
        gamma  = (B - A * targetRet) / D;
        w = invCov * (lambda * mu + gamma * ones_n);
    end

    % Clamp negative weights to zero (long-only) and renormalize
    w = max(w, 0);
    s = sum(w);
    if s > 0
        w = w / s;
    else
        w = ones_n / n;
    end
end
