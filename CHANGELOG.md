# Changelog

All notable changes to this project will be documented in this file.

The project follows [Semantic Versioning](https://semver.org/) where practical.

## [1.0.0] - 2026-12-20

- Unified the high- and low-frequency block syntax across all three estimators. Added separate observed calendars, period windows, common windows and aggregate moving-average order selection.
- Switched linear fits to scaled QR and nonlinear fits to Levenberg–Marquardt with an augmented QR solve. Fixed MA orders require a Schur margin above `1e-8`. Order searches exclude solutions below `1e-6`. Selected fits below `1e-4` trigger a warning. Positive-only searches exhausted by the screen can retry with interior starts. See `e(N_ma_excluded)` and `e(ma_retry)`.
- Added HC1 and calendar-aware Newey–West inference, standard errors for transformed weights, and guidance on multistep covariance, delayed publication and weakly identified weights.
- Added prediction contributions, saved training calendars and shared `estat weights`, `estat selection`, `estat diagnostics` and `estat accuracy`. See `help bumidas_postestimation`.
- Added frozen daily WTI, daily gasoline and monthly CPI inputs with fixed and BIC-selected BUMIDAS forecasts. Aligned both FX horizons to January 2000 through June 2025 and calibrated trading-day ratios before the first forecast.
- Added independent numerical references, timing and model-selection checks, plus a single release validation run for the package, installations, applications and both simulation designs.

### Migration from 0.2.0

| Previous syntax | Version 1.0.0 |
| --- | --- |
| `hftarget(x) hfpredictors(z) hfmax(4)` | `hf(x=1/4 z=0/4)` |
| `lfymax(2) lfpredictors(ip) lfxmax(3)` for y | `lf(y=0/2 ip=0/3)` |
| `search(none) hforders(2 4) lfyorder(2) lfxorders(1)` with corresponding blocks | `hf(x=2 z=4) lf(y=2 ip=1)` |
| `umidas y, hfpredictors(x) hfn(21) porder(1)` | `umidas y, hf(x) hfn(21) porder(1)` |
| `rmidas y, hfpredictors(x z) hfn(5 3) porders(1 2 1) method(step) steps(2)` | `rmidas y, hf(x=8 z=2) lf(y=1) method(step) steps(2)` |

- All three estimators share block syntax, explicit counts, period windows, independent searches, optional common windows, and fixed or selected aggregate MA orders. Fixed specifications need no search switch.
- `mfcollapse` adds `periods()`, count columns and block-specific metadata. The ratio for a nominal window is multiplied before rounding. The conventional p-order shorthand retains the n−1 rule. With count metadata, the implicit ratio now uses the marked training window, excluding its edges where possible. Version 0.2.0 used the ceiling saved from the collapse sample. This can change lag counts. Keep the count columns or supply `hfn()` explicitly to reproduce a fixed calibration.
- Explicit models include only the supplied blocks and the default constant. Stored orders report term counts in HF then LF order. Position zero in each HF history counts as one term.
- Full and forward searches report exclusions and refit on a common sample. Sequential MA selection holds the selected lag structure fixed. Joint selection scores all eligible MA orders for each visited structure.
- A shared Mata engine replaces the old nonlinear evaluator. Normalized kernels use centered log weights. The MA filter respects missing dates and the direct forecast horizon. Prediction uses the stored effective coefficients.
- The examples, help, application and simulation use the new interface. Run `do certify_all.do` from this directory to check your working copy.

## [0.2.0] - 2026-10-01

### Added
- Added `umidas` for unrestricted MIDAS estimation.
- Added `rmidas` for restricted MIDAS estimation.
- Added RMIDAS weight functions: Almon, step, Legendre, exponential Almon, and beta.
- Added postestimation support, help files, examples, and certification tests for `umidas` and `rmidas`.
- Added updated simulation and empirical application code.
- Added current paper and Stata Conference presentation materials under `conference/`.

### Changed
- Updated `bumidas` and `mfcollapse` examples and tests for v0.2.0.
- Updated the FX application to use the new `umidas` and `rmidas` commands.
- Standardized mixed-frequency lag conventions and clarified the distinction between the sampling ratio `hfn()` and the number of high-frequency terms.
- Improved documentation for model orders, forecast horizons, and RMIDAS weighting specifications.

### Fixed
- Corrected off-by-one handling in UMIDAS/RMIDAS application examples.
- Corrected multi-step low-frequency VAR forecast construction in the FX application.
- Improved numerical stability for nonlinear RMIDAS weights.

## [0.1.1] - 2026-09-27

### Changed

- Standardized all package files to version 0.1.1.
- Lowered the Stata version requirement from 18.0 to 11.0 to improve backward compatibility.
- Updated examples, tests, help files, and package metadata accordingly.

### Tested

- Verified successful installation and execution under Stata 14 and Stata 16.
- Confirmed continued operation under Stata 19.

## [0.1.0] - Initial release

### Added

- `bumidas` estimation command for Bottom-Up Mixed-Frequency Data Sampling regressions.
- Full-grid information-criterion model selection.
- Recursive forward block-order selection.
- Fixed-order estimation with `search(none)`.
- Support for required and optional high-frequency blocks.
- Support for multiple high-frequency target and predictor blocks.
- Low-frequency target and predictor lag selection.
- AIC, HQIC, and BIC model-selection criteria.
- Direct multi-step forecast horizons.
- Fixed regression controls.
- Compact estimation output and optional full regression display.
- Replay support.
- `predict` support for fitted values and residuals.
- Stored selected-order and recursive-search-path matrices.

- `mfcollapse` command for converting higher-frequency data to lower-frequency datasets while retaining within-period high-frequency observations.
- Support for daily, weekly, monthly, and quarterly frequency conversions.
- Automatic construction of high-frequency lag variables and within-period averages.
- Automatic inference of the typical number of high-frequency observations per lower-frequency period.
- Optional common observation anchor for multiple variables.

- Stata help files for `bumidas` and `mfcollapse`.
- Self-contained command examples.
- Deterministic certification tests for both commands.
- MIT License.
