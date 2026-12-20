# Reproducing the applications

Use a fresh Stata session at the repository root with the package installed or the local `stata/` directory on the ado-path. These examples replace the data in memory. The full applications use the bundled data by default.

## Monthly US inflation

```stata
do applications/inflation_example.do
matrix list MSFE
matrix list BIC_terms
```

The frozen extract was prepared on 20 December 2026 from the author's research files. It covers January 1988 through December 2024. The historical retrieval dates were not recorded. Each observation comes from a single vintage. The following FRED identifiers specify the corresponding series for an optional refresh.

| File and column | Observations | Definition and source |
|---|---:|---|
| `inflation_daily.csv` · `wti` | 9,316 | Cushing WTI spot, USD per barrel. US Energy Information Administration, [DCOILWTICO](https://fred.stlouisfed.org/series/DCOILWTICO) |
| `inflation_daily.csv` · `gasg` | 9,297 | US Gulf Coast regular conventional gasoline spot, USD per gallon. US Energy Information Administration, [DGASUSGULF](https://fred.stlouisfed.org/series/DGASUSGULF) |
| `inflation_monthly.csv` · `cpi_us` | 444 | US city average CPI for all urban consumers, all items, seasonally adjusted, 1982–84 = 100. US Bureau of Labor Statistics, [CPIAUCSL](https://fred.stlouisfed.org/series/CPIAUCSL) |

Daily dates use YYYYMMDD. The 9,317 rows are the union of the two observed calendars. A blank means the source has no quote for that day. Each block uses its own available values without interpolation. Monthly dates use year and month (`year` and `m`). Cite the agencies when reusing the data. See [EIA reuse guidance](https://www.eia.gov/about/copyrights_reuse.php) and [BLS copyright information](https://www.bls.gov/opub/copyright-information.htm).

For target month s, inflation is 100 × (CPI at s / CPI at s−1 − 1). At horizon h the forecast origin is T = s−h. Each daily regressor compares the j-th latest quote through T with the corresponding observed slot through T−1, expressed as a percentage change. The number of slots remains fixed across months. Daily quotes are assumed observable by month end. Actual weekly price releases can arrive later. CPI has a one-month reporting delay, so the latest inflation available at T is dated T−1. This is a pseudo-out-of-sample illustration. A real-time exercise requires publication dates and vintages.

The initial origin is December 2010. Each direct equation uses available training targets between January 1989 and November 2010. Estimation and BIC selection occur once per horizon. Earlier values supply regressor history. Regressors update at subsequent origins. Errors are measured on the same 157 targets, December 2011 through December 2024, at horizons 1, 3 and 12. The common start ensures the earliest 12-month forecast uses only the initial estimate.

| Model | Inputs available at the forecast origin |
|---|---|
| AR1 | Most recently released inflation, fitted directly for each horizon |
| BUMIDAS | Two oil and four gasoline quotes to demonstrate different fixed counts |
| BUMIDAS-BIC | Every count from zero through one nominal month per market, independently. Zero excludes a market. |
| UMIDAS | All coefficients unrestricted over one nominal month per market |
| RMIDAS | A separate quadratic Almon polynomial over one nominal month per market |

Each mixed-frequency model has two released inflation terms. All five equations have an intercept and MA(0). Multistep fits use Newey–West covariance with lag h. One nominal month rounds to 21 observations in each market on the training window. The 22 × 22 BIC grid uses a common complete-case sample within each horizon. The fixed counts illustrate syntax and were not selected from the evaluation period.

### Independent numerical references

These values come from [independent least squares](../tests/application_reference.py). Stata checks all 15 mean squared forecast errors (MSFEs), the 30 first and last predictions, and the selected counts. Units are squared percentage points.

| h | AR1 | BUMIDAS | BUMIDAS-BIC | UMIDAS | RMIDAS | BIC counts (oil, gas) |
|---:|---:|---:|---:|---:|---:|---|
| 1 | 0.07516283 | 0.04949041 | 0.05095908 | 0.06273254 | 0.05384915 | 1, 1 |
| 3 | 0.07539288 | 0.08400342 | 0.08288933 | 0.09301188 | 0.08851989 | 1, 1 |
| 12 | 0.07938718 | 0.07910469 | 0.07864970 | 0.08708779 | 0.08224582 | 1, 0 |

The largest gain over the autoregression occurs one month ahead. At three months the autoregression has the lowest MSFE. The twelve-month differences between it and the two BUMIDAS fits are small. These comparisons describe this particular sample.

### Optional alternative inputs

With a FRED key configured in Stata, run `do applications/inflation_example.do fred`. For another local vintage, run `do applications/inflation_example.do "path/to/folder"` with both named CSVs in the same layout. The original input layout also works with a monthly `DataM.csv` and daily `DataD.xlsx` containing sheets `wti` and `gasg` with numeric YYYYMMDD dates and a column named after each sheet. The FX workbook has a different purpose. The alternate paths preserve the scoring dates and do not test numerical equality to the frozen vintage. They never overwrite the supplied CSVs.

## Monthly exchange rates

```stata
do applications/fx_example.do check
do applications/fx_example.do
```

The first command runs four origin–horizon combinations with the bundled [FX workbook](DataD.xlsx). The second runs the expanding-window CAD/USD exercise. Both horizons cover January 2000 through June 2025, 306 target months. Sampling ratios are fixed through October 1999. The daily slots use the month-over-month transformation from Lee and Snudden, appendix Table A15, panel B of the December 2026 revision. The [main README](../README.md#data-sources) lists each workbook source and the terms governing source data.
