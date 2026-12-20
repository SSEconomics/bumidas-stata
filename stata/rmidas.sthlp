{smcl}
{* *! version 1.0.0 20dec2026}{...}
{vieweralsosee "mfcollapse" "help mfcollapse"}{...}
{vieweralsosee "bumidas" "help bumidas"}{...}
{vieweralsosee "umidas" "help umidas"}{...}
{vieweralsosee "BUMIDAS postestimation" "help bumidas_postestimation"}{...}
{vieweralsosee "tsset" "help tsset"}{...}
{vieweralsosee "regress" "help regress"}{...}
{viewerjumpto "Description" "rmidas##description"}{...}
{viewerjumpto "Quick start" "rmidas##quickstart"}{...}
{viewerjumpto "Syntax" "rmidas##syntax"}{...}
{viewerjumpto "Options" "rmidas##options"}{...}
{viewerjumpto "Counts and windows" "rmidas##blocks"}{...}
{viewerjumpto "Weight families" "rmidas##weights"}{...}
{viewerjumpto "Forecast timing" "rmidas##timing"}{...}
{viewerjumpto "Moving-average terms" "rmidas##ma"}{...}
{viewerjumpto "Search and sample" "rmidas##search"}{...}
{viewerjumpto "Examples" "rmidas##examples"}{...}
{viewerjumpto "Postestimation" "rmidas##postestimation"}{...}
{viewerjumpto "Stored results" "rmidas##results"}{...}
{viewerjumpto "Diagnostics" "rmidas##diagnostics"}{...}
{viewerjumpto "Methods and formulas" "rmidas##methods"}{...}
{viewerjumpto "References and citation" "rmidas##references"}{...}

{title:Title}

{phang}
{bf:rmidas} {hline 2} Restricted MIDAS regression and lag selection

{pstd}
{help rmidas##description:Description}   {help rmidas##quickstart:Quick start}   {help rmidas##syntax:Syntax}{break}
{help rmidas##options:Options}   {help rmidas##blocks:Counts and windows}   {help rmidas##weights:Weight families}{break}
{help rmidas##timing:Forecast timing}   {help rmidas##ma:Moving-average terms}   {help rmidas##search:Search and sample}{break}
{help rmidas##examples:Examples}   {help rmidas##postestimation:Postestimation}   {help rmidas##results:Stored results}{break}
{help rmidas##diagnostics:Diagnostics}   {help rmidas##methods:Methods and formulas}   {help rmidas##references:References and citation}{p_end}

{marker description}{...}
{title:Description}

{pstd}
Use {cmd:rmidas} to forecast a low-frequency (LF) outcome with a small set of
coefficients describing the weights on each high-frequency (HF) history. For
example, a quadratic Almon polynomial uses three coefficients for 22 daily
observations. LF terms and controls remain unrestricted.

{pstd}
Choose one weighting family per regression. Each active HF block has its own
parameters and may have a different length. Use {cmd:e(weights)} for effects on
the original HF observations. The coefficient table reports the underlying
parameters.

{pstd}
Estimate one equation for each outcome and positive forecast horizon. Use
{help tsset} for a single time series with one row per LF date. Prepare the
transformations, release dates and data vintages before fitting the model.

{pstd}
Use {help umidas} for unrestricted coefficients with the same order convention
or {help bumidas} to start with the latest observation of each series. See
{help mfcollapse} to construct the blocks.

{marker quickstart}{...}
{title:Quick start}

{pstd}
Assume monthly data declared with {help tsset}. In these illustrations all
inputs are known at the origin. For delayed series see
{help rmidas##timing:Forecast timing}. The target is {cmd:inflation}.
Industrial production is {cmd:ip}. Daily oil observations start with {cmd:oil0}
and {cmd:oil1}. In this separate weekly retail gasoline illustration,
observations start with {cmd:gas0} and
{cmd:gas1}. Suffix 0 is the latest value. Preserve each weekly quote on
its observed or released {cmd:%td} date. The main inflation application
instead uses daily gasoline spot prices and daily oil. Estimate both ratios
on their own calendars for that application. For a complete example starting with
an empty dataset, see {help rmidas##examples:Examples}.

{pstd}
Fit two steps for each predictor, using two oil observations and four gasoline
observations.

{p 4 8 2}{cmd:rmidas inflation, hf(oil=2 gas=4) lf(inflation=2 ip=1) ///}{p_end}
{p 8 12 2}{cmd:method(step) steps(2)}{p_end}

{pstd}
Fit quadratic Almon weights over two nominal months.

{p 4 8 2}{cmd:rmidas inflation, hf(oil=2p gas=2p) hfn(21.7 4.33) ///}{p_end}
{p 8 12 2}{cmd:method(almon) degree(2)}{p_end}

{pstd}
Fit normalized beta weights and select the MA order.

{p 4 8 2}{cmd:rmidas inflation, hf(oil=8) lf(inflation=1) method(beta) ma(0/1)}{p_end}
{p 4 8 2}{cmd:matrix list e(weights)}{p_end}

{marker syntax}{...}
{title:Syntax}

{p 8 16 2}
{cmd:rmidas} {depvar} {ifin}{cmd:,} {opt hf(blocks)} {opt method(name)} [{it:options}]

{pstd}
Replay results from the most recent estimation with

{p 8 16 2}
{cmd:rmidas} [{cmd:,} {opt reg:ression} {opt l:evel(#)}]

{synoptset 23 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{synopt:{opt hf(blocks)}}HF stubs and term counts (required){p_end}
{synopt:{opt lf(blocks)}}LF variables and term counts{p_end}
{synopt:{opt hfn(numlist)}}observations per LF period, by HF block{p_end}
{synopt:{opt common}}link the varying whole-period windows{p_end}
{synopt:{opt porder(#)}}conventional order for bare stubs, default 1{p_end}
{synopt:{opt horizon(#)}}direct forecast horizon, default 1{p_end}
{synopt:{opt controls(varlist)}}include fixed regressors at the specified dates{p_end}
{synopt:{opt nocon:stant}}suppress the intercept{p_end}
{syntab:HF weights}
{synopt:{opt method(name)}}almon, legendre, step, expalmon or beta (required){p_end}
{synopt:{opt deg:ree(#)}}polynomial degree, default 2 for almon and 3 for legendre{p_end}
{synopt:{opt steps(#)}}number of steps for step weights, default 3{p_end}
{syntab:Selection}
{synopt:{opt ma(spec)}}fix or select the MA order, default {cmd:ma(0)}{p_end}
{synopt:{opt search(name)}}{cmd:full} (default) or {cmd:recursive} lag search{p_end}
{synopt:{opt ic(name)}}{cmd:bic} (default), {cmd:aic} or {cmd:hqic}{p_end}
{syntab:Inference}
{synopt:{opt vce(vcetype)}}{cmd:conventional} (default), {cmd:robust} or {cmd:hac nwest #}{p_end}
{syntab:Reporting}
{synopt:{opt reg:ression}}display the coefficient table{p_end}
{synopt:{opt l:evel(#)}}confidence level for that table{p_end}
{synopt:{opt trace}}show candidate scores and exclusions{p_end}
{synoptline}
{p2colreset}{...}

{pstd}
A block is a stub or variable, optionally followed by {cmd:=} and a count or
range. Separate blocks with spaces. Keep {cmd:=} and {cmd:/} next to their
arguments. The MA specification is an integer order, a range or a range
followed by {cmd:, joint}.

{pstd}
Supply at least one HF stub and a method. Specify {cmd:degree()} only with
{cmd:almon} or {cmd:legendre} and {cmd:steps()} only with {cmd:step}. An
intercept is included by default.

{pstd}
Use a numeric dependent variable. Time-series operators and factor variables
are allowed in {cmd:controls()}. Use plain names for the other blocks. Panel
settings and weights are unsupported.

{marker options}{...}
{title:Options}

{pstd}{bf:Variables and timing}{p_end}

{phang}
{opt hf(blocks)} specifies one or more stubs. With {cmd:hf(oil_ld=2)}, the
estimator reads {cmd:oil_ld0} and {cmd:oil_ld1} from the origin row. Supply
counts for every stub or leave every stub bare. The latter form activates
{cmd:porder()}.

{phang}
{opt lf(blocks)} specifies consecutive LF terms for the dependent variable or
other series. A bare name contributes one term. With
{cmd:lf(inflation=2 ip=1)}, inflation enters at the origin and one period
earlier. Industrial production enters at the origin. Use
{cmd:lf(inflation=0/2 ip=1)} to let the criterion choose zero, one or two
inflation terms.

{phang}
{opt hfn(numlist)} sets the HF observations per LF period. Supply one number
for all stubs or one per stub in {cmd:hf()} order, including blocks allowed to
drop out. Ratios may be fractional and must be at least 1. A supplied value
overrides the data characteristics. See
{help rmidas##blocks:Counts and windows}.

{phang}
{opt common} links all varying ranges that have {cmd:p} on both endpoints. At
least two must have an overlapping range of periods. The command uses their
intersection. Fixed widths, individual-count ranges, mixed ranges and LF orders
remain independent.

{phang}
{opt porder(#)} sets a positive integer p for bare HF stubs. The default is 1.
For each stub, compute n = ceil(m) from its ratio m. The block contributes
p(n-1) observations, starting at suffix 0. Each n must be at least 2.

{pmore}
If you omit {cmd:lf()}, the shorthand also includes p terms of the dependent
variable. Any explicit {cmd:lf()} replaces that entire default. For example,
{cmd:lf(ip=1)} includes only industrial production among the LF terms. Use
{cmd:lf(y=0)} to suppress the default when the outcome is {cmd:y}.

{pmore}
With {cmd:hf(oil gas) hfn(21 5) porder(1)}, the counts are 20, 4 and 1 for oil,
gasoline and the target. The explicit equivalent for target {cmd:y} is
{cmd:hf(oil=20 gas=4) lf(y=1)}. Explicit HF counts add no implicit LF terms and
cannot be combined with {cmd:porder()}.

{phang}
{opt horizon(#)} sets the number h of {help tsset} intervals from the forecast
origin to the target. The default is 1. Specify an integer of at least 1.
Estimate separately for each h.

{phang}
{opt controls(varlist)} includes the same variables in every candidate. The
command expands time-series operators and factor variables as written. For a
three-month forecast, {cmd:controls(L3.rate i.season)} uses the interest rate
at the origin and the season of the target month. A contemporaneous control
must be known at the origin.

{phang}
{opt nocon:stant} omits the intercept. A model must have at least one free
coefficient and positive residual degrees of freedom.

{pstd}{bf:Weight restrictions}{p_end}

{phang}
{opt method(name)} requires one of {cmd:almon}, {cmd:legendre}, {cmd:step},
{cmd:expalmon} or {cmd:beta}. The method applies to every active HF block. The
search selects block lengths within that family. See
{help rmidas##weights:Weight families}.

{phang}
{opt deg:ree(#)} specifies a nonnegative integer degree d. The defaults are 2
for {cmd:almon} and 3 for {cmd:legendre}. Each active block needs at least d+1
terms. Degree 0 gives a common coefficient within a block.

{phang}
{opt steps(#)} sets a positive integer number of contiguous groups for
{cmd:method(step)}. The default is 3. Each active block needs at least that
many terms.

{pstd}{bf:Selection}{p_end}

{phang}
{opt ma(spec)} includes consecutive LF forecast innovations. Specify
{cmd:ma(1)} to fix order one, {cmd:ma(0/2)} for sequential selection or
{cmd:ma(0/2, joint)} for joint selection. The default is {cmd:ma(0)}. See
{help rmidas##ma:Moving-average terms}.

{phang}
{opt search(name)} selects {cmd:full} (default) or {cmd:recursive}. With a
single lag structure, the reported lag search is {cmd:fixed} even if MA orders
vary. To fix a specification, give exact term counts and a single MA order.

{phang}
{opt ic(name)} chooses the criterion to minimize. The alternatives are Schwarz
Bayesian ({cmd:bic}, the default), Akaike ({cmd:aic}) and Hannan-Quinn
({cmd:hqic}). The command also reports a score for a fixed model.

{pstd}{bf:Inference}{p_end}

{phang}
{opt vce(vcetype)} specifies the covariance for the final model.
{cmd:vce(conventional)} assumes homoskedastic uncorrelated innovations.
{cmd:vce(robust)} applies HC1. {cmd:vce(hac nwest 3)} includes Bartlett
cross-products through three declared time increments. Specify a nonnegative
integer below the final estimation sample size. Zero gives HC1.
This choice leaves the selected orders and predictions unchanged. See
{help bumidas_postestimation##vce:Covariance estimation} for formulas and assumptions.

{pstd}
Direct forecasts at h greater than one can share shocks across successive
origins. Conventional and HC1 standard errors omit serial cross-products.
The command displays a reminder at these horizons with either estimator or
with HAC lag zero. For an overlapping h-step design, h-1 is a starting point
for the maximum lag. Consider longer dependence, the Bartlett weights, the
available sample and sensitivity to bandwidth. For example, at h=3 compare
{cmd:vce(hac nwest 2)} and {cmd:vce(hac nwest 4)}. Specifying {cmd:ma()}
does not guarantee uncorrelated innovations.

{pstd}{bf:Reporting}{p_end}

{phang}
{opt reg:ression} adds estimates, standard errors, t statistics, p-values and
confidence intervals. Without this option, the display summarizes the
specification and selection.

{phang}
{opt l:evel(#)} sets the confidence level, by default {cmd:c(level)}, normally
95. Use it with {cmd:regression} on estimation or replay.

{phang}
{opt trace} reports preliminary exclusions, visited term counts, MA orders and
scores or reasons for failure. Counts follow the order in {cmd:hf()} and then
{cmd:lf()}.

{marker remarks}{...}

{marker blocks}{...}
{title:Counts and windows}

{pstd}{bf:How to read a block}{p_end}

{pstd}
Each LF row contains the recent HF history as separate numeric variables. The
stub {cmd:x} identifies {cmd:x0}, {cmd:x1}, ... in decreasing order of recency.
The first missing suffix ends the usable sequence. A count K uses suffixes 0
through K-1. A count of zero omits the block, but the named stub must still
have a numeric suffix 0.

{pstd}
Use {help mfcollapse} to construct {cmd:oil_ld0}, {cmd:oil_ld1}, ... from a
series called {cmd:oil}. Pass the stub {cmd:oil_ld} to {cmd:hf()}. Specify each
name only once within an option. The same name can denote an HF stub and an LF
variable in different options.

{p2colset 5 23 25 2}{...}
{synoptline}
{p2col:{cmd:hf(x=2)}}fix the latest two observations{p_end}
{p2col:{cmd:hf(x=0/2)}}try omission, one term and two terms{p_end}
{p2col:{cmd:hf(x=1/3)}}require at least one term and allow up to three{p_end}
{p2col:{cmd:hf(x=2p)}}fix a two-period window{p_end}
{p2col:{cmd:hf(x=1p/2p)}}try one period and two periods{p_end}
{p2col:{cmd:hf(x=2/2p)}}try every count from two terms through two periods{p_end}
{p2col:{cmd:lf(y=1/2 ip=1)}}try one or two y terms and always include one ip term{p_end}
{synoptline}
{p2colreset}{...}

{pstd}
Counts and range endpoints are nonnegative integers. Endpoints are inclusive. A
range beginning in periods must end in periods. The {cmd:p} suffix is specific
to {cmd:hf()}. Every term through the selected count enters. To use a
particular LF lag alone, put it in {cmd:controls()} with the intended
time-series operator.

{pstd}{bf:Calibrating a period}{p_end}

{pstd}
For a window of P periods and a ratio m, the count is round(P*m). The command
multiplies before rounding. A fixed number of observed values can span more or
less than P calendar periods. Each block has its own ratio.

{pstd}
With no {cmd:hfn()}, the estimator reads the count variable named by the
{cmd:mfcollapse_count} characteristic on suffix 0. It uses positive, nonmissing
counts on marked target dates, after screening the outcome, date and controls
but before screening lagged blocks. With three or more usable counts it
excludes the first and last. Otherwise it averages all available counts.

{pstd}
If there are no usable counts, the stored {cmd:mfcollapse_hfmean}, then
{cmd:mfcollapse_hfn}, can supply the ratio only when all rows are marked. Keep
the count variables after merging. For transformed or renamed series, specify
{cmd:hfn()} if the metadata no longer match. Pure term counts require no ratio.

{pstd}{bf:Two months of oil and gasoline}{p_end}

{pstd}
Suppose {cmd:hfn(21.7 4.33)} describes daily oil and weekly gasoline in monthly
data. The one-month lengths are 22 and 4. The two-month lengths are 43 and 9.
Use the following specifications inside {cmd:hf()}.

{p2colset 5 29 31 2}{...}
{synoptline}
{p2col:{cmd:oil=2 gas=4}}one fixed pair of observation counts{p_end}
{p2col:{cmd:oil=2p gas=2p}}one fixed pair of lengths, 43 and 9{p_end}
{p2col:{cmd:oil=1p/2p gas=1p/2p}}four pairs, (22,4), (22,9), (43,4) and (43,9){p_end}
{p2col:{cmd:oil=2/2p gas=4/2p}}42 oil counts times 6 gas counts, or 252 pairs{p_end}
{synoptline}
{p2colreset}{...}

{pstd}
With the two whole-period ranges, adding {cmd:common} outside {cmd:hf()}
retains only (22,4) and (43,9). The counts can differ even though the windows
cover the same nominal number of months. The last row searches every integer
length from the specified minima. It cannot by itself be linked with
{cmd:common}.

{pstd}
These counts describe the requested grid before feasibility checks. With
{cmd:method(step) steps(2)}, a two-term oil block is admissible. With
{cmd:method(almon) degree(2)}, start the oil block at three terms or use a
lower degree.

{pstd}
For a real-time exercise, calculate ratios with information available at the
origin. To keep counts fixed across origins, use explicit counts or a fixed
{cmd:hfn()} calibrated on the initial training data. Use {cmd:lags()} in
{help mfcollapse} to make enough columns for the largest window.

{marker weights}{...}
{title:Weight families}

{pstd}
Index the K observations in a block by j = 1,...,K. Position 1 is suffix 0, the
latest observation. A block selected at zero contributes no parameters. For a
positive count the minimum K equals the number of free HF parameters in the
table.

{p2colset 5 21 23 2}{...}
{synoptline}
{p2col:{cmd:almon}}d+1 coefficients, degree d = 2 by default{p_end}
{p2col:{cmd:legendre}}d+1 coefficients, degree d = 3 by default{p_end}
{p2col:{cmd:step}}G coefficients, G = 3 by default{p_end}
{p2col:{cmd:expalmon}}one scale and two shape coefficients{p_end}
{p2col:{cmd:beta}}one scale and two shape coefficients{p_end}
{synoptline}
{p2colreset}{...}

{pstd}{bf:Polynomial weights}{p_end}

{pstd}
With {cmd:method(almon)}, w(j) = a0 + a1*j + ... + ad*j^d. A quadratic on the
first block has parameters {cmd:HF1_A0}, {cmd:HF1_A1} and {cmd:HF1_A2}. The
coefficient on suffix 0 is their sum, because j starts at 1.

{pstd}
With {cmd:method(legendre)}, evaluate the Legendre polynomials at z = -1 +
2(j-1)/(K-1). P0 = 1, P1 = z and Pr = [(2r-1)z P(r-1) - (r-1)P(r-2)]/r. The
weight is the linear combination of P0 through Pd. Coefficient names start with
{cmd:HF1_L0} and {cmd:HF1_L1}. Degree 0 uses only P0.

{pstd}
At equal degree and block length, these polynomials span the same space. Their
coefficient tables differ, but their implied weights and fitted values agree up
to numerical precision for the same optimum. Use the rescaled Legendre basis if
high powers of j are poorly conditioned.

{pstd}{bf:Step weights}{p_end}

{pstd}
With {cmd:method(step) steps(G)}, group g contains positions floor((g-1)K/G)+1
through floor(gK/G). Each coefficient multiplies the sum of the values in its
group. For K = 8 and G = 3, {cmd:HF1_S1} covers suffixes 0 and 1, {cmd:HF1_S2}
covers 2 through 4, and {cmd:HF1_S3} covers 5 through 7. The groups run from
newest to oldest.

{pstd}{bf:Normalized exponential Almon and beta weights}{p_end}

{pstd}
For either kernel let a(j) be the log weight. The command subtracts the largest
a(j) before exponentiating, divides by the sum over j and multiplies by a
fitted scale b. The normalized shares sum to one. The effective coefficients
sum to b and can be negative when b is negative.

{pstd}
{cmd:method(expalmon)} uses a(j) = c1*j + c2*j^2. Negative c1 and zero c2 give
greater weight to recent observations.

{pstd}
{cmd:method(beta)} sets x = j/(K+1) and uses a(j) = [exp(c1)-1]ln(x) +
[exp(c2)-1]ln(1-x). The reported c1 and c2 are log shape parameters.
Exponentiate them for the two positive beta parameters. Both normalized
families give equal shares when c1 = c2 = 0.

{pstd}
The first block has parameters {cmd:HF1_b}, {cmd:HF1_c1} and {cmd:HF1_c2}. For
a particular observation, multiply the share in {cmd:e(shapeweights)} by the
scale in column 1 of {cmd:e(shapeparams)} or read the result directly from
{cmd:e(weights)}. Polynomial and step weights can change sign within a block
and have no unit-sum restriction.

{marker timing}{...}
{title:Forecast timing}

{pstd}
The observation on which the dependent variable is recorded is the target date
s. With horizon h, the forecast origin is T = s-h in units of the declared time
increment. HF observations come from different columns of the same origin row.
LF observations come from successive rows on the LF calendar.

{p 4 8 2}{cmd:rmidas inflation, hf(oil=2 gas=4) lf(inflation=2 ip=1) ///}{p_end}
{p 8 12 2}{cmd:horizon(3) ma(1) method(step) steps(2) vce(hac nwest 3)}{p_end}

{pstd}
For an April forecast made at the end of January, suppose all January
observations, including the target, are already available. The terms are

{p2colset 5 23 25 2}{...}
{synoptline}
{p2col:{cmd:oil0 oil1}}the last two oil observations available in January{p_end}
{p2col:{cmd:gas0 to gas3}}the last four gasoline observations available by January end{p_end}
{p2col:{cmd:inflation}}January and December, at lags 3 and 4 of the target{p_end}
{p2col:{cmd:ip}}January, at lag 3 of the target{p_end}
{p2col:{cmd:ma1}}innovation for the January target from this three-step equation{p_end}
{synoptline}
{p2colreset}{...}

{pstd}
For example, {cmd:L3.oil1} refers to January's second most recent oil value.
{cmd:L4.oil0} refers to the last oil value in December. Verify this distinction
before constructing manual lags.

{pstd}
When CPI and industrial production arrive one month late, the January origin
can use December and November inflation and December production. Keep the
outcome on its reference month. After {cmd:tsset date}, create separate
regressors and stop estimation at the last released target.

{p 4 8 2}{cmd:generate double infl_known = L.inflation}{p_end}
{p 4 8 2}{cmd:generate double ip_known = L.ip}{p_end}
{p 4 8 2}{cmd:local T = tm(2020m1)}{p_end}
{p 4 8 2}{cmd:rmidas inflation if date<=`T'-1, hf(oil=2 gas=4) ///}{p_end}
{p 8 12 2}{cmd:lf(infl_known=2 ip_known=1) horizon(3) method(step) steps(2) vce(hac nwest 3)}{p_end}
{p 4 8 2}{cmd:predict double april if date==`T'+3}{p_end}

{pstd}
This example omits MA terms because the January innovation is unavailable.
For an MA forecast build an as-of dataset at each origin, leaving unreleased
outcomes missing before prediction. A missing innovation contributes zero.
This convention changes prediction only. The MA polynomial is estimated
with the original lag structure. If the newest innovation is regularly
unavailable at issuance, compare the forecast with {cmd:ma(0)}.
Shifting LF regressors alone does not prevent an observed y from updating
the filter. Retain only the vintages and controls known when issuing the
forecast. For irregular releases use actual availability dates. For a weekly
quote use its recorded {cmd:%td} day in {help mfcollapse}. See
{help bumidas_postestimation##predict:Prediction}.

{pstd}
The {cmd:if} and {cmd:in} qualifiers select target rows. Earlier data outside
that selection can supply regressors. Calendar gaps do not compress time. With
{cmd:tsset t, delta(2)}, a horizon of 2 looks back four units of t. A missing
required regressor removes that target from the estimation sample.

{marker ma}{...}
{title:Moving-average terms}

{pstd}
Start with {cmd:ma(0)}. If observed predictors leave persistent forecast
errors, compare a short range including zero and evaluate it on held-out
dates. Order selection can hurt accuracy after a break or near the
invertibility boundary. A fixed positive order imposes that choice even
when a zero-order model would predict better.

{pstd}
The moving-average (MA) terms are innovations in the LF forecast equation. They
allow past forecast errors to help predict the target. They are distinct from
lagged values of the dependent variable, from averages of HF observations and
from shocks to an underlying HF process.

{p2colset 5 24 26 2}{...}
{synoptline}
{p2col:{cmd:ma(0)}}omit MA terms (default){p_end}
{p2col:{cmd:ma(2)}}include the first two eligible innovations in every fit{p_end}
{p2col:{cmd:ma(0/2)}}choose lags at order 0, then compare orders 0, 1 and 2{p_end}
{p2col:{cmd:ma(1/2)}}choose lags at order 0, then require order 1 or 2{p_end}
{p2col:{cmd:ma(0/2, joint)}}try orders 0, 1 and 2 at each visited lag structure{p_end}
{synoptline}
{p2colreset}{...}

{pstd}
An order q is a nonnegative integer. An ascending range includes every integer
order between its endpoints. Use {cmd:joint} only with a range containing two
or more orders. A list of isolated lags such as {cmd:ma(1 3)} is invalid.

{pstd}{bf:Which forecast errors enter?}{p_end}

{pstd}
At target s, order q uses innovations dated s-h, s-h-1, ..., s-h-q+1. At
horizon 1, {cmd:ma(2)} uses lags 1 and 2. At horizon 3 it uses lags 3 and 4.
The latter forecast cannot use innovations dated s-1 or s-2. The first
coefficient is called {cmd:ma1} in both equations.

{pstd}
The filter assigns zero to unavailable innovations, including presample dates,
calendar gaps and dates excluded within the estimation window. A missing
prediction or outcome can still give a missing reported residual. Initializing
its future contribution to zero does not replace the observed data.

{pstd}{bf:Which MA solutions can be selected?}{p_end}

{pstd}
Every positive order must pass the invertibility check on the full delayed
MA polynomial. The Schur margin is the smallest value of one minus the
absolute reflection coefficient in the step-down recursion. A small margin
can make forecasts sensitive to presample innovations even when the filter
is invertible. This margin is different from the minimum root modulus.

{phang}
{cmd:ma(1)} fixes the order at one, including during a lag search. A fixed
order requires a margin greater than 1e-8. A margin below 1e-4 produces a
warning. The command keeps the requested order if estimation succeeds.

{phang}
{cmd:ma(0/2)} and {cmd:ma(0/2, joint)} compare orders. For each visited lag
structure and positive order, the command first chooses the converged
full-rank solution with the lowest residual sum of squares (RSS). If its
margin is below 1e-6, the entire candidate is excluded before the information
criterion is ranked. MA(0) stays eligible whenever estimable. A margin from
1e-6 up to, but excluding, 1e-4 remains eligible and triggers a warning if
selected.

{phang}
{cmd:ma(1/2)} requires a positive final order. If no eligible candidate
remains and at least one was excluded by the margin rule, the command
repeats the search once. This time it checks each converged start against
the same 1e-6 threshold before choosing the lowest eligible RSS. The second
pass also applies to positive ranges with {cmd:joint}. If no requested
order qualifies, estimation stops with error 198. MA(0) in the initial
sequential lag stage cannot become the reported model in this case.

{pstd}
Use {cmd:trace} to see exclusions and a possible second pass. After a fit,
{help bumidas_postestimation##selection:estat selection} shows the rankings and
{help bumidas_postestimation##diagnostics:estat diagnostics} reports the
margin and root modulus for the selected MA filter.

{pstd}{bf:How many models are fitted?}{p_end}

{pstd}
Suppose four lag structures and all orders from 0 through 2 qualify. A
full sequential search fits four models at order 0 and two more at the winning
structure. The zero-order score is reused. A full joint search fits twelve
models. Each positive order reestimates the regression coefficients together
with the MA coefficients. The final refit is excluded from {cmd:e(N_models)}.

{pstd}
A sequential search usually needs fewer fits when many lag structures are
available. A joint search allows the choice of lags to change with the MA
order. With fixed lag counts and a lower bound of zero, both compare the same
orders.

{marker search}{...}
{title:Search and sample}

{pstd}{bf:Selecting lag counts}{p_end}

{pstd}
{cmd:search(full)} visits every combination of the retained levels. With
{cmd:common}, linked blocks form one dimension. An MA range can be searched
sequentially or jointly. Use {cmd:trace} to see the scores and exclusions.

{pstd}
{cmd:search(recursive)} starts at the smallest admissible counts. It tries
increasing one block or linked group at a time by one available level. It
accepts the best improving neighbor and stops when none improves. A period step
can add several terms. The algorithm never steps backward and can miss the
full-search optimum. The word recursive refers to lag selection. Forecasts
remain direct.

{pstd}
Scores within 1e-9 are treated as ties. The command prefers fewer fitted
coefficients, then smaller term counts at the first difference in HF and LF
input order, then a smaller MA order.

{pstd}{bf:Comparability across models}{p_end}

{pstd}
First the estimator rules out unavailable suffixes and positive block lengths
too short for the chosen restriction. It checks each upper level with the other
groups at their minimum. A model needs more observations than coefficients.

{pstd}
The largest retained counts define a single complete-case sample. If the
smallest model has insufficient degrees of freedom on that sample, the command
drops the upper level that restores the most rows and repeats. Ties follow
group order. All remaining candidates and the final refit use the same dates,
including candidates that omit a block.

{pstd}
For example, if {cmd:x2} is missing in March, {cmd:hf(x=1/3)} with
{cmd:method(step) steps(1)} at horizon 1 excludes April from all three fits
when width 3 remains feasible. A separate {cmd:hf(x=1)} regression may recover
April. Save {cmd:generate byte used = e(sample)} before another fit and check
the dates before comparing criteria across runs.

{pstd}
A fixed infeasible specification stops with an error. A search can skip
candidates with too few observations, rank deficiency, zero residual variance
or a failed nonlinear fit. MA order searches also exclude boundary solutions
as described under {help rmidas##ma:Moving-average terms}. Estimation stops
if no candidate qualifies. See
{help rmidas##diagnostics:Diagnostics}.

{marker examples}{...}
{title:Examples}

{pstd}
Run these sections in order in a do-file. Save any open data first. The example
starts with {cmd:clear}. It uses the simulated monthly data in
{cmd:examples/rmidas_example.do}.

{pstd}{bf:1. Create two blocks and a low-frequency outcome}{p_end}

{p 4 8 2}{cmd:clear}{p_end}
{p 4 8 2}{cmd:set seed 27006}{p_end}
{p 4 8 2}{cmd:set obs 360}{p_end}
{p 4 8 2}{cmd:generate long t=tm(1995m1)+_n-1}{p_end}
{p 4 8 2}{cmd:format t %tm}{p_end}
{p 4 8 2}{cmd:tsset t}{p_end}
{p 4 8 2}{cmd:generate double u=rnormal()}{p_end}
{p 4 8 2}{cmd:generate double y=u}{p_end}
{p 4 8 2}{cmd:generate double ip=rnormal()}{p_end}
{p 4 8 2}{cmd:forvalues j=0/7 {c -(}}{p_end}
{p 8 12 2}{cmd:generate double x`j'=rnormal()}{p_end}
{p 8 12 2}{cmd:if `j'<4 generate double z`j'=rnormal()}{p_end}
{p 8 12 2}{cmd:replace y=y+0.65*exp(-0.11*`j'-0.033*`j'^2)*L.x`j' if t>t[1]}{p_end}
{p 4 8 2}{cmd:{c )-}}{p_end}
{p 4 8 2}{cmd:replace y=y+0.24*L.ip+0.35*L.u if _n>1}{p_end}

{pstd}{bf:2. Compare effective weights across blocks}{p_end}

{p 4 8 2}{cmd:rmidas y, hf(x=8 z=4) lf(y=1 ip=1) method(almon) degree(2) ma(0/1)}{p_end}
{p 4 8 2}{cmd:matrix list e(weights)}{p_end}

{pstd}
The two quadratic polynomials use six HF parameters for twelve observations.
Row 1 of {cmd:e(weights)} contains eight effects for x. Row 2 holds four for z
followed by four missing cells. Compare lag 0 across the two rows to compare
the effects of a one-unit change in each latest observation.

{pstd}{bf:3. Vary the block length and then use a conventional order}{p_end}

{p 4 8 2}{cmd:rmidas y, hf(x=4/8) lf(y=1) method(step) steps(3) horizon(3) vce(hac nwest 3)}{p_end}
{p 4 8 2}{cmd:rmidas y, hf(x) hfn(5) porder(2) method(legendre) degree(3)}{p_end}

{pstd}
The first command compares five lengths with three steps each. The second uses
2(5-1) = 8 HF terms and, because {cmd:lf()} is omitted, two LF target terms.
The two commands use different forecast horizons, so their scores answer
different questions.

{pstd}{bf:4. Inspect and interpret the normalized kernels}{p_end}

{p 4 8 2}{cmd:foreach shape in expalmon beta {c -(}}{p_end}
{p 8 12 2}{cmd:rmidas y, hf(x=8) lf(ip=1) method(`shape') ma(1)}{p_end}
{p 8 12 2}{cmd:estat diagnostics}{p_end}
{p 8 12 2}{cmd:matrix list e(shapeweights)}{p_end}
{p 8 12 2}{cmd:matrix list e(shapeparams)}{p_end}
{p 8 12 2}{cmd:predict double fitted_`shape'}{p_end}
{p 8 12 2}{cmd:predict double residual_`shape', residuals}{p_end}
{p 4 8 2}{cmd:{c )-}}{p_end}
{p 4 8 2}{cmd:rmidas, regression}{p_end}
{p 4 8 2}{cmd:list t y fitted_expalmon fitted_beta in -5/l, noobs}{p_end}

{pstd}
Each fit uses its own scale, two shape parameters and one MA coefficient. The
last replay refers to the beta fit. Verify the effective coefficient on the
latest observation by multiplying its normalized share by the scale.

{p 4 8 2}{cmd:matrix S = e(shapeweights)}{p_end}
{p 4 8 2}{cmd:matrix P = e(shapeparams)}{p_end}
{p 4 8 2}{cmd:matrix W = e(weights)}{p_end}
{p 4 8 2}{cmd:display S[1,1]*P[1,1]}{p_end}
{p 4 8 2}{cmd:display W[1,1]}{p_end}

{pstd}
The two displayed values should agree. In the Stata 19 example run, a beta
share of 0.2706 times a scale of 2.7147 gave an effective coefficient of about
0.735. The last five fitted values above are in-sample predictions. To compare
forecast accuracy, use common held-out target dates and the same information at
each origin.

{marker postestimation}{...}
{title:Postestimation}

{pstd}
See {help bumidas_postestimation:BUMIDAS postestimation} for syntax, returned
results, limitations and a runnable example common to all three estimators.

{synoptset 24}{...}
{synoptline}
{synopt:{help bumidas_postestimation##weights:estat weights}}HF coefficients, cumulative effects, intervals and graphs{p_end}
{synopt:{help bumidas_postestimation##selection:estat selection}}ranked candidates, search stages and recursive path{p_end}
{synopt:{help bumidas_postestimation##diagnostics:estat diagnostics}}convergence, identification and MA root checks{p_end}
{synopt:{help bumidas_postestimation##accuracy:estat accuracy}}matched forecast losses, benchmark gains and graphs{p_end}
{synoptline}

{marker replay}{...}
{pstd}{bf:Replay}{p_end}

{p 4 8 2}{cmd:rmidas}{p_end}
{p 4 8 2}{cmd:rmidas, regression level(90)}{p_end}

{pstd}
Replay displays the current estimates without refitting. Use {cmd:ereturn list}
to inspect the saved results. Use {cmd:matrix list e(b)} to see coefficient
names.

{marker predict}{...}
{pstd}{bf:Predict}{p_end}

{p 8 16 2}
{cmd:predict} {dtype} {newvar} {ifin} [{cmd:,} {opt xb} | {opt r:esiduals} |
{opt struct:ural} | {opt contr:ibution(part)}]

{phang}
{opt xb} returns the conditional prediction, including the MA contribution if
present. This is the default.

{phang}
{opt r:esiduals} returns the observed outcome minus that prediction. It is
missing if either is missing. Choose only one prediction statistic.

{phang}
{opt struct:ural} omits the MA contribution from the conditional prediction.

{phang}
{opt contr:ibution(part)} selects {cmd:hf} and one stub, {cmd:lf} and one
variable, {cmd:ma}, {cmd:controls} or {cmd:constant}. For example, after a
model with an oil block, {cmd:predict double oilpart, contribution(hf oil)}
reports its contribution. See {help bumidas_postestimation##predict:Prediction and contributions}
for the additive identity and the requirements after {cmd:estimates use}.

{p 4 8 2}{cmd:predict double fit_in if e(sample), xb}{p_end}
{p 4 8 2}{cmd:predict double err_in if e(sample), residuals}{p_end}

{pstd}
Without a restriction, {cmd:predict} returns results wherever the required
inputs are available, including outside the estimation sample. A target with
missing y can still receive a forecast. Keep the selected variables, controls
and original time settings. Retain the dependent variable for residuals and for
any MA fit.

{pstd}{bf:A forecast from a fixed origin}{p_end}

{pstd}
Continue with the simulated data in {help rmidas##examples:Examples}. Estimate
on targets through December 2020, choose MA(0) or MA(1) on that training sample
and read the three-month forecast in March 2021.

{p 4 8 2}{cmd:rmidas y if t<=tm(2020m12), ///}{p_end}
{p 8 12 2}{cmd:hf(x=8) lf(ip=1) method(step) steps(2) ///}{p_end}
{p 8 12 2}{cmd:horizon(3) ma(0/1) vce(hac nwest 3)}{p_end}
{p 4 8 2}{cmd:predict double f3 if t==tm(2021m3)}{p_end}
{p 4 8 2}{cmd:list t y f3 if t==tm(2021m3), noobs}{p_end}

{pstd}
If the data end at the origin, add the required future dates with
{help tsappend} and supply any known target-date controls. A prediction reads
the relevant history at T and earlier. To forecast several horizons from T, fit
each horizon separately with the same cutoff.

{pstd}
With an MA component, the filter processes the full time series before applying
prediction qualifiers. Through the last estimation date, only estimation rows
update its innovations. Later rows update them when both y and the prediction
are observed. An {cmd:if} on {cmd:predict} changes which results are written.
It does not freeze the information set.

{pstd}
Forecasts for later origins can therefore use newly observed outcomes with the
original coefficients. Reestimate at each origin for an expanding or rolling
estimation window. Assess out-of-sample accuracy only on targets withheld from
both estimation and model selection.

{marker results}{...}
{title:Stored results}

{pstd}
See {help bumidas_postestimation##results:Additional estimation results} for
the covariance, solver, estimation calendar, search and MA diagnostics.

{pstd}
{cmd:rmidas} stores the following in {cmd:e()}. A result specific to a block or
option is available only when applicable. Empty name lists can be absent.

{synoptset 24 tabbed}{...}
{syntab:Scalars}
{synopt:{cmd:e(N)}}number of target observations in the fit{p_end}
{synopt:{cmd:e(N_common)}}number of dates shared by candidates, equal to {cmd:e(N)}{p_end}
{synopt:{cmd:e(rank)}}number k of fitted coefficients{p_end}
{synopt:{cmd:e(df_r)}}residual degrees of freedom, N-k{p_end}
{synopt:{cmd:e(rss)}}sum of squared innovations{p_end}
{synopt:{cmd:e(rmse)}}square root of RSS/(N-k){p_end}
{synopt:{cmd:e(ll)}}conditional Gaussian log likelihood{p_end}
{synopt:{cmd:e(icvalue)}}criterion value for the reported model{p_end}
{synopt:{cmd:e(horizon)}}forecast horizon in LF intervals{p_end}
{synopt:{cmd:e(tdelta)}}time increment declared by {cmd:tsset}{p_end}
{synopt:{cmd:e(ma)}}selected MA order q{p_end}
{synopt:{cmd:e(hascons)}}1 if an intercept was included, 0 otherwise{p_end}
{synopt:{cmd:e(constant)}}estimated intercept or 0 when omitted{p_end}
{synopt:{cmd:e(common)}}1 for linked period ranges, 0 otherwise{p_end}
{synopt:{cmd:e(converged)}}always 1 for a returned fit. Failed fits stop with an error. Inspect {cmd:estat diagnostics} for solution quality{p_end}
{synopt:{cmd:e(N_models)}}eligible scored candidates, excluding the final refit{p_end}
{synopt:{cmd:e(N_skipped)}}preliminary exclusions and excluded visits{p_end}
{synopt:{cmd:e(N_precluded)}}exclusions before the search{p_end}
{synopt:{cmd:e(N_infeasible)}}visits with insufficient data or no coefficients{p_end}
{synopt:{cmd:e(N_rank)}}linear rank or residual variance failures{p_end}
{synopt:{cmd:e(N_ma_excluded)}}visits excluded by the 1e-6 MA search rule{p_end}
{synopt:{cmd:e(ma_retry)}}1 if a positive-order range required a second pass{p_end}
{synopt:{cmd:e(N_ma_rejected)}}noninvertible optimizer steps during search{p_end}
{synopt:{cmd:e(N_ma_near)}}scored candidates with Schur margin below 1e-4{p_end}
{synopt:{cmd:e(ma_margin)}}minimum Schur margin, missing for MA(0){p_end}
{synopt:{cmd:e(ma_minroot)}}minimum root modulus when available{p_end}
{synopt:{cmd:e(near_boundary)}}1 for a selected margin below 1e-4{p_end}
{synopt:{cmd:e(N_starts)}}deterministic starts in the final fit, zero for linear fits{p_end}
{synopt:{cmd:e(N_valid)}}usable starts under the final pass rules{p_end}
{synopt:{cmd:e(start)}}selected starting value index, zero for linear fits{p_end}
{synopt:{cmd:e(iterations)}}iterations of the chosen start, zero for linear fits{p_end}
{synopt:{cmd:e(gradient)}}maximum absolute normalized gradient{p_end}
{synopt:{cmd:e(N_failed)}}nonlinear fit failures included in {cmd:e(N_skipped)}{p_end}
{synopt:{cmd:e(N_requested)}}{cmd:e(N_models)} plus {cmd:e(N_skipped)}{p_end}
{synopt:{cmd:e(p)}}conventional order when using bare HF stubs{p_end}
{synopt:{cmd:e(degree)}}degree for Almon or Legendre weights{p_end}
{synopt:{cmd:e(steps)}}number of steps for step weights{p_end}
{synopt:{cmd:e(shape_warning)}}diagnostic for an active normalized kernel{p_end}
{syntab:Macros}
{synopt:{cmd:e(cmd)}}estimation command{p_end}
{synopt:{cmd:e(cmdline)}}original estimation command line{p_end}
{synopt:{cmd:e(title)}}model title{p_end}
{synopt:{cmd:e(depvar)}}dependent variable{p_end}
{synopt:{cmd:e(timevar)}}time variable{p_end}
{synopt:{cmd:e(predict)}}program used by {cmd:predict}{p_end}
{synopt:{cmd:e(hf)}}HF stub names{p_end}
{synopt:{cmd:e(lf)}}LF variable names, including any implied target{p_end}
{synopt:{cmd:e(hfspec)}}supplied HF block specification{p_end}
{synopt:{cmd:e(lfspec)}}supplied LF block specification{p_end}
{synopt:{cmd:e(order_names)}}original names, HF first and LF second{p_end}
{synopt:{cmd:e(order_types)}}corresponding {cmd:HF} or {cmd:LF} indicators{p_end}
{synopt:{cmd:e(controls)}}expanded fixed controls retained in the model{p_end}
{synopt:{cmd:e(rhs)}}coefficient names excluding the intercept{p_end}
{synopt:{cmd:e(ic)}}{cmd:bic}, {cmd:aic} or {cmd:hqic}{p_end}
{synopt:{cmd:e(selection)}}{cmd:fixed} or {cmd:ic} for the overall selection{p_end}
{synopt:{cmd:e(search)}}{cmd:fixed}, {cmd:full} or {cmd:recursive} for lag counts{p_end}
{synopt:{cmd:e(masearch)}}{cmd:fixed}, {cmd:sequential} or {cmd:joint} for MA order{p_end}
{synopt:{cmd:e(engine)}}{cmd:ols} or {cmd:nls} for the final fit{p_end}
{synopt:{cmd:e(rmtype)}}HF weight family{p_end}
{synopt:{cmd:e(weight)}}same family as {cmd:e(rmtype)}{p_end}
{synopt:{cmd:e(vce)}}covariance type{p_end}
{synopt:{cmd:e(solver)}}{cmd:qr} for scaled QR or {cmd:qr_lm} for augmented-QR Levenberg-Marquardt{p_end}
{synopt:{cmd:e(estat_cmd)}}shared {cmd:estat} handler{p_end}
{syntab:Matrices}
{synopt:{cmd:e(b)}}coefficient row vector{p_end}
{synopt:{cmd:e(V)}}estimated covariance matrix of {cmd:e(b)}{p_end}
{synopt:{cmd:e(V_modelbased)}}conventional covariance when robust or HAC requested{p_end}
{synopt:{cmd:e(calendar)}}first and last dates of consecutive training runs{p_end}
{synopt:{cmd:e(selection_table)}}up to 20 eligible candidates in the final selection stage{p_end}
{synopt:{cmd:e(lagtable)}}initial shortlist when selection is sequential{p_end}
{synopt:{cmd:e(orders)}}selected counts for all blocks{p_end}
{synopt:{cmd:e(maxorders)}}requested upper counts after linking periods{p_end}
{synopt:{cmd:e(usableorders)}}upper counts after preliminary feasibility checks{p_end}
{synopt:{cmd:e(hfterms)}}selected counts for HF blocks only{p_end}
{synopt:{cmd:e(hfn)}}HF ratios used or inferred, possibly missing for explicit counts{p_end}
{synopt:{cmd:e(hfavailable)}}number of contiguous numeric suffixes per HF block{p_end}
{synopt:{cmd:e(weights)}}effective HF coefficients, one row per block{p_end}
{synopt:{cmd:e(lfcoef)}}coefficient row vector for included LF terms{p_end}
{synopt:{cmd:e(controlcoef)}}coefficient row vector for expanded controls{p_end}
{synopt:{cmd:e(macoef)}}coefficient row vector for order q greater than zero{p_end}
{synopt:{cmd:e(path)}}accepted recursive steps, with final columns MA and IC{p_end}
{synopt:{cmd:e(shapeweights)}}normalized shares in the same layout as {cmd:e(weights)}{p_end}
{synopt:{cmd:e(shapeparams)}}columns {cmd:scale}, {cmd:c1} and {cmd:c2} by HF block{p_end}
{syntab:Functions}
{synopt:{cmd:e(sample)}}1 on estimation dates and 0 elsewhere{p_end}
{synoptline}
{p2colreset}{...}

{pstd}{bf:Reading the matrices}{p_end}

{pstd}
Each order matrix is a row vector with one column per block, in HF then LF
order. It reports term counts even when you requested periods. An LF name that
also names an HF stub receives a positional column label such as {cmd:LF1}. See
{cmd:e(order_names)} for the original names.

{pstd}
Column 1 of {cmd:e(weights)} is {cmd:lag0}. A block with fewer terms than the
longest has missing cells on the right. All entries in the row of a zero-width
block are missing. If every HF count is zero, the weights matrix is absent. The
coefficient vector includes only terms that enter the fitted model.

{pstd}
In {cmd:e(path)}, each row gives the block counts, MA order and score at an
accepted step. Sequential selection records the path at MA(0) before comparing
MA orders. Its last score can differ from {cmd:e(icvalue)}. The path is
available only for a recursive lag search.

{marker diagnostics}{...}
{title:Diagnostics}

{pstd}{bf:A required suffix or ratio is missing}{p_end}

{pstd}
For {cmd:hf(oil_ld=2)}, check {cmd:describe oil_ld0 oil_ld1}. For period
windows, inspect {cmd:char list oil_ld0[]} and {cmd:summarize oil_nhf}. If you
built the columns yourself, supply a ratio for each block or use explicit
counts.

{pstd}{bf:Fewer models were fitted than expected}{p_end}

{pstd}
Compare the requested, feasible and selected counts. A smaller feasible maximum
points to a limit on observed history, restriction width or sample size. Use
{cmd:trace} on the original command to see the particular exclusion.

{p 4 8 2}{cmd:matrix list e(maxorders)}{p_end}
{p 4 8 2}{cmd:matrix list e(usableorders)}{p_end}
{p 4 8 2}{cmd:matrix list e(orders)}{p_end}
{p 4 8 2}{cmd:display e(N_models)}{p_end}
{p 4 8 2}{cmd:display e(N_skipped)}{p_end}
{p 4 8 2}{cmd:display e(N_failed)}{p_end}
{p 4 8 2}{cmd:display e(N_ma_excluded)}{p_end}
{p 4 8 2}{cmd:display e(ma_retry)}{p_end}

{pstd}
In a full search, preliminary exclusions count lost combinations. In a
recursive search they count removed group levels. Joint MA selection multiplies
those counts by the number of MA orders. Unsuccessful visits are then added.
Unvisited neighbors are not skipped fits. Thus {cmd:e(N_requested)} need not
equal the size of a full grid. When {cmd:e(ma_retry)} is 1, counts and
rankings refer to the second pass only. A candidate admitted on that pass
counts once in {cmd:e(N_models)}. Rejected optimizer steps within a fit do
not count as skipped specifications.

{pstd}{bf:The requested model cannot be estimated}{p_end}

{pstd}
Check for duplicate regressors, constant columns, missing dates and
insufficient observations. Avoid including the same lag in both {cmd:lf()} and
{cmd:controls()}. Reduce the upper counts or start with a fixed specification
and {cmd:ma(0)}. A positive MA order needs enough time span to reach lag h+q-1.

{pstd}
Check that every active HF block has at least as many observations as free
weight parameters. Under {cmd:method(almon) degree(2)}, a positive width of two
is infeasible. For two observations, use a lower degree or a suitable step
restriction.

{pstd}{bf:A normalized shape is flagged}{p_end}

{pstd}
{cmd:e(shape_warning)} is 1 if any active normalized block has a share above
0.999, a share below 1e-14 or an absolute scale below 1e-8. Inspect
{cmd:e(shapeweights)} and {cmd:e(shapeparams)}. A nearly zero scale can leave
the shape poorly identified. Compare a shorter window or a linear restriction.
The flag does not by itself reject the fit.

{pstd}
When nearly all predictive information is in the latest observation, a
normalized profile may approach a point mass only as shape parameters grow
very large. When the scale is near zero, many shapes imply similar fitted
values. In either case the Jacobian can lose rank. A failed nonlinear fit
can also reflect the sample or starting values. Inspect {cmd:estat diagnostics}
and {cmd:estat weights, graph}. Compare a shorter window, unrestricted recent
observations in {help bumidas}, or {cmd:method(almon)}, {cmd:method(legendre)}
or {cmd:method(step)}. Match dates when comparing forecast accuracy.

{pstd}
For comparisons with other implementations check the lag direction, the
evaluation grid, endpoint convention and normalization. Compare effective
weights and fitted values. Here beta uses j/(K+1) and reports log shape
parameters. Different grids or parameter scales can give different estimates.

{pstd}{bf:A forecast is missing}{p_end}

{pstd}
Check the target row, its origin h intervals earlier, all selected suffixes and
any target-date controls. Restore the original {cmd:tsset} time variable and
increment. A gap in a required regressor can make the forecast missing. A
missing past innovation alone contributes zero.

{marker methods}{...}
{title:Methods and formulas}

{pstd}
Let m(s) include the intercept, HF contributions at s-h, LF terms and controls
as specified. An HF block of length K contributes the sum of w(j) times its
suffix j-1 at s-h for j = 1,...,K. An LF block of length P contributes its
values at s-h through s-h-P+1, each with its own coefficient.

{pstd}
Define the innovation recursively on the LF calendar. With q = 0 the sum is
empty.

{p 8 12 2}
u(s) = y(s) - m(s) - sum over j = 1,...,q of theta(j) u(s-h-j+1).

{pstd}
The conditional prediction is y(s) - u(s) when y(s) is observed. The estimator
imposes invertibility on 1 + theta(1) z^h + ... + theta(q) z^(h+q-1). A Schur
recursion includes zeros at powers below h. Each reflection coefficient must
have absolute value below 1 - 1e-8. The additional order-search rule is
described under {help rmidas##ma:Moving-average terms}.

{pstd}
With MA(0), polynomial and step regressions use scaled, rank-checked QR
least squares both in the search and in the final fit. Active normalized
kernels and positive MA orders require conditional nonlinear least squares.
Active normalized kernels use five deterministic starts. Other nonlinear
fits use three.

{pstd}
Levenberg-Marquardt iterations use the analytical Jacobian of the
innovations. After scaling the columns to unit length, the solver appends
the square root of the damping parameter times the identity matrix and
solves the augmented least-squares problem by QR. It then reverses the
column scaling for the update. This avoids forming the normal equations.

{pstd}
Each start allows up to 200 iterations. The command retains the smallest
positive RSS among converged, full-rank solutions eligible on that pass.
Multiple starts cannot guarantee a global minimum. The selected model is
refitted on the common sample under the same screening rule. Changing
{cmd:vce()} affects inference only.

{pstd}
Let RSS be the sum of squared innovations over N target dates. Let k count all
fitted coefficients, including controls, any intercept, shape parameters and MA
terms. The common innovation variance is excluded from k.

{p 8 12 2}
ll = -(N/2) [ln(2*pi) + 1 + ln(RSS/N)]{break}
IC = -2 ll + penalty*k

{pstd}
The penalty is ln(N) for BIC, 2 for AIC and 2 ln(ln(N)) for HQIC. Interpret IC
differences only for the same dependent variable on identical dates.

{pstd}
Let J be the Jacobian of the innovations with respect to the coefficients. The
default covariance is RSS/(N-k) times the inverse of the cross-product of J.
The robust and HAC alternatives use the same innovation derivatives and
the selected covariance is propagated to {cmd:estat weights}. All three
condition on the chosen specification. See
{help bumidas_postestimation##vce:Covariance estimation}.

{marker references}{...}
{title:References and citation}

{pstd}
Please cite the software and the paper by Lee and Snudden. Include the method
reference relevant to your specification.

{phang}
Ghysels, E., P. Santa-Clara, and R. Valkanov. 2004. The MIDAS touch:
Mixed data sampling regression models. CIRANO Working Paper 2004s-20.
{browse "https://www.cirano.qc.ca/files/publications/2004s-20.pdf":Working paper}.

{phang}
Snudden, S. 2026.
{browse "https://github.com/SSEconomics/bumidas-stata":BUMIDAS for Stata},
version 1.0.0. Statistical software.

{phang}
Lee, Q., and S. Snudden. 2025.
{it:Bottom-Up Mixed-Frequency Data Sampling (BUMIDAS)}. SSRN working paper
5312038.
{browse "https://doi.org/10.2139/ssrn.5312038":doi:10.2139/ssrn.5312038}.

{phang}
Ghysels, E., A. Sinko, and R. Valkanov. 2007. MIDAS regressions: Further
results and new directions. {it:Econometric Reviews} 26(1), 53-90.
{browse "https://doi.org/10.1080/07474930600972467":doi:10.1080/07474930600972467}.

{phang}
Babii, A., E. Ghysels, and J. Striaukas. 2022. Machine learning time series
regressions with an application to nowcasting.
{it:Journal of Business and Economic Statistics} 40(3), 1094-1106.
{browse "https://doi.org/10.1080/07350015.2021.1899933":doi:10.1080/07350015.2021.1899933}.

{phang}
Almon, S. 1965. The distributed lag between capital appropriations and
expenditures. {it:Econometrica} 33(1), 178-196.
{browse "https://doi.org/10.2307/1911894":doi:10.2307/1911894}.

{phang}
Foroni, C., M. Marcellino, and C. Schumacher. 2015. Unrestricted mixed data
sampling (MIDAS): MIDAS regressions with unrestricted lag polynomials.
{it:Journal of the Royal Statistical Society, Series A} 178(1), 57-82.
{browse "https://doi.org/10.1111/rssa.12043":doi:10.1111/rssa.12043}.

{phang}
Foroni, C., M. Marcellino, and D. Stevanovic. 2019. Mixed-frequency models with
moving-average components. {it:Journal of Applied Econometrics} 34(5), 688-706.
{browse "https://doi.org/10.1002/jae.2701":doi:10.1002/jae.2701}.

{marker author}{...}
{title:Author}

{pstd}
Stephen Snudden, Wilfrid Laurier University{break}
{browse "https://stephensnudden.com/":Author website}   {browse "https://github.com/SSEconomics/bumidas-stata":Software and examples}   {browse "https://github.com/SSEconomics/bumidas-stata/issues":Report an issue}

{marker alsosee}{...}
{title:Also see}

{psee}
{help mfcollapse}, {help bumidas}, {help umidas}

{psee}
{help tsset}, {help regress}, {help predict}, {help ereturn}, {help fvvarlist}, {help tsvarlist}
