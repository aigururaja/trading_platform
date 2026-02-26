function signal = sf_dispatch(signalName, indicators, prevIndicators, symbol)
% SF_DISPATCH Signal factory dispatcher
%
% Description:
%   Routes a signal name to the correct tech_*, stat_*, fund_*, ml_*, or macro_* module.
%
% Inputs:
%   signalName     - char, one of the supported signal names
%   indicators     - struct, current indicator values
%   prevIndicators - struct, previous indicator values (can be [])
%   symbol         - char, ticker symbol
%
% Outputs:
%   signal - standardized signal struct from the dispatched module
%
% Example:
%   s = sf_dispatch('tech_rsi', ind, [], 'AAPL');

    switch signalName
        case 'tech_sma_cross'
            signal = tech_sma_cross(indicators, prevIndicators, symbol);
        case 'tech_rsi'
            signal = tech_rsi(indicators, prevIndicators, symbol);
        case 'tech_macd'
            signal = tech_macd(indicators, prevIndicators, symbol);
        case 'tech_bollinger'
            signal = tech_bollinger(indicators, prevIndicators, symbol);
        case 'tech_stochastic'
            signal = tech_stochastic(indicators, prevIndicators, symbol);
        case 'tech_adx'
            signal = tech_adx(indicators, prevIndicators, symbol);
        case 'tech_obv'
            signal = tech_obv(indicators, prevIndicators, symbol);
        case 'tech_mfi'
            signal = tech_mfi(indicators, prevIndicators, symbol);
        case 'tech_atr'
            signal = tech_atr(indicators, prevIndicators, symbol);
        case 'tech_vwap'
            signal = tech_vwap(indicators, prevIndicators, symbol);
        % --- Statistical signals ---
        case 'stat_momentum'
            signal = stat_momentum(indicators, prevIndicators, symbol);
        case 'stat_mean_reversion'
            signal = stat_mean_reversion(indicators, prevIndicators, symbol);
        case 'stat_zscore'
            signal = stat_zscore(indicators, prevIndicators, symbol);
        case 'stat_beta'
            signal = stat_beta(indicators, prevIndicators, symbol);
        case 'stat_correlation'
            signal = stat_correlation(indicators, prevIndicators, symbol);
        case 'stat_volatility'
            signal = stat_volatility(indicators, prevIndicators, symbol);
        % --- Fundamental signals ---
        case 'fund_pe_ratio'
            signal = fund_pe_ratio(indicators, prevIndicators, symbol);
        case 'fund_earnings'
            signal = fund_earnings(indicators, prevIndicators, symbol);
        case 'fund_dividend'
            signal = fund_dividend(indicators, prevIndicators, symbol);
        case 'fund_book_value'
            signal = fund_book_value(indicators, prevIndicators, symbol);
        case 'fund_revenue_growth'
            signal = fund_revenue_growth(indicators, prevIndicators, symbol);
        % --- ML signals ---
        case 'ml_trend_classifier'
            signal = ml_trend_classifier(indicators, prevIndicators, symbol);
        case 'ml_volatility_regime'
            signal = ml_volatility_regime(indicators, prevIndicators, symbol);
        case 'ml_mean_reversion_prob'
            signal = ml_mean_reversion_prob(indicators, prevIndicators, symbol);
        case 'ml_sentiment'
            signal = ml_sentiment(indicators, prevIndicators, symbol);
        case 'ml_anomaly_detector'
            signal = ml_anomaly_detector(indicators, prevIndicators, symbol);
        % --- Macro signals ---
        case 'macro_interest_rate'
            signal = macro_interest_rate(indicators, prevIndicators, symbol);
        case 'macro_inflation'
            signal = macro_inflation(indicators, prevIndicators, symbol);
        case 'macro_gdp_growth'
            signal = macro_gdp_growth(indicators, prevIndicators, symbol);
        case 'macro_unemployment'
            signal = macro_unemployment(indicators, prevIndicators, symbol);
        otherwise
            error('sf_dispatch:unknownSignal', ...
                  'Unknown signal name: %s', signalName);
    end
end
