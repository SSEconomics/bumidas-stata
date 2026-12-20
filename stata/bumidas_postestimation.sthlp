{smcl}
{* *! version 1.0.0 20dec2026}{...}
{vieweralsosee "bumidas" "help bumidas"}{...}
{vieweralsosee "umidas" "help umidas"}{...}
{vieweralsosee "rmidas" "help rmidas"}{...}
{vieweralsosee "mfcollapse" "help mfcollapse"}{...}
{vieweralsosee "estat" "help estat"}{...}
{viewerjumpto "Prediction" "bumidas_postestimation##predict"}{...}
{viewerjumpto "Weights" "bumidas_postestimation##weights"}{...}
{viewerjumpto "Selection" "bumidas_postestimation##selection"}{...}
{viewerjumpto "Diagnostics" "bumidas_postestimation##diagnostics"}{...}
{viewerjumpto "Accuracy" "bumidas_postestimation##accuracy"}{...}
{viewerjumpto "Covariance" "bumidas_postestimation##vce"}{...}
{viewerjumpto "Worked example" "bumidas_postestimation##example"}{...}
{viewerjumpto "Stored results" "bumidas_postestimation##results"}{...}

{title:Title}

{phang}
{bf:BUMIDAS postestimation} {hline 2} Forecast evaluation, decomposition and inference

{title:Description}

{pstd}
These commands follow {help bumidas}, {help umidas} and {help rmidas}.
Each fit describes one low-frequency outcome at one direct horizon.
The time variable dates the target. For target s and horizon h, the origin
is s-h in units of the {help tsset} increment. A high-frequency (HF)
observation with suffix 0 is the latest observation at that origin.

{synoptset 27 tabbed}{...}
{synopthdr:command}
{synoptline}
{synopt:{help bumidas_postestimation##predict:predict}}create conditional forecasts, innovations or block contributions{p_end}
{synopt:{help bumidas_postestimation##weights:estat weights}}tabulate or plot coefficients on the original HF observations{p_end}
{synopt:{help bumidas_postestimation##selection:estat selection}}compare visited specifications and inspect the search path{p_end}
{synopt:{help bumidas_postestimation##diagnostics:estat diagnostics}}inspect final convergence, weight identification and MA roots{p_end}
{synopt:{help bumidas_postestimation##accuracy:estat accuracy}}compare forecast errors on matched dates{p_end}
{synopt:{help estat ic:estat ic}}AIC and BIC for the fitted equation{p_end}
{synopt:{help estat vce:estat vce}}reported covariance matrix{p_end}
{synopt:{help estimates:estimates}}store, restore, save or compare fitted models{p_end}
{synopt:{help test:test}, {help testparm:testparm}}linear restrictions on posted coefficients{p_end}
{synopt:{help lincom:lincom}, {help nlcom:nlcom}}linear or nonlinear combinations{p_end}
{synopt:{help testnl:testnl}}nonlinear restrictions on estimated parameters{p_end}
{synoptline}

{pstd}
See {help bumidas_postestimation##example:Worked example} for a complete do-file.
The four MIDAS {cmd:estat} commands use stored estimates. They do not refit
the regression or choose a new specification. Copy {cmd:r()} results before
running another r-class command. Use {cmd:matrix list e(b)} for parameter names.

{marker predict}{...}
{title:Prediction and contributions}

{p 8 16 2}
{cmd:predict} {dtype} {newvar} {ifin} [{cmd:,}
{opt xb} | {opt r:esiduals} | {opt struct:ural} | {opt contr:ibution(part)}]

{synoptset 31}{...}
{synopthdr:statistic}
{synoptline}
{synopt:{cmd:xb}}conditional prediction including the MA component, the default{p_end}
{synopt:{cmd:residuals}}observed outcome minus {cmd:xb}{p_end}
{synopt:{cmd:structural}}regression prediction excluding the MA contribution{p_end}
{synopt:{cmd:contribution(hf oil)}}sum of fitted effects of the oil observations at the origin{p_end}
{synopt:{cmd:contribution(lf infl)}}sum of fitted effects of the included inflation terms{p_end}
{synopt:{cmd:contribution(controls)}}combined contribution of all expanded fixed controls{p_end}
{synopt:{cmd:contribution(constant)}}fitted intercept, zero with {cmd:noconstant}{p_end}
{synopt:{cmd:contribution(ma)}}sum of the eligible lagged innovations times their coefficients{p_end}
{synoptline}

{pstd}
Specify the stub or variable as supplied at estimation. Name matching is
case sensitive. A declared block selected at zero contributes zero wherever
the regression part is available. An unknown block is an error. A model
without MA terms returns zero for its MA contribution. Keep the regressors,
controls and time settings used at estimation. Use {cmd:double} to limit
rounding error when adding components.

{pstd}
For each selected block, the contribution is its observed regressor vector
times its effective coefficient vector. Add all HF and LF contributions,
controls and the intercept to obtain {cmd:structural}. Add the MA contribution
to obtain {cmd:xb}. These are accounting contributions. A change in a regressor
can also alter future innovations. A contribution does not measure a causal effect.

{pstd}
With {cmd:horizon(3) ma(2)}, April's forecast uses innovations for January
and December in that same three-step equation. The recursion initializes
unavailable innovations at zero. Within the training period it updates on the
original selected dates. After the last training date, observed outcomes and
available predictions update the filter for later origins. {cmd:if} and
{cmd:in} restrict the output after filtering. A missing future outcome permits
a prediction if the required history is available.

{pstd}
To issue several forecasts from a single origin, fit one equation per horizon
using a common cutoff. Supply only controls known at issuance. Align releases
and vintage information before estimation. For an expanding window, refit
at each origin. {help tsappend} can add the future target rows.

{pstd}{bf:When the outcome is published late}{p_end}

{pstd}
At origin T, estimate only through the last published target. For a
one-month delay, form separate LF regressors such as {cmd:gen known=L.y}.
Use {cmd:lf(known=1)} so the first LF term is y at T-1. With positive
MA orders, the forecast for T+h would ordinarily use the innovation for T.
A restriction on {cmd:predict} alone leaves y at T visible to the filter.
Rebuild each origin's dataset with unavailable outcomes missing. For example,
with existing monthly data, all HF inputs available through December and
one fixed December origin, run the following inside a do-file.

{p 4 8 2}{cmd:preserve}{p_end}
{p 4 8 2}{cmd:local T = tm(2020m12)}{p_end}
{p 4 8 2}{cmd:tsset date}{p_end}
{p 4 8 2}{cmd:replace y = . if date>=`T'}{p_end}
{p 4 8 2}{cmd:generate double known = L.y}{p_end}
{p 4 8 2}{cmd:bumidas y if date<`T', hf(oil=2) lf(known=1) ///}{p_end}
{p 8 12 2}{cmd:horizon(3) ma(0/2) vce(hac nwest 3)}{p_end}
{p 4 8 2}{cmd:predict double f if date==`T'+3}{p_end}
{p 4 8 2}{cmd:list date f if date==`T'+3, noobs}{p_end}
{p 4 8 2}{cmd:restore}{p_end}

{pstd}
Here the December innovation contributes zero. An eligible November
innovation is available at order two. Zero initialization is a filter
convention. It does not estimate the missing outcome. The estimation
equation still uses innovations starting at the original horizon h.
Zeroing an unavailable term at issuance is a plug-in approximation.
A model estimated with a longer reporting delay can yield different
coefficients and forecasts. Also compare a
specification without MA terms. For repeated forecasts save the prediction
before restoring, then match predictions to released evaluation outcomes.

{pstd}{bf:Retrieving saved estimates}

{pstd}
{help estimates save:estimates save} retains the fitted parameters and
{cmd:e(calendar)}, a two-column matrix of consecutive training runs. Keep
the data separately. After {help estimates use:estimates use}, restore the
original variables, history and time declaration. The MA prediction checks
for missing training dates and inputs and checks the reconstructed training
RSS against the saved RSS. A history that fails these checks requires the
original data or a refit. This check cannot identify every data revision.
Stata can clear {cmd:e(sample)} when loading estimates from disk. Restore
the original sample with {help estimates esample:estimates esample} before
relying on it for other commands. Save a byte indicator before leaving the
estimation session if needed.

{marker weights}{...}
{title:Effective and cumulative weights}

{p 8 16 2}
{cmd:estat weights} [{cmd:,} {opt hf(stub)} {opt cum:ulative}
{opt normalized} {opt l:evel(#)} {opt comp:are(name)} {opt graph}
{opt noci} {it:graph_options}]

{pstd}
Each row corresponds to a suffix, starting at zero. Effective coefficients
multiply the observed variables. The cumulative column through suffix j is
the sum of coefficients for observations 0 through j. It is the change in
the regression prediction for a one-unit increase in every one of those
inputs, holding the other inputs and the innovation state fixed.

{phang}
{opt hf(stub)} selects a single HF block. Omit it for all active blocks.
Blocks can have different lengths. Block numbers index the original
{cmd:e(hf)} list. A day in one block need not match a week in another.

{phang}
{opt cumulative} displays the cumulative estimate and its uncertainty in
the main columns and plots the cumulative series. Both forms are returned.

{phang}
{opt normalized} reports the unit-sum shares for {cmd:method(beta)} and
{cmd:method(expalmon)}. It removes the fitted scale. The last cumulative
share is one by construction and has zero standard error.

{phang}
{opt level(#)} sets the pointwise confidence level. The default follows
{help level:set level}. Standard errors use the fitted covariance and the
derivatives of each coefficient with respect to the full parameter vector.
For a cumulative coefficient, the derivative is the sum of the individual
derivatives. This includes all cross-covariances. For a normalized kernel,
the effective weight equals scale times share, so the derivative includes
both scale and shape. Confidence limits use residual degrees of freedom.
Intervals are conditional on the selected specification. They are pointwise,
and intervals for shares may extend outside [0,1].

{phang}
{opt compare(name)} adds the corresponding weights from {help estimates store}
without changing the current estimates. Models must use the same outcome,
clock, increment, target dates and horizon. Supply {cmd:hf()} if HF lists
differ. The chosen block must be active in both models. Each curve retains
its own support. Verify identical units, transformations, vintage and
suffix convention in the two datasets. This is a descriptive comparison.

{phang}
{opt graph} draws separate panels with a zero line and pointwise intervals.
{opt noci} hides the intervals. Supply {help twoway_options:graph options}
such as {cmd:name(g, replace)} with {cmd:graph}. Use {help graph export}
to save the displayed graph.

{pstd}
{cmd:r(table)} has columns {cmd:block lag estimate se lo hi cumulative cumse cumlo cumhi}.
{cmd:r(comparison)} has the same layout if requested. {cmd:r(hf)} lists
the block names and {cmd:r(level)} gives the confidence level.

{marker selection}{...}
{title:Inspecting model selection}

{p 8 16 2}
{cmd:estat selection} [{cmd:,} {opt top(#)} [{opt lagstage} | {opt path}]
{opt graph} {it:graph_options}]

{pstd}
The order table compares requested ceilings, feasible ceilings and the
selected counts in the order shown by {cmd:e(order_names)}. The candidate
table shows term counts, MA order, number of estimated coefficients K,
criterion and difference from the best criterion in the displayed stage.
Smaller IC is preferred. Scores only have a common interpretation for the
same outcome and target dates.

{phang}
{opt top(#)} requests 1 to 20 ranked candidates, default 20. The estimator
retains up to 20 distinct eligible candidates per stage. This bounds
memory use on large grids. A fixed fit has one row. For recursive search,
the leading visited models need not be the best models on the full grid.

{phang}
{opt lagstage} requests the initial MA(0) lag search when MA orders were
selected sequentially. The default table then compares the permitted MA
orders at the selected block counts. A positive lower bound excludes MA(0)
from this final stage. Joint selection uses one table.

{phang}
{opt path} requests all accepted steps of a recursive search. This reports
the lag search before a separate MA stage. Its final IC may differ from
{cmd:e(icvalue)}. {cmd:top()} does not truncate this path.

{phang}
{opt graph} plots the IC difference against rank, or the criterion against
accepted step for {cmd:path}. A graph of ranks describes the retained
candidates only. Specify {cmd:trace} during estimation for a complete
record of the models visited and the reasons for exclusion.

{pstd}
{cmd:r(table)} contains the displayed candidates or path. {cmd:r(orders)}
contains requested, feasible and selected counts when blocks were specified.
{cmd:r(N_models)} counts eligible scored candidates. {cmd:r(N_skipped)}
counts preliminary exclusions, infeasible designs, linear rank or variance
failures, unsuccessful nonlinear fits and MA boundary exclusions.

{pstd}
Both {cmd:estat selection} and {cmd:estat diagnostics} return the following
search diagnostics. Counts exclude the final refit.

{p2colset 5 28 30 2}{...}
{synoptline}
{p2col:{cmd:r(N_ma_excluded)}}candidates excluded by the 1e-6 MA margin rule before IC ranking{p_end}
{p2col:{cmd:r(N_ma_rejected)}}noninvertible trial steps during optimization, including steps in successful fits{p_end}
{p2col:{cmd:r(N_ma_near)}}scored candidates with a Schur margin below 1e-4{p_end}
{p2col:{cmd:r(ma_retry)}}1 if a positive-order range required a second pass{p_end}
{synoptline}
{p2colreset}{...}

{pstd}
Only {cmd:r(N_ma_excluded)} among these counters contributes to
{cmd:r(N_skipped)}. If a second pass was needed, counts, shortlists and
the path refer to that pass only. Use {cmd:trace} during estimation to see
both passes. A zero-order lag stage remains visible with {cmd:lagstage}
even if the final order must be positive.

{marker diagnostics}{...}
{title:Convergence, shapes and delayed MA roots}

{p 8 16 2}
{cmd:estat diagnostics} [{cmd:,} {opt roots} {opt graph} {it:graph_options}]

{pstd}
The report shows the final solver, covariance type, rank, convergence and
the maximum absolute normalized gradient. For nonlinear fits it also gives
the number of starts tried and usable, the chosen start and its iterations.
{cmd:qr} identifies scaled QR least squares. {cmd:qr_lm} identifies
Levenberg-Marquardt with a scaled augmented QR solve at each step.
The gradient divides each innovation-Jacobian column by its Euclidean norm,
then computes the largest absolute inner product with the innovation vector
divided by its norm. Values above 1e-4 prompt a warning. This is a numerical
diagnostic. Convergence alone cannot establish a global minimum.

{pstd}
Normalized weight models report the scale, smallest and largest shares
and a warning for each active block. A share above .999, a share below
1e-14 or an absolute scale below 1e-8 can indicate very concentrated
weights or weak identification. Inspect the profile and compare nearby
specifications before interpreting the coefficient intervals. A profile
concentrated on one observation can leave very little information about
shape. Compare the latest observations unrestricted, a shorter window or
linear restrictions. See {help rmidas##diagnostics:RMIDAS diagnostics}.

{pstd}
With positive MA order q and horizon h the polynomial is
1 + theta_1 z^h + ... + theta_q z^(h+q-1). Missing intermediate powers
have zero coefficients. The minimum Schur margin is the smallest value of
one minus the absolute reflection coefficient during the step-down recursion.
All fits require each margin to exceed 1e-8. A selected margin below 1e-4
triggers an advisory. Check sensitivity to the MA order and presample
innovations. A fixed order is preserved even when the warning appears.

{pstd}
A range of MA orders adds a selection rule. If the best converged start
for a candidate has a margin below 1e-6, the candidate cannot enter the
IC ranking. When the range requires a positive order and this exclusion
leaves no eligible fit, a second pass applies the 1e-6 screen to each
start before selecting the lowest eligible RSS. An empty final set causes
error 198. The screen uses reflection coefficients. No fixed minimum
distance of the roots from the unit circle is imposed beyond invertibility.

{phang}
{opt roots} reports real and imaginary parts and moduli, followed by the
corresponding inverse roots. Finite roots of an invertible polynomial lie
outside the unit circle. {opt graph} plots the inverse roots, which should
lie inside it. A zero inverse root represents a root at infinity. Explicit
tables and plots support degree up to 512. For larger polynomials, the
Schur check still applies. The minimum modulus is available in closed form
for MA(1) and otherwise omitted beyond that degree. MA(0) has no roots.

{pstd}
{cmd:r(gradient)}, {cmd:r(rank)}, {cmd:r(ma)}, {cmd:r(margin)},
{cmd:r(minroot)}, {cmd:r(near_boundary)} and {cmd:r(shape_warning)} hold
the main diagnostics. {cmd:r(shape)} contains the normalized block report
when applicable. {cmd:r(roots)} contains the six root columns when requested
for positive q.

{marker accuracy}{...}
{title:Evaluating forecasts}

{p 8 16 2}
{cmd:estat accuracy} {ifin} [{cmd:,} {opt bench:mark(varname)}
{opt insample} {opt graph} {it:graph_options}]

{pstd}
Default evaluation starts h time increments after the last target used for
estimation. This ensures that the first evaluation origin is at or after the
cutoff. For a three-month forecast estimated through December, March is the
first eligible target. Pre-cutoff holes and the two intervening targets do
not count as held-out forecasts. {cmd:if} and {cmd:in} refer to target rows.

{phang}
{opt benchmark(varname)} supplies an existing forecast aligned to each
target row. Use the same horizon and information at the origin. The command
cannot verify the benchmark's information set. With a publication delay,
restrict the first scored target explicitly to the first feasible issuance
date plus h. The automatic cutoff uses the last fitted target date. Rows missing
the actual, the conditional prediction or the supplied benchmark are excluded
from both rows of the comparison. To compare several estimated models, use
one common evaluation indicator for all of them.

{phang}
{opt insample} evaluates the rows selected by {cmd:e(sample)}. This requires
the original sample indicator. In-sample errors describe fit. They cannot
establish predictive accuracy outside the training period.

{phang}
{opt graph} plots observed and predicted outcomes without a benchmark.
With a benchmark it plots the running sum of benchmark squared error minus
model squared error on matched dates. A rising segment indicates a gain.

{pstd}
Define errors as actual minus prediction. {cmd:r(table)} reports N, mean
error, mean squared forecast error, its square root and mean absolute error.
The last two columns are model MSFE divided by benchmark MSFE and one minus
this ratio. The latter is reported only for out-of-sample evaluations. Both
relative measures are missing with no benchmark or a zero benchmark MSFE.
No significance test is implied. Overlapping horizons can induce dependence
in forecast errors.

{pstd}
{cmd:r(N_requested)} is the number of requested rows. {cmd:r(N_excluded)}
counts rows outside the chosen window. {cmd:r(N_eligible)} counts eligible
rows before matching and {cmd:r(N_missing)} counts those lost to missing
values. {cmd:r(N)}, {cmd:r(first)} and {cmd:r(last)} refer to the matched
sample. {cmd:r(me)}, {cmd:r(msfe)}, {cmd:r(rmsfe)}, {cmd:r(mae)},
{cmd:r(relative)} and {cmd:r(r2_oos)} contain the model's statistics.

{marker vce}{...}
{title:Covariance estimation}

{pstd}
Specify the covariance option at estimation. It changes inference for the
final model and leaves the coefficient estimates, information criteria,
search, and forecasts unchanged.

{phang}
{cmd:vce(conventional)} is the default. Let J be the Jacobian of conditional
innovations u, N the estimation sample size and k the number of parameters.
The conventional covariance is RSS/(N-k) times inv(J'J). It assumes
homoskedastic, uncorrelated innovations.

{phang}
{cmd:vce(robust)} uses the HC1 sandwich. Let P = inv(J'J) J'. Define a_t
as column t of P times u_t. The covariance equals N/(N-k) times the sum of
a_t a_t'. The calculation uses a scaled QR inverse. For nonlinear least
squares, J includes the weight derivatives and the delayed MA recursion.
The bread uses the Gauss-Newton approximation under a correctly specified
conditional mean.

{phang}
{cmd:vce(hac nwest #)} adds the Bartlett-weighted lagged cross-products
a_t a_(t-j)' and their transposes before applying the same correction.
For maximum lag L the weights are 1-j/(L+1) for j from 1 to L. Use an
integer in 0,...,N-1. Lag zero gives HC1. A lag is one declared time
increment. Only pairs with exactly that separation enter. Missing time
slots are never compressed. Choose the bandwidth for the dependence in
the data and forecast horizon. The MA order and HAC bandwidth play separate roles.

{pstd}
All covariance estimates condition on the selected model. Robust and HAC
options do not adjust for model selection, near-boundary solutions, weak
identification or changes in the forecasting relationship. For restricted
nonlinear models, use caution with inference on shape parameters when the
corresponding scale is near zero.

{pstd}
Direct forecasts at h greater than one can share shocks across successive
origins. Conventional and HC1 standard errors omit serial cross-products.
The command displays a reminder at these horizons with either estimator or
with HAC lag zero. For an overlapping h-step design, h-1 is a starting point
for the maximum lag. Consider longer dependence, the Bartlett weights, the
available sample and sensitivity to bandwidth. For example, at h=3 compare
{cmd:vce(hac nwest 2)} and {cmd:vce(hac nwest 4)}. Specifying {cmd:ma()}
does not guarantee uncorrelated innovations.

{marker example}{...}
{title:Worked example}

{pstd}
Run from an empty dataset. These synthetic variables already represent
aligned HF observations. See {help mfcollapse} for construction from dated data.

{p 4 8 2}{cmd:set seed 19029}{p_end}
{p 4 8 2}{cmd:set obs 240}{p_end}
{p 4 8 2}{cmd:generate long t = _n}{p_end}
{p 4 8 2}{cmd:tsset t}{p_end}
{p 4 8 2}{cmd:forvalues j=0/5 {c -(}}{p_end}
{p 8 12 2}{cmd:generate double oil`j' = rnormal()}{p_end}
{p 4 8 2}{cmd:{c )-}}{p_end}
{p 4 8 2}{cmd:generate double infl = .2 + .6*L2.oil0 + .2*L2.oil1 + rnormal()}{p_end}

{pstd}
Store an unrestricted model and a direct benchmark at the same horizon.

{p 4 8 2}{cmd:regress infl L2.infl if t<=180}{p_end}
{p 4 8 2}{cmd:predict double ar2}{p_end}
{p 4 8 2}{cmd:umidas infl if t<=180, hf(oil=6) lf(infl=1) horizon(2) vce(hac nwest 3)}{p_end}
{p 4 8 2}{cmd:estimates store free}{p_end}
{p 4 8 2}{cmd:test L2.oil1 L2.oil2 L2.oil3 L2.oil4 L2.oil5}{p_end}
{p 4 8 2}{cmd:test (L2.oil0=L2.oil1) (L2.oil1=L2.oil2)}{p_end}

{pstd}
The first Wald test asks whether observations older than the latest add
information conditional on the other regressors. The second tests equal
coefficients for the three latest observations. Use prespecified blocks
for these tests. Compare a restricted model and evaluate its forecasts.

{p 4 8 2}{cmd:rmidas infl if t<=180, hf(oil=6) lf(infl=1) horizon(2) ///}{p_end}
{p 8 12 2}{cmd:method(almon) degree(2) ma(0/1) vce(hac nwest 3)}{p_end}
{p 4 8 2}{cmd:estat selection}{p_end}
{p 4 8 2}{cmd:estat diagnostics, roots}{p_end}
{p 4 8 2}{cmd:estat weights, hf(oil) compare(free) graph}{p_end}
{p 4 8 2}{cmd:predict double oilpart, contribution(hf oil)}{p_end}
{p 4 8 2}{cmd:predict double mapart, contribution(ma)}{p_end}
{p 4 8 2}{cmd:predict double f2}{p_end}
{p 4 8 2}{cmd:estat accuracy if t>=182, benchmark(ar2) graph}{p_end}

{marker results}{...}
{title:Additional estimation results}

{pstd}
The commands retain the covariance type in {cmd:e(vce)} and the model-based
matrix in {cmd:e(V_modelbased)} when using a sandwich. HAC also records
{cmd:e(kernel)} and {cmd:e(hac_lag)}. {cmd:e(V)} always contains the selected
covariance. {cmd:e(first)}, {cmd:e(last)} and {cmd:e(calendar)} identify
the estimation dates. {cmd:e(selection_table)} holds the final shortlist,
{cmd:e(lagtable)} holds the initial sequential shortlist and {cmd:e(path)}
holds the accepted recursive path. The stored shortlists omit the displayed
difference column.

{pstd}
{cmd:e(N_precluded)}, {cmd:e(N_infeasible)}, {cmd:e(N_rank)},
{cmd:e(N_failed)} and {cmd:e(N_ma_excluded)} partition {cmd:e(N_skipped)}.
{cmd:e(ma_retry)}, {cmd:e(N_ma_rejected)} and {cmd:e(N_ma_near)} have the
same meanings as the corresponding results in {cmd:r()} above.
{cmd:e(solver)},
{cmd:e(N_starts)}, {cmd:e(N_valid)}, {cmd:e(start)}, {cmd:e(iterations)}
and {cmd:e(gradient)} describe the chosen fit. Linear fits use zero starts
and iterations. {cmd:e(ma_margin)}, {cmd:e(ma_minroot)} and
{cmd:e(near_boundary)} describe the selected MA filter.
{cmd:e(estat_cmd)} specifies the shared postestimation handler.

{title:References}

{phang}
White, H. 1980. A heteroskedasticity-consistent covariance matrix estimator
and a direct test for heteroskedasticity. {it:Econometrica} 48(4), 817-838.
{browse "https://doi.org/10.2307/1912934":doi:10.2307/1912934}.

{phang}
Newey, W. K., and K. D. West. 1987. A simple, positive semi-definite,
heteroskedasticity and autocorrelation consistent covariance matrix.
{it:Econometrica} 55(3), 703-708.
{browse "https://doi.org/10.2307/1913610":doi:10.2307/1913610}.

{title:Also see}

{psee}
{help bumidas}, {help umidas}, {help rmidas}, {help mfcollapse},
{help predict}, {help newey}, {help estimates}, {help test}, {help nlcom}
{p_end}
