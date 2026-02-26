"""Empyrical shim — lightweight local replacement.

The upstream empyrical / empyrical-reborn packages do not build on
Python 3.12+.  This shim provides the core functions used by the
trading platform (annual_return, sharpe_ratio, max_drawdown, etc.)
so that ``import empyrical`` succeeds.

Full implementations will be expanded in Sprint S18 (Portfolio Analytics).
"""

import numpy as np

__version__ = "0.0.1-local"


def annual_return(returns, period="daily", annualization=None):
    """Annualized return from a return series."""
    if annualization is None:
        annualization = {"daily": 252, "weekly": 52, "monthly": 12}.get(period, 252)
    total = np.prod(1 + np.asarray(returns, dtype=float)) - 1
    n = len(returns)
    if n == 0:
        return 0.0
    return (1 + total) ** (annualization / n) - 1


def sharpe_ratio(returns, risk_free=0.0, period="daily", annualization=None):
    """Annualized Sharpe ratio."""
    if annualization is None:
        annualization = {"daily": 252, "weekly": 52, "monthly": 12}.get(period, 252)
    excess = np.asarray(returns, dtype=float) - risk_free / annualization
    if len(excess) == 0 or np.std(excess) == 0:
        return 0.0
    return np.mean(excess) / np.std(excess, ddof=1) * np.sqrt(annualization)


def max_drawdown(returns):
    """Maximum drawdown from a return series."""
    cum = np.cumprod(1 + np.asarray(returns, dtype=float))
    running_max = np.maximum.accumulate(cum)
    drawdowns = cum / running_max - 1
    return float(np.min(drawdowns)) if len(drawdowns) > 0 else 0.0


def sortino_ratio(returns, required_return=0.0, period="daily", annualization=None):
    """Annualized Sortino ratio."""
    if annualization is None:
        annualization = {"daily": 252, "weekly": 52, "monthly": 12}.get(period, 252)
    excess = np.asarray(returns, dtype=float) - required_return / annualization
    downside = excess[excess < 0]
    if len(downside) == 0 or np.std(downside) == 0:
        return 0.0
    return np.mean(excess) / np.std(downside, ddof=1) * np.sqrt(annualization)


def calmar_ratio(returns, period="daily", annualization=None):
    """Calmar ratio (annualized return / max drawdown)."""
    ann_ret = annual_return(returns, period, annualization)
    mdd = max_drawdown(returns)
    if mdd == 0:
        return 0.0
    return ann_ret / abs(mdd)
