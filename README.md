# BUMIDAS for Stata

**Version 1.0.0** · [Stephen Snudden](https://stephensnudden.com/) · Wilfrid Laurier University

Estimate mixed-frequency regressions and forecast monthly or quarterly outcomes using higher-frequency observations. Use the four commands below to prepare data, select lag lengths and evaluate forecasts.

[Methodology paper](https://doi.org/10.2139/ssrn.5312038) · [Boston Stata Conference](conference/) · [Citation](#citation)

## Installation

Run these commands in Stata to install the package from GitHub and verify the installation.

```stata
net install bumidas, from("https://raw.githubusercontent.com/SSEconomics/bumidas-stata/main") replace
which bumidas
```

**Upgrading from 0.2.0?** If `ado describe bumidas` lists the old package, run `ado uninstall bumidas` before installing v1. Restart Stata after upgrading and see the [syntax changes](CHANGELOG.md#migration-from-020).

## Commands

| Command | Purpose |
| --- | --- |
| `mfcollapse` | Construct period averages and retain individual high-frequency observations. |
| `bumidas` | Estimate Bottom-Up MIDAS regressions and select how many recent observations to use from each series. |
| `umidas` | Estimate unrestricted MIDAS regressions with a separate coefficient for each included observation. |
| `rmidas` | Estimate restricted MIDAS regressions using Almon, step, Legendre, exponential Almon or beta weights. |

All three estimators support direct multistep forecasts, model selection, moving-average terms, and robust or Newey–West standard errors.

## Why MIDAS?

Two months can have the same average oil price and end at very different prices. A forecast based only on monthly averages misses that difference. Bottom-Up MIDAS lets you use the last daily price, or several recent prices, to forecast next month's average.

## Quick start

Forecast the December 2019 average oil price using information available at the end of November. This example generates simulated weekday prices and requires no input files. **Save your work first.** The example clears the data in memory.

```stata
clear
set seed 198411
set obs 7305
generate long date = mdy(1,1,2000) + _n - 1
format date %td
drop if inlist(dow(date), 0, 6)
generate double oil = 70 + sum(0.25 * rnormal())

mfcollapse oil, date(date) frequency(monthly)
bumidas oil_ave if date < tm(2019m12), hf(oil_ld=1/5) ic(bic)
predict double forecast in L
list date oil_ave forecast in L, noobs
```

`mfcollapse` creates one row per month. Each row contains the monthly average (`oil_ave`), the last daily price (`oil_ld0`), the preceding price (`oil_ld1`) and earlier observations.

With `hf(oil_ld=1/5)`, `bumidas` tries one through five recent daily prices and selects the model with the lowest Bayesian information criterion (BIC). The final line shows the December average alongside its one-month-ahead forecast.

To use exactly five prices, fit an unrestricted regression and a quadratic Almon model on the same sample.

```stata
umidas oil_ave if date < tm(2019m12), hf(oil_ld=5)
rmidas oil_ave if date < tm(2019m12), hf(oil_ld=5) method(almon) degree(2)
```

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

- Snudden, Stephen (2026). [BUMIDAS for Stata](https://github.com/SSEconomics/bumidas-stata), version 1.0.0. [Citation file](CITATION.cff).
- Lee, Quinlan and Stephen Snudden (2025). [Bottom-Up Mixed-Frequency Data Sampling (BUMIDAS)](https://doi.org/10.2139/ssrn.5312038).

For aggregate moving-average specifications, see Foroni, Marcellino and Stevanovic (2019), [Mixed-frequency models with moving-average components](https://doi.org/10.1002/jae.2701).

## Data sources

The [exchange-rate workbook](applications/DataD.xlsx) includes [CAD/USD](https://fred.stlouisfed.org/series/DEXCAUS) and [NOK/USD](https://fred.stlouisfed.org/series/DEXNOUS) from Federal Reserve Board H.10 via FRED, [WTI spot prices](https://www.eia.gov/dnav/pet/hist/RWTCD.htm) from the US Energy Information Administration and [BIS narrow nominal effective exchange rates](https://data.bis.org/topics/EER) for Canada and Norway (D.N.N.CA and D.N.N.NO). Observations run through September 2026. Original retrieval dates were not recorded. The [BIS conditions](https://data.bis.org/help/legal) and each provider's terms apply.

The [MIT license](LICENSE) covers the software. Third-party data, papers and slides are excluded.

[Version history](CHANGELOG.md) · [Report an issue](https://github.com/SSEconomics/bumidas-stata/issues)
