function test_S07_ml_macro_signals()
% TEST_S07_ML_MACRO_SIGNALS Sprint S07 test: ML & Macro Signal Modules
%
% 12 sub-tests: 5 ML signal modules, 4 macro signal modules,
% 1 struct validation, 1 sell-direction coverage, 1 sf_dispatch routing.
% All tests use synthetic fixture data.

    fprintf('=== SPRINT S07 TEST: ML & Macro Signals ===\n');
    fprintf('Sprint: S07\n');
    fprintf('File: tests/test_S07_ml_macro_signals.m\n');
    fprintf('Date: %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

    p = 0; f = 0;

    % ---- [T01] ml_trend_classifier - high uptrend probability (buy) ----
    try
        ind1.mlTrendProb = 0.82;
        s = ml_trend_classifier(ind1, [], 'AAPL');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence > 0.5
            [p, f] = pr('T01', 'ml_trend_classifier - uptrend prob (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T01', 'ml_trend_classifier - uptrend prob (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T01', 'ml_trend_classifier - uptrend prob (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T02] ml_volatility_regime - low vol regime (buy) ----
    try
        ind2.mlVolRegime = 1;
        ind2.mlVolRegimeConf = 0.85;
        s = ml_volatility_regime(ind2, [], 'AAPL');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence > 0.5
            [p, f] = pr('T02', 'ml_volatility_regime - low vol regime (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T02', 'ml_volatility_regime - low vol regime (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T02', 'ml_volatility_regime - low vol regime (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T03] ml_mean_reversion_prob - high reversion + below mean (buy) ----
    try
        ind3.mlReversionProb = 0.85;
        ind3.priceDeviation = -4.0;
        s = ml_mean_reversion_prob(ind3, [], 'AAPL');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence > 0.5
            [p, f] = pr('T03', 'ml_mean_reversion_prob - below mean revert (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T03', 'ml_mean_reversion_prob - below mean revert (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T03', 'ml_mean_reversion_prob - below mean revert (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T04] ml_sentiment - bullish sentiment (buy) ----
    try
        ind4.mlSentiment = 0.65;
        s = ml_sentiment(ind4, [], 'TSLA');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.55
            [p, f] = pr('T04', 'ml_sentiment - bullish sentiment (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T04', 'ml_sentiment - bullish sentiment (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T04', 'ml_sentiment - bullish sentiment (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T05] ml_anomaly_detector - high anomaly score (sell) ----
    try
        ind5.mlAnomalyScore = 0.9;
        s = ml_anomaly_detector(ind5, [], 'AAPL');
        if strcmp(s.direction, 'sell') && s.strength > 0 && s.confidence == 0.6
            [p, f] = pr('T05', 'ml_anomaly_detector - high anomaly (sell)', 'PASS', '', p, f);
        else
            [p, f] = pr('T05', 'ml_anomaly_detector - high anomaly (sell)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T05', 'ml_anomaly_detector - high anomaly (sell)', 'FAIL', ME.message, p, f);
    end

    % ---- [T06] macro_interest_rate - falling rates (buy) ----
    try
        ind6.rateChange = -0.5;
        s = macro_interest_rate(ind6, [], 'SPY');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.55
            [p, f] = pr('T06', 'macro_interest_rate - falling rates (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T06', 'macro_interest_rate - falling rates (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T06', 'macro_interest_rate - falling rates (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T07] macro_inflation - low inflation (buy) ----
    try
        ind7.cpiYoY = 1.5;
        s = macro_inflation(ind7, [], 'QQQ');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.55
            [p, f] = pr('T07', 'macro_inflation - low inflation (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T07', 'macro_inflation - low inflation (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T07', 'macro_inflation - low inflation (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T08] macro_gdp_growth - strong growth (buy) ----
    try
        ind8.gdpGrowth = 4.2;
        s = macro_gdp_growth(ind8, [], 'SPY');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.6
            [p, f] = pr('T08', 'macro_gdp_growth - strong GDP (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T08', 'macro_gdp_growth - strong GDP (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T08', 'macro_gdp_growth - strong GDP (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T09] macro_unemployment - low unemployment (buy) ----
    try
        ind9.unemploymentRate = 3.5;
        s = macro_unemployment(ind9, [], 'DIA');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.55
            [p, f] = pr('T09', 'macro_unemployment - low unemployment (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T09', 'macro_unemployment - low unemployment (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T09', 'macro_unemployment - low unemployment (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T10] ml signal struct validation ----
    try
        ind10.mlTrendProb = 0.5;  % neutral zone
        s = ml_trend_classifier(ind10, [], 'TEST');
        reqFields = {'name','symbol','direction','strength','confidence','timestamp','details'};
        allPresent = true;
        for i = 1:numel(reqFields)
            if ~isfield(s, reqFields{i}), allPresent = false; break; end
        end
        if allPresent && strcmp(s.name, 'ml_trend_classifier') && strcmp(s.symbol, 'TEST') && ...
                strcmp(s.direction, 'neutral') && s.strength == 0 && ischar(s.timestamp)
            [p, f] = pr('T10', 'ml signal struct - all required fields', 'PASS', '', p, f);
        else
            [p, f] = pr('T10', 'ml signal struct - all required fields', 'FAIL', ...
                'Missing fields or wrong defaults', p, f);
        end
    catch ME
        [p, f] = pr('T10', 'ml signal struct - all required fields', 'FAIL', ME.message, p, f);
    end

    % ---- [T11] macro sell-direction coverage ----
    try
        % High inflation = sell
        ind11a.cpiYoY = 6.0;
        s1 = macro_inflation(ind11a, [], 'SPY');
        ok1 = strcmp(s1.direction, 'sell') && s1.strength > 0;

        % High unemployment = sell
        ind11b.unemploymentRate = 8.5;
        s2 = macro_unemployment(ind11b, [], 'SPY');
        ok2 = strcmp(s2.direction, 'sell') && s2.strength > 0;

        if ok1 && ok2
            [p, f] = pr('T11', 'macro signals - sell direction coverage', 'PASS', '', p, f);
        else
            [p, f] = pr('T11', 'macro signals - sell direction coverage', 'FAIL', ...
                sprintf('inflation=%d unemp=%d', ok1, ok2), p, f);
        end
    catch ME
        [p, f] = pr('T11', 'macro signals - sell direction coverage', 'FAIL', ME.message, p, f);
    end

    % ---- [T12] sf_dispatch - routes ml/macro signals correctly ----
    try
        % Test ML dispatch
        d12a.mlSentiment = 0.65;
        s1 = sf_dispatch('ml_sentiment', d12a, [], 'GOOG');
        ok1 = strcmp(s1.name, 'ml_sentiment') && strcmp(s1.direction, 'buy');

        % Test macro dispatch
        d12b.gdpGrowth = 4.2;
        s2 = sf_dispatch('macro_gdp_growth', d12b, [], 'SPY');
        ok2 = strcmp(s2.name, 'macro_gdp_growth') && strcmp(s2.direction, 'buy');

        % Test unknown signal still errors
        errOk = false;
        try
            sf_dispatch('ml_nonexistent', d12a, [], 'GOOG');
        catch dispME
            if contains(dispME.identifier, 'unknownSignal')
                errOk = true;
            end
        end

        if ok1 && ok2 && errOk
            [p, f] = pr('T12', 'sf_dispatch - routes ml/macro correctly', 'PASS', '', p, f);
        else
            [p, f] = pr('T12', 'sf_dispatch - routes ml/macro correctly', 'FAIL', ...
                sprintf('ml=%d macro=%d err=%d', ok1, ok2, errOk), p, f);
        end
    catch ME
        [p, f] = pr('T12', 'sf_dispatch - routes ml/macro correctly', 'FAIL', ME.message, p, f);
    end

    % ---- Summary ----
    fprintf('\n=== RESULTS: %d PASS, %d FAIL ===\n', p, f);
    if f == 0
        fprintf('=== SPRINT S07: COMPLETE ===\n');
    else
        fprintf('=== SPRINT S07: INCOMPLETE - fix failures then re-run ===\n');
    end
end


function [passCount, failCount] = pr(id, name, status, detail, passCount, failCount)
    dots = repmat('.', 1, max(1, 60 - length(name)));
    fprintf('[%s] %s %s %s\n', id, name, dots, status);
    if strcmp(status, 'FAIL') && ~isempty(detail)
        fprintf('       FAIL DETAIL: %s\n', detail);
        failCount = failCount + 1;
    elseif strcmp(status, 'PASS')
        passCount = passCount + 1;
    end
end
