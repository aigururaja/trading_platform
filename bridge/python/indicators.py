"""Technical indicators computation using pandas-ta.

Provides compute_indicators() which accepts OHLCV arrays and returns
a dict of indicator values. Called from MATLAB via pb_indicators.m.

Args (to compute_indicators):
    close, high, low, open_, volume: array-like numeric sequences

Returns:
    dict with keys: sma20, sma50, ema12, ema26, rsi14, macd, macd_signal,
                    macd_hist, bb_upper, bb_middle, bb_lower, atr14,
                    vwap, stoch_k, stoch_d, adx14, obv, mfi14

Example:
    >>> import numpy as np
    >>> c = np.cumsum(np.random.randn(100)) + 100
    >>> r = compute_indicators(c, c+1, c-1, c+0.5, np.ones(100)*1e6)
    >>> print(r['rsi14'])
"""

import numpy as np
import pandas as pd
import pandas_ta as ta


def compute_indicators(close, high, low, open_, volume):
    """Compute technical indicators from OHLCV data.

    Args:
        close:  array-like of close prices
        high:   array-like of high prices
        low:    array-like of low prices
        open_:  array-like of open prices
        volume: array-like of volume data

    Returns:
        dict with indicator name keys and float values (latest bar).
    """
    close = np.asarray(close, dtype=float).flatten()
    high = np.asarray(high, dtype=float).flatten()
    low = np.asarray(low, dtype=float).flatten()
    open_ = np.asarray(open_, dtype=float).flatten()
    volume = np.asarray(volume, dtype=float).flatten()

    df = pd.DataFrame({
        'open': open_, 'high': high, 'low': low,
        'close': close, 'volume': volume
    })

    result = {}

    # --- SMA ---
    sma20 = ta.sma(df['close'], length=20)
    sma50 = ta.sma(df['close'], length=50)
    result['sma20'] = _last(sma20)
    result['sma50'] = _last(sma50)

    # --- EMA ---
    ema12 = ta.ema(df['close'], length=12)
    ema26 = ta.ema(df['close'], length=26)
    result['ema12'] = _last(ema12)
    result['ema26'] = _last(ema26)

    # --- RSI ---
    rsi = ta.rsi(df['close'], length=14)
    result['rsi14'] = _last(rsi)

    # --- MACD ---
    macd_df = ta.macd(df['close'])
    if macd_df is not None and not macd_df.empty:
        cols = macd_df.columns.tolist()
        result['macd'] = float(macd_df[cols[0]].iloc[-1])
        result['macd_signal'] = float(macd_df[cols[1]].iloc[-1])
        result['macd_hist'] = float(macd_df[cols[2]].iloc[-1])
    else:
        result['macd'] = float('nan')
        result['macd_signal'] = float('nan')
        result['macd_hist'] = float('nan')

    # --- Bollinger Bands ---
    bb = ta.bbands(df['close'], length=20, std=2)
    if bb is not None and not bb.empty:
        cols = bb.columns.tolist()
        result['bb_lower'] = float(bb[cols[0]].iloc[-1])
        result['bb_middle'] = float(bb[cols[1]].iloc[-1])
        result['bb_upper'] = float(bb[cols[2]].iloc[-1])
    else:
        result['bb_lower'] = float('nan')
        result['bb_middle'] = float('nan')
        result['bb_upper'] = float('nan')

    # --- ATR ---
    atr = ta.atr(df['high'], df['low'], df['close'], length=14)
    result['atr14'] = _last(atr)

    # --- VWAP (cumulative) ---
    cumvol = df['volume'].cumsum()
    cumvp = (df['close'] * df['volume']).cumsum()
    result['vwap'] = float(cumvp.iloc[-1] / cumvol.iloc[-1]) if cumvol.iloc[-1] > 0 else float('nan')

    # --- Stochastic ---
    stoch = ta.stoch(df['high'], df['low'], df['close'])
    if stoch is not None and not stoch.empty:
        cols = stoch.columns.tolist()
        result['stoch_k'] = float(stoch[cols[0]].iloc[-1])
        result['stoch_d'] = float(stoch[cols[1]].iloc[-1])
    else:
        result['stoch_k'] = float('nan')
        result['stoch_d'] = float('nan')

    # --- ADX ---
    adx = ta.adx(df['high'], df['low'], df['close'], length=14)
    if adx is not None and not adx.empty:
        cols = adx.columns.tolist()
        result['adx14'] = float(adx[cols[0]].iloc[-1])
    else:
        result['adx14'] = float('nan')

    # --- OBV ---
    obv = ta.obv(df['close'], df['volume'])
    result['obv'] = _last(obv)

    # --- MFI ---
    mfi = ta.mfi(df['high'], df['low'], df['close'], df['volume'], length=14)
    result['mfi14'] = _last(mfi)

    return result


def _last(series):
    """Return last non-NaN value from a pandas Series, or NaN."""
    if series is None or series.empty:
        return float('nan')
    return float(series.iloc[-1])
