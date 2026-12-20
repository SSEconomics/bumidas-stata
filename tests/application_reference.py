"""Rebuild the Stata application checks from the shipped observations.

Run python tests/application_reference.py with NumPy, pandas and openpyxl.
Only reads files. No Stata installation, downloads or external inputs.
"""
from pathlib import Path
import re

import numpy as np
import pandas as pd

HERE = Path(__file__).resolve().parents[1] / "applications"


def prices(frame, name, start, stop, width):
    """Month-end rows of trailing observed quotes on this market's own clock."""
    dates = pd.to_datetime(frame.date.astype(str), format="%Y%m%d")
    assert dates.is_unique and dates.is_monotonic_increasing
    series = pd.Series(frame[name].to_numpy(), index=dates).loc[start:stop].dropna()
    period = series.index.to_period("M")
    n = series.groupby(period).size()
    assert n.index.equals(pd.period_range(start, stop, freq="M"))
    lags = pd.concat([series.shift(i) for i in range(width)], axis=1)
    blocks = lags.iloc[n.cumsum().values - 1].set_axis(n.index)
    return blocks, n, series.groupby(period).mean()


def change(x):
    return 100 * (x / x.shift() - 1)


def almon(x):
    # A separate quadratic polynomial for each price block.
    j = np.arange(1.0, x.shape[1] + 1)
    return pd.DataFrame(x.values @ np.column_stack((j**0, j, j*j)), index=x.index)


def ols(x, y, train):
    a, b = x[train], y[train]
    coef, _, rank, _ = np.linalg.lstsq(a, b, rcond=None)
    assert rank == a.shape[1]
    rss = np.sum((b - a @ coef)**2)
    bic = len(b)*np.log(rss/len(b)) + len(coef)*np.log(len(b))
    return x @ coef, bic


def literals(file, tag, shape):
    # Read only labelled matrices, without evaluating any Stata expressions.
    text = (HERE / file).read_text(encoding="utf8")
    block = text.split("// reference " + tag + "\n", 1)[1].split("= (", 1)[1].split(")", 1)[0]
    vals = re.findall(r"[-+]?(?:[0-9]+[.][0-9]*|[.][0-9]+|[0-9]+)(?:[eE][-+]?\d+)?", block)
    return np.asarray(vals, dtype=float).reshape(shape)


def inflation():
    c = pd.read_csv(HERE / "inflation_monthly.csv")
    dates = pd.to_datetime(dict(year=c.year, month=c.m, day=1)).dt.to_period("M")
    cpi = pd.Series(c.cpi_us.values, index=dates)
    assert cpi.index.equals(pd.period_range("1988-01", "2024-12", freq="M"))
    y = change(cpi)
    train = (y.index >= "1989-01") & (y.index <= "2010-11")
    score = y.index >= "2011-12"
    assert score.sum() == 157
    d = pd.read_csv(HERE / "inflation_daily.csv")
    markets = []
    for name, total in (("wti", 9316), ("gasg", 9297)):
        p, n, _ = prices(d, name, "1988-01", "2024-12", 48)
        k = round(n[train].iloc[1:-1].mean())
        assert n.sum() == total and k == 21
        markets.append(change(p.iloc[:, :k]))
    results = []
    for h in (1, 3, 12):
        a, b = [p.shift(h) for p in markets]
        lf = np.column_stack((np.ones(len(y)), y.shift(h+1), y.shift(h+2)))
        full = np.c_[lf, a, b]
        common = train & np.isfinite(full).all(axis=1)
        # Exhaustive BIC on exactly the largest design's sample.
        choices = []
        for i in range(22):
            for j in range(22):
                x = np.c_[lf, a.values[:, :i], b.values[:, :j]]
                pred, bic = ols(x, y.values, common)
                choices.append((bic, i+j, i, j, pred))
        _, _, oi, gi, best = min(choices, key=lambda row: row[:4])
        assert (oi, gi) == (1, int(h != 12))
        print("h", h, "BIC oil and gasoline counts", oi, gi, "N", common.sum())
        fixed = np.c_[lf, a.values[:, :2], b.values[:, :4]]
        models = [lf[:, :2], fixed, None, full, np.c_[lf, almon(a), almon(b)]]
        forecasts = []
        for x in models:
            f = best if x is None else ols(x, y.values, train & np.isfinite(x).all(axis=1))[0]
            forecasts.append(f[score])
        f = np.array(forecasts).T
        assert f.shape == (157, 5) and np.isfinite(f).all()
        results.append([np.mean((f-y.values[score, None])**2, axis=0), f[0], f[-1]])
    return np.asarray(results).reshape(9, 5)


def fx():
    frames = pd.read_excel(HERE / "DataD.xlsx", sheet_name=["wti", "cad"])
    w, nw, _ = prices(frames["wti"], "wti", "1986-01", "2025-06", 21)
    z, nz, avg = prices(frames["cad"], "cad", "1986-01", "2025-06", 1)
    for n, k in ((nw, 22), (nz, 21)):
        assert np.ceil(n.loc[:"1999-10"].iloc[1:-1].mean()) == k
    assert len(avg.loc["2000-01":]) == 306
    out = []
    for h in (1, 3):
        x = change(w).shift(h)
        fixed = np.c_[change(z).shift(h), x[0]]
        yend = 100*(avg/z[0].shift(h)-1)
        y = 100*(avg/avg.shift(h)-1)
        designs = [(fixed, yend), (np.c_[x, y.shift(h)], y),
                   (np.c_[almon(x), y.shift(h)], y)]
        for t in ("2000-01", "2025-06"):
            row = []
            k = avg.index.get_loc(t)
            for xmat, response in designs:
                tr = (avg.index <= avg.index[k]-h) & np.isfinite(xmat).all(axis=1)
                row.append(ols(xmat, response.values, tr & response.notna().values)[0][k])
            out.append(row)
    return np.asarray(out)


if __name__ == "__main__":
    for tag, result in (("inflation", inflation()), ("fx", fx())):
        ref = literals(tag+"_example.do", tag, result.shape)
        np.testing.assert_allclose(result, ref, rtol=0, atol=1e-9)
        print(tag, result.size, "references passed, maximum difference", np.max(abs(result-ref)))
