# Certification

## Release validation

Start a fresh session with default Stata installation settings, save open work, change to the repository root and run **one command** on Stata 15 or later.

```stata
do validate_release.do
```

This clears memory between stages. It needs no network, FRED key or Python installation. It runs the local certification suite including the full offline inflation comparison, a clean install, an upgrade from 0.2.0, the VAR(1) and VAR(3) demonstrations and the complete expanding-window FX application. The FX loop estimates five models at each of 306 target dates for two horizons. It takes longer than certification alone.

- `validate_release.log` is the detailed run log. `certify_all.log` gives the certification transcript. Both can contain local paths. Keep them private.
- `validation_summary.txt` is the compact report for review. It records 53 input checksums, the inflation MSFEs and BIC counts on success, the six stage results and a second file check. Inspect this path-free file before attaching it to a release. An interrupted run has no final result.
- Look for `RESULT   PASS`. A failure or an incomplete run returns a nonzero code. A skipped upgrade is explicitly incomplete. Most failures allow later stages to run for diagnosis. Fix the first unexpected error in the relevant log before reviewing downstream errors.

The upgrade check reads the complete v0.2.0 checkout at `../Full current repo download/bumidas-stata-main`. Elsewhere, pass the previous checkout root as a quoted argument to `do validate_release.do`. It must contain `bumidas.pkg`, `stata.toc` and the original `stata/` files. No old code is bundled with v1. The check installs the older package in a newly created temporary directory, uninstalls that temporary copy, checks that the old evaluator is gone and installs v1. The clean check uses a second fresh directory. Each resolves all 16 files and runs all four commands. Each check temporarily maps `PLUS` to its own writable test directory. The driver restores the original directory mapping and ado-path after success or failure. It checks the actual `net query` destination separately, before each install and after cleanup. No user-installed package is uninstalled.

A missing or read-only default installation directory can prevent Stata from resetting a cached `net` destination. In that case the validator records a `SESSION NOTICE` in the log and summary. Restart Stata before installing packages. The notice is independent of the six test results. All other restoration errors count as failures. Use a fresh session after an interruption or before relying on a previous `net from` site.

## Certification only

Start a fresh Stata session, change to the repository root, and run `do certify_all.do`. Save open work first. The script runs the local files, saves `certify_all.log`, and returns a nonzero code if any group fails. The log shows the resolved ado-files and Stata file lengths and checksums for the package manifest, all 16 installed files, the runner, each certification group, both application scripts and all data and documentation used for validation. Compare these with the candidate files before tagging. If publishing the log, remove personal directory names from the public copy. Check the summary at the bottom and keep the full log for diagnosis. Expected errors are deliberately exercised.

| Group | Comparisons |
| --- | --- |
| `mfcollapse_test.do` | Daily, weekly and monthly calendars, missing schedules, period rounding, merged metadata and training-only inference |
| `bumidas_test.do` | Exhaustive manual AIC/BIC/HQIC comparisons, recursive path, controls, exclusions, forecasts and errors |
| `umidas_test.do` | Direct OLS, equal unrestricted designs, period grids, common windows, conventional orders and short samples |
| `rmidas_test.do` | Almon, step and Legendre regression benchmarks, normalized shapes, effective coefficients and invalid restrictions |
| `ma_test.do` | All three estimators, sequential and joint counts, horizon two, forecast-origin timing, missing dates, invertibility and nonunit increments |
| `solver_test.do` | Scaled QR, the delayed MA warning and exclusion thresholds, fixed orders, optional and positive-only searches, recovery, exhausted ranges and recursive joint refits with HAC |
| `reference_test.do` | Deterministic coefficients, standard errors, RSS, BIC, selected orders, residuals, forecasts and kernel weights against independent Python calculations |
| `vce_test.do` | HC1 and Bartlett HAC against `regress` and `newey`, lag zero, invalid requests and unchanged selected fits |
| `inference_test.do` | 212 numerical checks on beta and exponential Almon with MA, a nonunit time increment, sample gaps and coefficient transformations |
| `postestimation_test.do` | Contribution identities, out-of-sample timing, comparisons, saved models, direct tests of restrictions, 20-candidate cap, path, roots and graph rendering with `nodraw` |
| `timing_test.do` | Weekly quotes on daily dates, duplicate weeks, release across a month boundary, and forecasts after perturbing unavailable raw and LF observations at horizons 1, 3 and 12 |
| `comparison_test.do` | Held-out OLS predictions, matched MSFE, enumeration of 252 count pairs and four independent or two linked period pairs, every greedy step, and sequential and joint MA choices versus 27 fixed models |
| `advisory_test.do` | Actual printed output with each covariance choice for all three estimators, unidentified normalized shapes and a feasible step restriction |
| `examples/*_example.do` | Four synthetic workflows, including separate daily and weekly gasoline examples |
| `applications/fx_example.do check` | Same application code and workbook as the full exercise, including training-window ceilings, target dates, and all five forecasts at the first and last target for each horizon, with 12 numerical comparisons |
| `applications/inflation_example.do check` | Frozen daily prices and monthly CPI, 484 BIC candidates at each horizon, 157 matched targets, 15 MSFEs and 30 endpoint forecasts |

The suite runs 19 groups on Stata 15 or newer, 18 on versions 12–14 and 17 on version 11, plus the loading check. The FX endpoint test requires Excel import. The inflation example uses Stata 15 syntax. These are intended code paths. Development certification has used Stata 19.5. A version declaration alone does not establish compatibility.

`certify_all.do` does not install packages. It runs the FX endpoints, while `validate_release.do` also runs the full FX comparison. The optional FRED refresh is separate and changes with the online vintage. For the two standalone simulation designs run `do simulations/bumidas_simulation.do 1` and `do simulations/bumidas_simulation.do 3`. Each design uses 150 estimation periods and 50 forecast targets. The two hand-built regressions must agree with the corresponding UMIDAS and RMIDAS predictions.

The solver tests use a two-pulse series with known optimum RSS of one and explicit short series with competing local solutions. They verify that the selected model, refitted coefficients, residuals, reported counts and rankings agree. The exhausted positive range deliberately returns error 198. The successful retry must exclude the original boundary solution even in the final refit.

The 12 CAD/USD endpoint references are percentage changes computed independently using least squares without an intercept. For each horizon h and origin T, the fixed bottom-up equation uses the two most recent suffix-zero changes (one per market) and a response relative to the exchange rate at the close of T. For UMIDAS and Almon use a response relative to the monthly average at T, its h-lag and 21 WTI slots. Quadratic Almon uses sums weighted by 1, j and j squared for j from 1 through 21. Use training targets through T and compare predictions before conversion to levels. Recheck the reference values if updating the workbook.

## Optional independent checks

Run `python tests/application_reference.py` from the root with NumPy, pandas and openpyxl. It reads the shipped CSVs and workbook, calculates each unrestricted and polynomial regression independently, and checks the 45 inflation and 12 FX reference values in the Stata scripts. The BIC comparison uses the common training sample of the largest model. See [application notes](../applications/README.md) for the definitions and reference table.

Run `python tests/inference_reference.py` to check the additional nonlinear fixtures. It uses numerical differentiation, an independent delayed-innovation calculation and a dense calendar-based Bartlett kernel. The checked-in Stata tests run without Python. The `--write` option regenerates `inference_test.do` for reviewed model changes.

From the root, run `python tests/reference.py` with NumPy and SciPy. This recomputes 55 expected values using numerical differentiation, nonlinear least squares and a transfer-function filter. It compares those values with the literals in `reference_test.do`. The Stata suite compares the actual ado results with the same values. Running the Python script alone does not execute Stata.

Use `python tests/reference.py --write` only to refresh the fixture after an intentional change to the model or test design. Review the numerical differences before accepting them.
