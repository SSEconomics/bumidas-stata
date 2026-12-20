# BUMIDAS for Stata

Version 1.0.0 · Stephen Snudden · Wilfrid Laurier University

[Methodology paper](https://doi.org/10.2139/ssrn.5312038) · [Boston Stata Conference presentation](https://ideas.repec.org/p/boc/usug26/23.html) · [Reproduce the applications](applications/README.md) · [Citation](#citation)

Forecast a low-frequency outcome using the latest available observations at one or more higher frequencies. Estimate a single direct equation at each horizon.

| Command | Use |
| --- | --- |
| `mfcollapse` | Construct averages, counts and ordered blocks on the observed high-frequency clock |
| `bumidas` | Estimate a Bottom-Up MIDAS equation with variable-specific recent observations |
| `umidas` | Estimate an unrestricted MIDAS equation using explicit windows or conventional orders |
| `rmidas` | Restrict coefficients within each block using Almon, Legendre, step, exponential Almon or beta weights |

## Install and verify

The four commands are distributed together. From a downloaded repository, use the full path to the directory containing `bumidas.pkg`.

```stata
net install bumidas, from("FULL_PATH_TO_REPOSITORY") replace
which bumidas
help bumidas
help bumidas_postestimation
```

Once the `v1.0.0` tag is published, install that fixed version directly from GitHub.

```stata
net install bumidas, from("https://raw.githubusercontent.com/SSEconomics/bumidas-stata/v1.0.0") replace
```

**Upgrading from 0.2.0.** Review the [migration table](CHANGELOG.md). If `ado describe bumidas` identifies the previous installation, run `ado uninstall bumidas` before installing this version. Restart Stata after changing versions. Use `which bumidas, all` and `capture noisily which nlrmidas_lse, all` to identify a shadowing copy or a legacy evaluator. Manage any other copies through their original installation. The new package uses its own Mata engine.

To test this checkout without installation, save your work, open a fresh Stata session, change to the repository root and run the following command.

```stata
do certify_all.do
```

The runner clears memory, puts the local commands first, records file checksums and writes `certify_all.log`. On Stata 15 or newer it runs 19 groups plus a loading check, including the inflation comparison and the first and last FX forecasts. For full release validation, run `do validate_release.do` instead. See [release validation](tests/README.md#release-validation) for the optional previous checkout. No network, FRED key or Python installation is required. Expected validation errors appear inside successful tests. Read the final summary and [testing notes](tests/README.md).

The ado-files declare `version 11.0`. Development testing has used Stata 19.5. The version directive alone does not establish compatibility on older installations. The FX script uses `import excel` (Stata 12+). The inflation application and the full release validation script use Stata 15+. To use a checkout interactively, start in the root and run ``adopath ++ "`c(pwd)'/stata"`` in a fresh session.

## Monthly inflation with daily oil and daily gasoline

The [self-contained example](examples/bumidas_example.do) simulates daily price changes on two trading calendars. Run it from the repository root with the commands installed or on the ado-path.

```stata
do examples/bumidas_example.do
```

For US data, the [inflation application](applications/inflation_example.do) ships with daily WTI, daily US Gulf Coast gasoline spot prices and monthly CPI. From the repository root, run

```stata
do applications/inflation_example.do
```

Each horizon uses estimates fixed at the December 2010 origin and allows one month for CPI publication. Compare a direct autoregression, fixed and BIC-selected BUMIDAS, UMIDAS and quadratic Almon RMIDAS over the same 157 monthly targets at horizons 1, 3 and 12. The fixed counts illustrate asymmetric blocks. BIC compares 484 combinations per horizon on training data. See [data, assumptions and reference MSFEs](applications/README.md) for the frozen example, optional FRED refresh and alternative local files.

### Constructing the blocks

The following template assumes your own Stata files. Each price file contains one row per observed quote, a Stata daily date called `date` and a price change. The monthly file contains `date` in %tm units, inflation and industrial production. Align all inputs to information available at issuance. `mfcollapse` replaces the dataset in memory.

```stata
use daily_oil, clear
mfcollapse oil, date(date) frequency(monthly) periods(2)
tempfile daily
save `daily'

use daily_gas, clear
mfcollapse gas, date(date) frequency(monthly) periods(2)
merge 1:1 date using `daily', assert(match) nogenerate
quietly summarize date, meanonly
local last_price = r(max)
merge 1:1 date using monthly_inflation_ip
tabulate _merge
assert _merge==3 if date<=`last_price'
assert _merge==2 & missing(inflation) if date>`last_price'
drop _merge
tsset date
```

This template requires aligned monthly histories and permits future target rows in the monthly file. Inspect unmatched dates before restricting an empirical sample. If future rows are absent, use `tsappend` to add them before forecasting. The final average and count may describe a partial month. For **weekly retail gasoline**, keep one row per quote on its actual `%td` date, as in [the weekly example](examples/mfcollapse_example.do). Do not carry quotes forward over intervening days. `%tw` assigns a week by its first day, which can move a quote into the preceding month or create duplicate year-end weeks. Preserve the original date. If publication comes later, use the release day for an availability block and the measurement day for a calendar average. Check [historical EIA release changes](https://www.eia.gov/petroleum/gasdiesel/notice.php).

### Estimating an inflation equation

For a first fit with all origin data observed, use two daily oil quotes, four daily gasoline quotes, two inflation terms, one industrial production term and the default MA(0). The fixed MA(1) in the simulation illustrates a known disturbance process.

```stata
bumidas inflation, hf(oil_ld=2 gas_ld=4) lf(inflation=2 ip=1) regression
predict double fitted
predict double error if e(sample), residuals
```

To select individual term counts from these minima through two nominal months, search at MA(0), then compare MA orders zero, one and two at the BIC-minimizing structure.

```stata
bumidas inflation, hf(oil_ld=2/2p gas_ld=4/2p) lf(inflation=2 ip=1) ma(0/2)
matrix list e(orders)
display e(ma)
```

To compare whole months only, put `p` on **both** endpoints. Separate windows are the default. Add `common` to link them. This example also searches the MA order jointly with the windows.

```stata
umidas inflation, hf(oil_ld=1p/2p gas_ld=1p/2p) lf(inflation=2 ip=1) ma(0/1, joint)
umidas inflation, hf(oil_ld=1p/2p gas_ld=1p/2p) lf(inflation=2 ip=1) common
rmidas inflation, hf(oil_ld=2p gas_ld=2p) lf(inflation=2 ip=1) method(almon) degree(2)
matrix list e(weights)
```

### Counts, windows and orders

| Specification | Meaning |
| --- | --- |
| `hf(x=2)` | Fix the latest two observations, `x0` and `x1` |
| `hf(x=0/2)` | Compare exclusion, one term and two terms |
| `hf(x=1/2)` | Require at least one term |
| `hf(x=2p)` | Fix the number of terms at round(2 × mean observations per LF period) |
| `hf(x=1p/2p)` | Compare the one-period and two-period counts |
| `hf(x=2/2p)` | Compare every integer count between two observations and two periods |
| `lf(y=0/2 ip=1)` | Search zero through two observations of y and always include one of ip |
| `controls(L2.rate i.month)` | Keep the specified dates and factor coding in all candidates |

With two daily series, estimate each trading calendar separately. In the weekly gasoline variant, at 21.7 trading days and 4.33 weekly quotes per month, two months give **43 oil and 9 gasoline terms**. These are fixed-length windows of observed values. They may cross calendar boundaries. The unrounded mean is estimated separately for each block using counts on marked training dates, excluding the edge periods where possible. Keep the `*_nhf` counts when merging. Use `hfn(21.7 4.33)` to override the conversion. In real-time work, calibrate fixed ratios using dates already available. Prepare enough suffixes for all intended windows with `lags()` when counts may vary across forecast origins.

A bare stub in `bumidas` contributes the latest observation. With bare stubs, `umidas` and `rmidas` support conventional `porder(p)`, default 1. Each block uses p × (ceil(ratio) − 1) terms. At n = 21, p = 1 uses 20 terms from suffix 0 through 19. The shorthand also supplies p target terms unless you specify `lf()`. Explicit HF counts use only the LF blocks you specify. On identical unrestricted designs `bumidas` and `umidas` agree.

### Timing and selection

For a target at T+h, HF and LF blocks start at T. Additional LF terms come from T−1, T−2 and so on. Controls enter on the target row, so provide only values known at issuance. Keep the future target row in memory.

**Publication delays.** If CPI and industrial production arrive one month late, preserve the dependent variable on its original date, shift both predictor series, and end estimation at the last observed target. At a December origin this example uses November and October inflation, November industrial production, and December price information to forecast March.

```stata
local T = tm(2020m12)
generate double infl_known = L.inflation
generate double ip_known = L.ip
bumidas inflation if date<=`T'-1, hf(oil_ld=2 gas_ld=4) ///
    lf(infl_known=2 ip_known=1) horizon(3) vce(hac nwest 3)
predict double march if date==`T'+3
```

Use the historical release dates and vintages where available. With `ma()`, an observed outcome at T can update the innovation filter even when prediction is restricted to a future row. For a single origin, mask unreleased outcomes before filtering. A missing innovation contributes zero. This prediction convention leaves the estimated MA polynomial unchanged. Compare against MA(0) if the latest disturbance is routinely unavailable. Rebuild the information set at each origin in real-time work. See `help bumidas_postestimation` for an example. The empirical inflation application assumes quotes are observable by month end and imposes a one-month CPI delay using a single vintage.

**Choosing a model.** The bottom-up population result requires the relevant HF state. Include the HF target history explicitly when observed. A noisy proxy or incomplete state calls for empirical evaluation of lag selection. Aggregate forecast innovations in `ma()` differ from the HF shocks of a VARMA process. The package fits direct forecasts from completed periods. It does not automate within-period nowcasts.

- `ma(0)` is the default. `ma(2)` imposes order two throughout lag selection. `ma(0/2)` screens lag structures at zero and refits eligible MA orders. `ma(0/2, joint)` crosses those orders with every visited structure.
- `search(full)` is exhaustive. `search(recursive)` takes the best improving forward step and can miss the global minimum. Use `ic(aic)` or `ic(hqic)` to change the default BIC.
- Searches use one common sample. Unsupported widths and undersized models are excluded and reported. If extreme missingness makes the smallest model infeasible on the joint sample, the search first prunes the upper level that recovers the most rows. Check `e(maxorders)`, `e(usableorders)`, `e(N_skipped)` and `trace`. A fixed invalid model or an entirely infeasible search stops.
- Linear candidate fits and final estimates use scaled, rank-checked QR. Nonlinear estimation minimizes the conditional innovation sum of squares by Levenberg–Marquardt with analytical derivatives, multiple deterministic starts and a scaled augmented QR solve. The final solver is recorded in `e(solver)` as `qr` or `qr_lm`.
- All positive orders must pass the Schur invertibility check on the delayed MA polynomial, including zeros before the forecast horizon. A margin below `1e-4` triggers a warning for the selected fit. Fixed orders retain the strict margin requirement above `1e-8`.
- When comparing orders, the command excludes a candidate before ranking if its best converged solution has a Schur margin below `1e-6`. If a positive-only range such as `ma(1/2)` is exhausted by the screen, a second pass considers interior starts. If none qualify the command stops. Check `e(N_ma_excluded)`, `e(ma_retry)`, `estat selection` and `estat diagnostics`. Counts and rankings refer to the final pass.
- Compare MA searches with MA(0) on held-out targets. Persistent residuals can motivate an MA term. Near-boundary fits and changes in dynamics can harm forecast accuracy.
- A beta or exponential Almon profile may concentrate on one quote. Near-zero loadings and extreme concentration can leave the shape weakly identified. Check `estat diagnostics`. Compare a shorter history, unrestricted recent quotes or linear Almon, Legendre or step weights.
- Conventional covariance is the default. For HC1 use `vce(robust)`. For Newey-West inference supply a bandwidth, for example `vce(hac nwest 3)`. All three condition on the selected model. Multistep errors may share shocks. Conventional and HC1 standard errors omit serial dependence. Consider h−1 as a starting point for the HAC bandwidth, check sensitivity to longer bandwidths and assess residual dependence even when using MA terms.

### Postestimation

Run `help bumidas_postestimation` for the common interface, a complete example, covariance formulas and stored results. In the data above, use the cutoff and target rows appropriate to the horizon. For example, assuming complete origin data and an existing two-step benchmark named `ar2`, use

```stata
bumidas inflation if date<=tm(2010m12), hf(oil_ld=2 gas_ld=4) ///
    lf(inflation=2) horizon(2) ma(0/2) vce(hac nwest 3)
estat selection
estat diagnostics
estat weights, hf(oil_ld) graph
predict double oilpart, contribution(hf oil_ld)
predict double mapart, contribution(ma)
estat accuracy if date>=tm(2011m2), benchmark(ar2) graph
```

Each HF or LF block contributes its observations times their effective coefficients. The remaining contributions are the intercept, fixed controls and past innovations. Accuracy uses the common dates with observed outcomes and complete predictions. Use a benchmark available at the same origin and restrict the first score explicitly when publication is delayed. After loading estimates from disk, MA prediction requires the original training data and saved calendar.

### Files and migration

Read [the change log](CHANGELOG.md) before reusing 0.2.0 scripts. Run `help mfcollapse`, `help bumidas`, `help umidas` or `help rmidas` for the formulas, options and stored results.

- [Examples](examples/) contain synthetic data. [Certification](tests/) includes independent numerical fixtures.
- [Simulation](simulations/bumidas_simulation.do) compares mixed-frequency forecasts and benchmarks.
- [Exchange-rate application](applications/fx_example.do) compares five models and no-change forecasts. Run `do applications/fx_example.do` from the root. The default CAD/USD exercise estimates expanding windows at horizons one and three over **306 target months** from January 2000 to June 2025. October 1999 is the earliest origin. Initial trading-day ceilings are 21 for CAD and 22 for WTI, giving 20 and 21 terms at order one. The daily slots use month-over-month growth, as in the robustness exercise in Lee and Snudden, appendix Table A15, panel B (December 2026 revision). This illustration uses a single vintage.
- [Boston presentation by Stephen Snudden and Quinlan Lee](https://ideas.repec.org/p/boc/usug26/23.html) illustrates the original methods with October 2026 syntax. Use the command help for v1. The simulation includes the recursive bottom-up benchmark. The [associated paper](https://doi.org/10.2139/ssrn.5312038) and presentation are cited separately from the software.

### Data sources

The [FX workbook](applications/DataD.xlsx) contains [CAD/USD](https://fred.stlouisfed.org/series/DEXCAUS) and [NOK/USD](https://fred.stlouisfed.org/series/DEXNOUS) from Federal Reserve Board H.10 via FRED, [WTI spot prices](https://www.eia.gov/dnav/pet/hist/RWTCD.htm) from the US Energy Information Administration (RWTC), and [BIS narrow nominal effective exchange rates](https://data.bis.org/topics/EER) for Canada and Norway (D.N.N.CA and D.N.N.NO). The workbook includes observations through September 2026. Its original retrieval dates are unrecorded. The [BIS use conditions](https://data.bis.org/help/legal) and each provider's terms apply to the source data. The MIT license covers the software.

The [inflation extract](applications/README.md) covers January 1988 through December 2024. It contains WTI (DCOILWTICO) and Gulf Coast gasoline (DGASUSGULF) from EIA and CPI (CPIAUCSL) from the Bureau of Labor Statistics. The optional live FRED refresh can yield revised observations. Credit the original providers. The software license excludes third-party data, papers and slides.

## Citation

Snudden, Stephen. 2026. [BUMIDAS for Stata](https://github.com/SSEconomics/bumidas-stata), version 1.0.0. [Machine-readable citation](CITATION.cff).

For Bottom-Up MIDAS, please also cite Quinlan Lee and Stephen Snudden (2025), [Bottom-Up Mixed-Frequency Data Sampling (BUMIDAS)](https://doi.org/10.2139/ssrn.5312038). The authors developed the BUMIDAS methodology jointly. For aggregate MA specifications, see Foroni, Marcellino and Stevanovic (2019), [Mixed-frequency models with moving-average components](https://doi.org/10.1002/jae.2701). The command help files list additional method-specific references.

[Stephen Snudden](https://stephensnudden.com/) · [MIT license](LICENSE) · [Report an issue](https://github.com/SSEconomics/bumidas-stata/issues)
