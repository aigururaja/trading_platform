function test_S06_stat_fundamental_signals()
% TEST_S06_STAT_FUNDAMENTAL_SIGNALS Sprint S06 test: Statistical & Fundamental Signals
%
% 15 sub-tests: 6 statistical signal modules, 5 fundamental signal modules,
% 2 struct validation tests, 1 sf_dispatch routing, 1 sell-direction coverage.
% All tests use synthetic fixture data.

    fprintf('=== SPRINT S06 TEST: Statistical & Fundamental Signals ===\n');
    fprintf('Sprint: S06\n');
    fprintf('File: tests/test_S06_stat_fundamental_signals.m\n');
    fprintf('Date: %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

    p = 0; f = 0;

    % ---- [T01] stat_momentum - bullish momentum ----
    try
        prev.sma20 = 150;
        cur.sma20 = 154;  % +2.67% ROC > 1%
        s = stat_momentum(cur, prev, 'AAPL');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.6
            [p, f] = pr('T01', 'stat_momentum - bullish momentum (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T01', 'stat_momentum - bullish momentum (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T01', 'stat_momentum - bullish momentum (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T02] stat_momentum - bearish momentum ----
    try
        prev2.sma20 = 150;
        cur2.sma20 = 146;  % -2.67% ROC < -1%
        s = stat_momentum(cur2, prev2, 'AAPL');
        if strcmp(s.direction, 'sell') && s.strength > 0 && s.confidence == 0.6
            [p, f] = pr('T02', 'stat_momentum - bearish momentum (sell)', 'PASS', '', p, f);
        else
            [p, f] = pr('T02', 'stat_momentum - bearish momentum (sell)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T02', 'stat_momentum - bearish momentum (sell)', 'FAIL', ME.message, p, f);
    end

    % ---- [T03] stat_mean_reversion - oversold revert (buy) ----
    try
        ind3.sma20 = 143;  % price 5% below mean
        ind3.sma50 = 150;
        s = stat_mean_reversion(ind3, [], 'AAPL');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.6
            [p, f] = pr('T03', 'stat_mean_reversion - oversold (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T03', 'stat_mean_reversion - oversold (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T03', 'stat_mean_reversion - oversold (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T04] stat_zscore - extreme low z-score (buy) ----
    try
        ind4.sma20 = 130;  % price
        ind4.sma50 = 150;  % mean
        ind4.stdDev = 8;   % z = (130-150)/8 = -2.5
        s = stat_zscore(ind4, [], 'AAPL');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.65
            [p, f] = pr('T04', 'stat_zscore - extreme low z-score (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T04', 'stat_zscore - extreme low z-score (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f z=%.2f', s.direction, s.strength, s.details.zscore), p, f);
        end
    catch ME
        [p, f] = pr('T04', 'stat_zscore - extreme low z-score (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T05] stat_beta - high beta bull market (buy) ----
    try
        ind5.beta = 1.8;
        ind5.marketReturn = 0.02;
        s = stat_beta(ind5, [], 'TSLA');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.55
            [p, f] = pr('T05', 'stat_beta - high beta bull market (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T05', 'stat_beta - high beta bull market (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T05', 'stat_beta - high beta bull market (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T06] stat_correlation - correlated + rising benchmark (buy) ----
    try
        ind6.correlation = 0.9;
        ind6.benchmarkReturn = 0.03;
        s = stat_correlation(ind6, [], 'AAPL');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.55
            [p, f] = pr('T06', 'stat_correlation - high corr + rising benchmark (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T06', 'stat_correlation - high corr + rising benchmark (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T06', 'stat_correlation - high corr + rising benchmark (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T07] stat_volatility - low vol environment (buy) ----
    try
        ind7.currentVol = 0.10;
        ind7.avgVol = 0.20;  % ratio = 0.5 < 0.7
        s = stat_volatility(ind7, [], 'AAPL');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.55
            [p, f] = pr('T07', 'stat_volatility - low vol environment (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T07', 'stat_volatility - low vol environment (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f ratio=%.2f', s.direction, s.strength, s.details.volRatio), p, f);
        end
    catch ME
        [p, f] = pr('T07', 'stat_volatility - low vol environment (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T08] fund_pe_ratio - undervalued (buy) ----
    try
        fund8.peRatio = 10;
        fund8.sectorPE = 22;  % rel = 10/22 = 0.45 < 0.7
        s = fund_pe_ratio(fund8, [], 'AAPL');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.6
            [p, f] = pr('T08', 'fund_pe_ratio - undervalued PE (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T08', 'fund_pe_ratio - undervalued PE (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T08', 'fund_pe_ratio - undervalued PE (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T09] fund_earnings - positive EPS growth (buy) ----
    try
        fund9.epsGrowth = 25;  % 25% > 10%
        s = fund_earnings(fund9, [], 'MSFT');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.65
            [p, f] = pr('T09', 'fund_earnings - positive EPS growth (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T09', 'fund_earnings - positive EPS growth (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T09', 'fund_earnings - positive EPS growth (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T10] fund_dividend - high yield (buy) ----
    try
        fund10.divYield = 5.0;  % 5% > 4%
        fund10.divGrowth = 3.0;
        s = fund_dividend(fund10, [], 'JNJ');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.6
            [p, f] = pr('T10', 'fund_dividend - high yield (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T10', 'fund_dividend - high yield (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T10', 'fund_dividend - high yield (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T11] fund_book_value - undervalued PB (buy) ----
    try
        fund11.pbRatio = 0.7;  % < 1.0
        s = fund_book_value(fund11, [], 'BAC');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.6
            [p, f] = pr('T11', 'fund_book_value - undervalued PB (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T11', 'fund_book_value - undervalued PB (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T11', 'fund_book_value - undervalued PB (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T12] fund_revenue_growth - strong growth (buy) ----
    try
        fund12.revenueGrowth = 25;  % 25% > 15%
        s = fund_revenue_growth(fund12, [], 'NVDA');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.6
            [p, f] = pr('T12', 'fund_revenue_growth - strong growth (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T12', 'fund_revenue_growth - strong growth (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T12', 'fund_revenue_growth - strong growth (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T13] stat signal struct - all required fields ----
    try
        ind13.sma20 = 150; ind13.sma50 = 150; ind13.stdDev = 5;
        s = stat_zscore(ind13, [], 'TEST');  % z=0, should be neutral
        reqFields = {'name','symbol','direction','strength','confidence','timestamp','details'};
        allPresent = true;
        for i = 1:numel(reqFields)
            if ~isfield(s, reqFields{i}), allPresent = false; break; end
        end
        if allPresent && strcmp(s.name, 'stat_zscore') && strcmp(s.symbol, 'TEST') && ...
                strcmp(s.direction, 'neutral') && s.strength == 0 && ischar(s.timestamp)
            [p, f] = pr('T13', 'stat signal struct - all required fields', 'PASS', '', p, f);
        else
            [p, f] = pr('T13', 'stat signal struct - all required fields', 'FAIL', ...
                'Missing fields or wrong defaults', p, f);
        end
    catch ME
        [p, f] = pr('T13', 'stat signal struct - all required fields', 'FAIL', ME.message, p, f);
    end

    % ---- [T14] fund signal struct - all required fields ----
    try
        fund14.epsGrowth = 5;  % between -10 and 10 = neutral
        s = fund_earnings(fund14, [], 'TEST');
        reqFields = {'name','symbol','direction','strength','confidence','timestamp','details'};
        allPresent = true;
        for i = 1:numel(reqFields)
            if ~isfield(s, reqFields{i}), allPresent = false; break; end
        end
        if allPresent && strcmp(s.name, 'fund_earnings') && strcmp(s.symbol, 'TEST') && ...
                strcmp(s.direction, 'neutral') && s.strength == 0 && ischar(s.timestamp)
            [p, f] = pr('T14', 'fund signal struct - all required fields', 'PASS', '', p, f);
        else
            [p, f] = pr('T14', 'fund signal struct - all required fields', 'FAIL', ...
                'Missing fields or wrong defaults', p, f);
        end
    catch ME
        [p, f] = pr('T14', 'fund signal struct - all required fields', 'FAIL', ME.message, p, f);
    end

    % ---- [T15] sf_dispatch - routes stat/fund signals correctly ----
    try
        % Test stat dispatch
        d15a.sma20 = 154; d15b.sma20 = 150;
        s1 = sf_dispatch('stat_momentum', d15a, d15b, 'GOOG');
        ok1 = strcmp(s1.name, 'stat_momentum') && strcmp(s1.direction, 'buy');

        % Test fund dispatch
        d15c.epsGrowth = 25;
        s2 = sf_dispatch('fund_earnings', d15c, [], 'GOOG');
        ok2 = strcmp(s2.name, 'fund_earnings') && strcmp(s2.direction, 'buy');

        % Test unknown signal still errors
        errOk = false;
        try
            sf_dispatch('stat_nonexistent', d15a, [], 'GOOG');
        catch dispME
            if contains(dispME.identifier, 'unknownSignal')
                errOk = true;
            end
        end

        if ok1 && ok2 && errOk
            [p, f] = pr('T15', 'sf_dispatch - routes stat/fund correctly', 'PASS', '', p, f);
        else
            [p, f] = pr('T15', 'sf_dispatch - routes stat/fund correctly', 'FAIL', ...
                sprintf('stat=%d fund=%d err=%d', ok1, ok2, errOk), p, f);
        end
    catch ME
        [p, f] = pr('T15', 'sf_dispatch - routes stat/fund correctly', 'FAIL', ME.message, p, f);
    end

    % ---- Summary ----
    fprintf('\n=== RESULTS: %d PASS, %d FAIL ===\n', p, f);
    if f == 0
        fprintf('=== SPRINT S06: COMPLETE ===\n');
    else
        fprintf('=== SPRINT S06: INCOMPLETE - fix failures then re-run ===\n');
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
