# BUMIDAS for Stata

[![Zenodo DOI for all versions](https://zenodo.org/badge/DOI/10.5281/zenodo.25464626.svg)](https://doi.org/10.5281/zenodo.25464626)

**[Version 1.0.0](https://github.com/SSEconomics/bumidas-stata/releases/tag/v1.0.0)** · [Stephen Snudden](https://stephensnudden.com/) · Wilfrid Laurier University

Estimate mixed-frequency regressions and forecast monthly or quarterly outcomes using higher-frequency observations. Use the four commands below to prepare data, select lag lengths and evaluate forecasts.

[Methodology paper](https://doi.org/10.2139/ssrn.5312038) · [Boston Stata Conference](conference/) · [Citation](#citation)

## Installation

Install version 1.0.0 from GitHub and verify the installation in Stata.

```stata
net install bumidas, from("https://raw.githubusercontent.com/SSEconomics/bumidas-stata/v1.0.0") replace
which bumidas
```

[Offline installation ZIP](https://github.com/SSEconomics/bumidas-stata/releases/download/v1.0.0/bumidas-install-v1.0.0.zip) · [Validation summary](https://github.com/SSEconomics/bumidas-stata/releases/download/v1.0.0/validation_summary.txt)

**Upgrading?** If `ado describe bumidas` lists the old package, run `ado uninstall bumidas` before installing v1. Restart Stata after upgrading and see the [syntax changes](CHANGELOG.md#migration-from-020).

## Commands

| Command | Purpose |
| --- | --- |
| `mfcollapse` | Construct period averages and retain individual high-frequency observations. |
| `bumidas` | Estimate Bottom-Up MIDAS regressions and select how many recent observations to use from each series. |
| `umidas` | Estimate unrestricted MIDAS regressions with a separate coefficient for each included observation. |
| `rmidas` | Estimate restricted MIDAS regressions using Almon, step, Legendre, exponential Almon or beta weights. |

All three estimators support direct multistep forecasts, moving-average terms and robust or Newey–West standard errors. See [model options](#model-options) and [postestimation](#postestimation).

## Why MIDAS?

Does industrial production growth in March tell us more about second-quarter GDP growth than growth in January? MIDAS lets each monthly observation carry a different weight in the forecast.

## Quick start

Forecast next quarter’s real GDP growth using monthly growth in industrial production (`ip`) and nonfarm payroll employment (`emp`). Assume both series share a monthly calendar and all inputs are available at the forecast origin.

**Construct mixed-frequency data.** Start with monthly Stata dates in `date` (`%tm`). Retain six months of each indicator and merge with your quarterly GDP growth series (`gdp`) in `quarterly_gdp.dta`, keyed by `date` (`%tq`).

```stata
mfcollapse ip emp, date(date) frequency(quarterly) periods(2)
merge 1:1 date using quarterly_gdp, keep(match) nogen
tsset date
```

**Bottom-Up MIDAS.** Use BIC to select one to six months of industrial production, zero to six months of employment and up to two quarterly GDP lags.

```stata
bumidas gdp, hf(ip_ld=1/6 emp_ld=0/6) lf(gdp=0/2) ic(bic)
```

**Unrestricted MIDAS.** Estimate a separate coefficient for each of the six monthly observations per indicator and include one lag of GDP growth.

```stata
umidas gdp, hf(ip_ld=6 emp_ld=6) lf(gdp=1)
```

**Restricted MIDAS.** Fit the same model with quadratic Almon weights for each indicator.

```stata
rmidas gdp, hf(ip_ld=6 emp_ld=6) lf(gdp=1) method(almon) degree(2)
```

**Moving-average terms.** After selecting the lags, use BIC to choose among MA orders 0, 1 and 2.

```stata
bumidas gdp, hf(ip_ld=1/6 emp_ld=0/6) lf(gdp=0/2) ma(0/2)
```

## Model options

### U-MIDAS and restricted MIDAS

For a six-month window, `umidas` estimates six coefficients per monthly indicator. With quadratic Almon weights, `rmidas` estimates three. `rmidas` uses one method for all indicators but fits their weights separately.

| Estimator or `rmidas` option | Lag weights | Parameters per indicator |
| --- | --- | --- |
| `umidas` | Unrestricted | One per observation |
| `method(almon)` | Almon polynomial | Degree + 1, default `degree(2)` |
| `method(legendre)` | Legendre polynomial | Degree + 1, default `degree(3)` |
| `method(step)` | Equal within each consecutive group | One per group, default `steps(3)` |
| `method(expalmon)` | Normalized exponential Almon | One scale and two shape parameters |
| `method(beta)` | Normalized beta | One scale and two shape parameters |

Each lag window must contain at least as many observations as weight parameters. Almon and Legendre give equivalent fits at the same degree.

### Lag lengths and estimation

| Choice | Options |
| --- | --- |
| Monthly observations | Fix the count with `hf(ip_ld=6)` or search with `hf(ip_ld=1/6)`. A lower bound of zero allows exclusion. |
| Whole quarters | `hf(ip_ld=1p/2p emp_ld=1p/2p)` tries one or two quarters per indicator. Add `common` for a shared window. |
| Quarterly lags and controls | `lf(gdp=0/2)` tries zero to two GDP lags. `controls(varlist)` keeps regressors in every model. |
| Lag selection | Exhaustive `search(full)` or forward `search(recursive)` with `ic(bic)`, `ic(aic)` or `ic(hqic)`. |
| Moving-average order | `ma(1)` fixes the order. `ma(0/2)` searches after lag selection. `ma(0/2, joint)` searches both together. |
| Horizon and inference | `horizon(2)` forecasts two quarters ahead. Use `vce(robust)` or `vce(hac nwest 3)` for robust or HAC inference. |

**Order versus window.** In `umidas` and `rmidas`, `hf(ip_ld) hfn(3) porder(2)` gives 2 × (3 − 1) = 4 monthly terms and two GDP lags by default. `hf(ip_ld=2p)` gives six monthly terms and no GDP lags unless you add `lf()`.

## Postestimation

All three estimators support `predict` and the four `estat` commands below. Each `estat` command accepts the `graph` option.

| Command | What it shows |
| --- | --- |
| `predict` | Forecasts, residuals, predictions excluding MA terms and contributions by predictor or MA component. |
| `estat weights` | Individual or cumulative lag weights, pointwise confidence intervals and comparisons with stored models. |
| `estat selection` | Selected lag lengths, ranked candidates, information criterion differences and the recursive search path. |
| `estat diagnostics` | Convergence, weight identification and MA invertibility, with inverse root plots for positive MA orders. |
| `estat accuracy` | MSFE, RMSFE, MAE and out-of-sample R². Plot forecasts against outcomes or cumulative gains over a benchmark. |

For the GDP example, `estat weights, hf(ip_ld) graph` plots the coefficients on monthly industrial production growth.

![Individual and cumulative beta weights by lag. The three most recent observations receive 73.1% of the weight.](examples/rmidas_weights.svg)

*Simulated example.* The [RMIDAS beta model](tests/inference_test.do#L201) assigns **73.1%** of the weight to the three most recent observations. Both panels use the individual and cumulative shares from `estat weights, normalized`.

## Documentation and examples

Open the help files in Stata for syntax, worked examples and stored results.

```stata
help mfcollapse
help bumidas
help umidas
help rmidas
help bumidas_postestimation
```

Tested in Stata 19.5. The ado-files declare version 11.0, but compatibility with earlier releases remains unverified.

- [Examples for each command](examples/)
- [Exchange-rate forecasts using daily data](applications/README.md#monthly-exchange-rates) · [US inflation](applications/README.md#monthly-us-inflation)
- [Forecast simulation](simulations/bumidas_simulation.do) · [Certification and validation](tests/README.md)
- [Boston conference paper](conference/BUMIDAS_paper_20261002.pdf) and [slides](conference/BUMIDAS_presentation_20261002.pdf) use the October 2026 syntax.

## Citation

If you use BUMIDAS, please cite both the software and the paper.

- Snudden, Stephen (2026). *BUMIDAS for Stata* (Version 1.0.0) [Computer software]. Zenodo. <https://doi.org/10.5281/zenodo.25464627>
- Lee, Quinlan and Stephen Snudden (2025). [Bottom-Up Mixed-Frequency Data Sampling (BUMIDAS)](https://doi.org/10.2139/ssrn.5312038).

[All versions](https://doi.org/10.5281/zenodo.25464626) · [Citation file](CITATION.cff)

For aggregate moving-average specifications, see Foroni, Marcellino and Stevanovic (2019), [Mixed-frequency models with moving-average components](https://doi.org/10.1002/jae.2701).

## Data sources

The [exchange-rate workbook](applications/DataD.xlsx) includes [CAD/USD](https://fred.stlouisfed.org/series/DEXCAUS) and [NOK/USD](https://fred.stlouisfed.org/series/DEXNOUS) from Federal Reserve Board H.10 via FRED, [WTI spot prices](https://www.eia.gov/dnav/pet/hist/RWTCD.htm) from the US Energy Information Administration and [BIS narrow nominal effective exchange rates](https://data.bis.org/topics/EER) for Canada and Norway (D.N.N.CA and D.N.N.NO). Observations run through September 2026. Original retrieval dates were not recorded. The [BIS conditions](https://data.bis.org/help/legal) and each provider's terms apply.

The [MIT license](LICENSE) covers the software. Third-party data, papers and slides are excluded.

[Version history](CHANGELOG.md) · [Report an issue](https://github.com/SSEconomics/bumidas-stata/issues)
