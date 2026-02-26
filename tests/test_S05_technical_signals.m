function test_S05_technical_signals()
% TEST_S05_TECHNICAL_SIGNALS Sprint S05 test: Technical Signal Modules
%
% 12 sub-tests: 10 individual signal modules, signal struct validation,
% sf_dispatch dispatcher. All tests use synthetic fixture data.

    fprintf('=== SPRINT S05 TEST: Technical Signals ===\n');
    fprintf('Sprint: S05\n');
    fprintf('File: tests/test_S05_technical_signals.m\n');
    fprintf('Date: %s\n\n', datestr(now, 'yyyy-mm-dd HH:MM:SS'));

    p = 0; f = 0;

    % ---- [T01] tech_sma_cross - golden cross ----
    try
        prev.sma20 = 148; prev.sma50 = 150;
        cur.sma20 = 152; cur.sma50 = 150;
        s = tech_sma_cross(cur, prev, 'AAPL');
        if strcmp(s.direction, 'buy') && strcmp(s.details.crossType, 'golden') && ...
                s.strength > 0 && s.confidence == 0.75
            [p, f] = pr('T01', 'tech_sma_cross - golden cross (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T01', 'tech_sma_cross - golden cross (buy)', 'FAIL', ...
                sprintf('dir=%s cross=%s', s.direction, s.details.crossType), p, f);
        end
    catch ME
        [p, f] = pr('T01', 'tech_sma_cross - golden cross (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T02] tech_sma_cross - death cross ----
    try
        prev.sma20 = 152; prev.sma50 = 150;
        cur.sma20 = 148; cur.sma50 = 150;
        s = tech_sma_cross(cur, prev, 'AAPL');
        if strcmp(s.direction, 'sell') && strcmp(s.details.crossType, 'death') && ...
                s.strength > 0 && s.confidence == 0.75
            [p, f] = pr('T02', 'tech_sma_cross - death cross (sell)', 'PASS', '', p, f);
        else
            [p, f] = pr('T02', 'tech_sma_cross - death cross (sell)', 'FAIL', ...
                sprintf('dir=%s cross=%s', s.direction, s.details.crossType), p, f);
        end
    catch ME
        [p, f] = pr('T02', 'tech_sma_cross - death cross (sell)', 'FAIL', ME.message, p, f);
    end

    % ---- [T03] tech_rsi - oversold buy ----
    try
        ind.rsi14 = 22;
        s = tech_rsi(ind, [], 'AAPL');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.7
            [p, f] = pr('T03', 'tech_rsi - oversold (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T03', 'tech_rsi - oversold (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T03', 'tech_rsi - oversold (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T04] tech_macd - histogram bullish crossover ----
    try
        prev2.macd_hist = -0.05;
        cur2.macd_hist = 0.10;
        s = tech_macd(cur2, prev2, 'AAPL');
        if strcmp(s.direction, 'buy') && strcmp(s.details.crossType, 'bullish') && ...
                s.strength > 0 && s.confidence == 0.7
            [p, f] = pr('T04', 'tech_macd - histogram bullish crossover (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T04', 'tech_macd - histogram bullish crossover (buy)', 'FAIL', ...
                sprintf('dir=%s cross=%s', s.direction, s.details.crossType), p, f);
        end
    catch ME
        [p, f] = pr('T04', 'tech_macd - histogram bullish crossover (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T05] tech_bollinger - below lower band (buy) ----
    try
        ind5.bb_upper = 160; ind5.bb_lower = 140; ind5.bb_middle = 150;
        ind5.sma20 = 138;
        s = tech_bollinger(ind5, [], 'AAPL');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.65
            [p, f] = pr('T05', 'tech_bollinger - below lower band (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T05', 'tech_bollinger - below lower band (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T05', 'tech_bollinger - below lower band (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T06] tech_stochastic - bullish crossover in oversold zone ----
    try
        prev6.stoch_k = 12; prev6.stoch_d = 15;
        cur6.stoch_k = 16; cur6.stoch_d = 15;
        s = tech_stochastic(cur6, prev6, 'AAPL');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.65
            [p, f] = pr('T06', 'tech_stochastic - oversold crossover (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T06', 'tech_stochastic - oversold crossover (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T06', 'tech_stochastic - oversold crossover (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T07] tech_adx - strong trend with MACD ----
    try
        ind7.adx14 = 35; ind7.macd = 0.5;
        s = tech_adx(ind7, [], 'AAPL');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.6
            [p, f] = pr('T07', 'tech_adx - strong trend + MACD positive (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T07', 'tech_adx - strong trend + MACD positive (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T07', 'tech_adx - strong trend + MACD positive (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T08] tech_obv - rising OBV with rising price ----
    try
        prev8.obv = 1000000; prev8.sma20 = 150;
        cur8.obv = 1050000; cur8.sma20 = 155;
        s = tech_obv(cur8, prev8, 'AAPL');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.6
            [p, f] = pr('T08', 'tech_obv - rising OBV + rising price (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T08', 'tech_obv - rising OBV + rising price (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T08', 'tech_obv - rising OBV + rising price (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T09] tech_mfi - oversold buy ----
    try
        ind9.mfi14 = 15;
        s = tech_mfi(ind9, [], 'AAPL');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.65
            [p, f] = pr('T09', 'tech_mfi - MFI oversold (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T09', 'tech_mfi - MFI oversold (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T09', 'tech_mfi - MFI oversold (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T10] tech_vwap - price above VWAP (buy) ----
    try
        ind10.vwap = 150; ind10.sma20 = 155;
        s = tech_vwap(ind10, [], 'AAPL');
        if strcmp(s.direction, 'buy') && s.strength > 0 && s.confidence == 0.6
            [p, f] = pr('T10', 'tech_vwap - price above VWAP (buy)', 'PASS', '', p, f);
        else
            [p, f] = pr('T10', 'tech_vwap - price above VWAP (buy)', 'FAIL', ...
                sprintf('dir=%s str=%.2f', s.direction, s.strength), p, f);
        end
    catch ME
        [p, f] = pr('T10', 'tech_vwap - price above VWAP (buy)', 'FAIL', ME.message, p, f);
    end

    % ---- [T11] signal struct validation ----
    try
        ind11.rsi14 = 50;
        s = tech_rsi(ind11, [], 'TSLA');
        reqFields = {'name','symbol','direction','strength','confidence','timestamp','details'};
        allPresent = true;
        for i = 1:numel(reqFields)
            if ~isfield(s, reqFields{i})
                allPresent = false;
                break;
            end
        end
        if allPresent && strcmp(s.name, 'tech_rsi') && strcmp(s.symbol, 'TSLA') && ...
                strcmp(s.direction, 'neutral') && s.strength == 0 && s.confidence == 0.5 && ...
                ischar(s.timestamp) && isstruct(s.details)
            [p, f] = pr('T11', 'signal struct - all required fields present', 'PASS', '', p, f);
        else
            [p, f] = pr('T11', 'signal struct - all required fields present', 'FAIL', ...
                'Missing fields or wrong defaults', p, f);
        end
    catch ME
        [p, f] = pr('T11', 'signal struct - all required fields present', 'FAIL', ME.message, p, f);
    end

    % ---- [T12] sf_dispatch - routes correctly ----
    try
        ind12.rsi14 = 22;
        s = sf_dispatch('tech_rsi', ind12, [], 'GOOG');
        ok1 = strcmp(s.direction, 'buy') && strcmp(s.name, 'tech_rsi') && strcmp(s.symbol, 'GOOG');

        errOk = false;
        try
            sf_dispatch('tech_nonexistent', ind12, [], 'GOOG');
        catch dispME
            if contains(dispME.identifier, 'unknownSignal')
                errOk = true;
            end
        end

        if ok1 && errOk
            [p, f] = pr('T12', 'sf_dispatch - routes and errors correctly', 'PASS', '', p, f);
        else
            [p, f] = pr('T12', 'sf_dispatch - routes and errors correctly', 'FAIL', ...
                sprintf('route=%d err=%d', ok1, errOk), p, f);
        end
    catch ME
        [p, f] = pr('T12', 'sf_dispatch - routes and errors correctly', 'FAIL', ME.message, p, f);
    end

    % ---- Summary ----
    fprintf('\n=== RESULTS: %d PASS, %d FAIL ===\n', p, f);
    if f == 0
        fprintf('=== SPRINT S05: COMPLETE ===\n');
    else
        fprintf('=== SPRINT S05: INCOMPLETE - fix failures then re-run ===\n');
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
