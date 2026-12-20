{smcl}
{* *! version 1.0.0 19dec2026}{...}
{vieweralsosee "bumidas" "help bumidas"}{...}
{vieweralsosee "umidas" "help umidas"}{...}
{vieweralsosee "rmidas" "help rmidas"}{...}
{vieweralsosee "tsset" "help tsset"}{...}
{vieweralsosee "merge" "help merge"}{...}
{viewerjumpto "Description" "mfcollapse##description"}{...}
{viewerjumpto "Quick start" "mfcollapse##quickstart"}{...}
{viewerjumpto "Syntax" "mfcollapse##syntax"}{...}
{viewerjumpto "Options" "mfcollapse##options"}{...}
{viewerjumpto "History length" "mfcollapse##history"}{...}
{viewerjumpto "Dates and missing values" "mfcollapse##missing"}{...}
{viewerjumpto "Generated variables" "mfcollapse##generated"}{...}
{viewerjumpto "Examples" "mfcollapse##examples"}{...}
{viewerjumpto "Stored results" "mfcollapse##results"}{...}
{viewerjumpto "Diagnostics" "mfcollapse##diagnostics"}{...}
{viewerjumpto "References and citation" "mfcollapse##references"}{...}

{title:Title}

{phang}
{bf:mfcollapse} {hline 2} Create period averages and ordered high-frequency observations

{pstd}
{help mfcollapse##description:Description}   {help mfcollapse##quickstart:Quick start}   {help mfcollapse##syntax:Syntax}{break}
{help mfcollapse##options:Options}   {help mfcollapse##history:History length}   {help mfcollapse##missing:Dates and missing values}{break}
{help mfcollapse##generated:Generated variables}   {help mfcollapse##examples:Examples}   {help mfcollapse##results:Stored results}{break}
{help mfcollapse##diagnostics:Diagnostics}   {help mfcollapse##references:References and citation}{p_end}

{marker description}{...}
{title:Description}

{pstd}
{cmd:mfcollapse} changes the data in memory to one observation per occupied
lower-frequency (LF) period. For each numeric series it saves an arithmetic
average, a count and the latest high-frequency (HF) observations in separate
columns. It declares the new time variable with {help tsset}.

{pstd}
{bf:Save the source data first.} Only the converted date and the generated
variables remain after a successful call. Use {help preserve} and
{help restore} if you want to return to the source data. If construction fails,
the command restores the input.

{marker quickstart}{...}
{title:Quick start}

{pstd}
Assume {cmd:date} contains daily Stata dates and {cmd:oil} is observed on
trading days. To retain about two months of observations for forecasting, run

{p 4 8 2}{cmd:mfcollapse oil, date(date) frequency(monthly) periods(2)}{p_end}
{p 4 8 2}{cmd:return list}{p_end}
{p 4 8 2}{cmd:list date oil_ave oil_nhf oil_ld0 oil_ld1 in 1/5}{p_end}

{pstd}
Each monthly row now contains the mean, the number of quotes and individual
daily observations, starting with the most recent. Use the stub {cmd:oil_ld} in
a forecasting command. The following model predicts the next monthly average
using the latest two quotes.

{p 4 8 2}{cmd:bumidas oil_ave, hf(oil_ld=2)}{p_end}

{pstd}
For a reproducible exercise without input files, see
{help mfcollapse##examples:Examples}.

{marker syntax}{...}
{title:Syntax}

{p 8 19 2}
{cmd:mfcollapse} {varlist} {ifin}{cmd:,} {opt date(varname)}
{opt freq:uency(name)} [{it:options}]

{synoptset 23 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Required}
{synopt:{opt date(varname)}}numeric HF date with a supported display format{p_end}
{synopt:{opt freq:uency(name)}}target frequency, weekly, monthly or quarterly{p_end}
{syntab:History length (choose one)}
{synopt:{opt per:iods(#)}}retain a nominal number of LF periods{p_end}
{synopt:{opt lags(#)}}set the largest suffix, including zero{p_end}
{synopt:{opt ar(#)}}set a conventional order, default {cmd:ar(1)}{p_end}
{syntab:Observation schedule}
{synopt:{opt anch:or(varname)}}series defining the common schedule, default first series{p_end}
{synoptline}
{p2colreset}{...}

{pstd}
Supply one or more numeric variables. Keep the date variable out of
{it:varlist}. The {cmd:if} and {cmd:in} qualifiers select source observations
before sorting, checking dates and constructing histories. Only those
observations can supply lagged values.

{marker options}{...}
{title:Options}

{phang}
{opt date(varname)} identifies the source date. Its display format must begin
with {cmd:%td}, {cmd:%tw} or {cmd:%tm}. Each selected date must be a distinct,
nonmissing integer, even on rows with missing series values. The input need not
be {cmd:tsset}.

{phang}
{opt freq:uency(name)} sets the lower target frequency. Use the full word
{cmd:weekly}, {cmd:monthly} or {cmd:quarterly}. The date variable retains its
name and receives the target format.

{p2colset 5 23 25 2}{...}
{synoptline}
{p2col:{cmd:%td  daily}}weekly (%tw), monthly (%tm) or quarterly (%tq){p_end}
{p2col:{cmd:%tw  weekly}}monthly (%tm) or quarterly (%tq){p_end}
{p2col:{cmd:%tm  monthly}}quarterly (%tq){p_end}
{synoptline}
{p2colreset}{...}

{pstd}
Daily observations are assigned by their dates. Weekly and monthly observations
are assigned by the first day returned by {cmd:dofw()} or {cmd:dofm()}. For a
week spanning two months the whole observation belongs to the month containing
that first day. To assign by an actual release date, use the recorded daily
release date.

{pstd}{bf:Weekly quotes and publication dates}{p_end}

{pstd}
Use a numeric daily date formatted {cmd:%td} for a quote observed weekly
on a known day. Keep one row per release. A four-term block then retains
four quotes. Leave intervening days absent. A %tw identifier loses the
specific day and can assign a quote to the previous month. For example,
{cmd:dofw(wofd(mdy(6,2,2025)))} falls in May. Two late-December quotes
can even have the same Stata week and fail the uniqueness check. A
{cmd:%tw} input triggers an explanatory note. Use it for observations
intended to be assigned by the start of the Stata week.

{pstd}
Changing a weekly display format to {cmd:%td} cannot recover the date.
Use the source's recorded day. For month-end forecasting, if a June 30
price is first published July 1, use July 1 when building the block of
available prices. Preserve the June 30 measurement date separately for a
calendar average. Verify the historical release schedule and vintage.
For example, EIA weekly retail gasoline release days changed in April 2025.
See the {browse "https://www.eia.gov/petroleum/gasdiesel/notice.php":EIA notice}.

{phang}
{opt per:iods(#)} takes a positive integer P. The number of retained terms is
round(P*m), where m is the mean number of observations per occupied LF period
as defined below. This option matches the {cmd:p} suffix in an estimator when
both use the same m.

{phang}
{opt lags(#)} takes a nonnegative maximum suffix L. It generates L+1 terms,
including suffix 0. Use {cmd:lags(0)} for the latest value alone, or
{cmd:lags(3)} to keep four observations. The average and count are always
generated.

{phang}
{opt ar(#)} takes a positive integer p. It creates suffixes 0 through p(n-1),
with n = ceil(m). The default is {cmd:ar(1)} if you omit all three history
options. It controls the number of saved columns only. No autoregression is
estimated.

{phang}
{opt anch:or(varname)} chooses one of the series in {it:varlist}. The first
series is the default. Every other series must be observed on exactly the same
selected rows as the anchor. Rows with a missing anchor are then removed.
Choosing another anchor cannot reconcile different schedules.

{marker remarks}{...}

{marker history}{...}
{title:History length}

{pstd}{bf:How many columns are needed?}{p_end}

{pstd}
For each occupied period count the observed source rows. If at least three
periods are occupied, omit the first and last from the mean m because they may
be incomplete. Otherwise average all occupied periods. Interior periods with
partial coverage count toward m. Empty periods do not. The edge periods remain
in the output. If a month is still open, {cmd:x_ave} and {cmd:x_nhf}
describe only observations available so far. Excluding the edge month
from the calculation of m does not turn it into a completed average.
Check coverage before using it as a target or predictor.

{pstd}
Suppose the mean is 21.7 trading days per month, so n = 22. The following
alternatives illustrate the difference between a count and a largest suffix.

{p2colset 5 22 24 2}{...}
{synoptline}
{p2col:{cmd:lags(1)}}2 terms, suffixes 0 and 1{p_end}
{p2col:{cmd:periods(1)}}22 terms, suffixes 0 through 21{p_end}
{p2col:{cmd:periods(2)}}43 terms, suffixes 0 through 42{p_end}
{p2col:{cmd:ar(1)}}22 terms, suffixes 0 through 21{p_end}
{p2col:{cmd:ar(2)}}43 terms, suffixes 0 through 42{p_end}
{p2col:{cmd:lags(43)}}44 terms, suffixes 0 through 43{p_end}
{synoptline}
{p2colreset}{...}

{pstd}
To save only the last two quotes, use {cmd:lags(1)} here. To include both in
the regression, use {cmd:hf(oil_ld=2)}. To prepare two nominal periods,
{cmd:periods(2)} rounds 2*21.7 only once. A fixed observation count does not
always cover exactly two calendar months.

{pstd}
The {cmd:ar(p)} rule provides one more column than the p(n-1) terms used by the
{cmd:porder(p)} shorthand in {help umidas} and {help rmidas}. For example, with
three months in each quarter, {cmd:ar(2)} produces five terms and
{cmd:periods(2)} produces six. Conventional order 2 uses four.

{pstd}
The largest requested suffix must be less than the total number of retained
source observations. For rolling samples or merges, consider {cmd:lags()} with
enough spare history for the largest ratio you intend to use.

{marker missing}{...}
{title:Dates and missing values}

{pstd}{bf:How dates and suffixes differ}{p_end}

{pstd}
Number the retained observations from 1 to N in date order. Let i(t) index the
last retained observation in LF period t. Then {cmd:x_ld0} is x[i(t)] and
{cmd:x_ldj} denotes x[i(t)-j]. If i(t)-j is below 1, the corresponding cell is
missing. The sequence continues across period boundaries.

{pstd}
If the last three recorded prices are 70 on Friday, 71 on Monday and 73 on
Wednesday, with no Tuesday quote, the suffixes at that Wednesday are 73, 71 and
70. The absent Tuesday creates no extra suffix. The average uses every recorded
price in the period with equal weight. There is no interpolation, calendar-day
weighting or carry-forward.

{pstd}
A period without a retained observation has no row. The resulting LF series can
have calendar gaps. The earlier suffixes count actual quotes, whereas LF lags
in an estimator follow the declared calendar. Use {help tsfill} if you need
explicit rows for empty periods and decide how to treat those missing values.

{pstd}{bf:Different schedules}{p_end}

{pstd}
Collapse series sharing an observation schedule together. For example, with two
daily prices observed on the same dates, use

{p 4 8 2}{cmd:mfcollapse oil brent, date(day) frequency(monthly) ///}{p_end}
{p 8 12 2}{cmd:lags(42) anchor(brent)}{p_end}

{pstd}
Build daily oil and weekly gasoline separately. Merge by the resulting monthly
date, retaining the counts and metadata of each block. A single shared date on
the output does not imply that the two last quotes were observed on the same
day.

{marker generated}{...}
{title:Generated variables}

{pstd}
For input {cmd:x} and {cmd:date(date)}, the output contains

{p2colset 5 20 22 2}{...}
{synoptline}
{p2col:{cmd:date}}one sorted, unique LF date per occupied period{p_end}
{p2col:{cmd:x_ave}}arithmetic mean of the observed x values in that period{p_end}
{p2col:{cmd:x_nhf}}number of x observations used for that average{p_end}
{p2col:{cmd:x_ld0}}last observed value in the period{p_end}
{p2col:{cmd:x_ld1}}value immediately preceding x_ld0, if retained{p_end}
{p2col:{cmd:x_ld2, ...}}earlier observations through the chosen maximum suffix{p_end}
{synoptline}
{p2colreset}{...}

{pstd}
The mean depends only on the current period. The history length controls which
individual observations are saved. Even {cmd:lags(0)} retains the full period
mean and count.

{pstd}{bf:Characteristics for later estimation}{p_end}

{pstd}
Use {cmd:char list x_ld0[]} to inspect the following variable characteristics
on the most recent value.

{p2colset 5 31 33 2}{...}
{synoptline}
{p2col:{cmd:mfcollapse_hfmean}}unrounded mean count m{p_end}
{p2col:{cmd:mfcollapse_hfn}}integer ceiling of m{p_end}
{p2col:{cmd:mfcollapse_count}}name of the count variable, here {cmd:x_nhf}{p_end}
{p2col:{cmd:mfcollapse_frequency}}target frequency{p_end}
{synoptline}
{p2colreset}{...}

{pstd}
The dataset characteristics {cmd:source_frequency}, {cmd:lf_frequency},
{cmd:hfn}, {cmd:maxlag} and {cmd:anchor} describe the collapse. After a merge,
use the separate variables and their characteristics for block-specific
information. See {help char}.

{pstd}
The estimators recompute ratios from counts on the marked training dates when
possible. A shorter training window can change the required count. Keep the
{cmd:_nhf} variables and update the metadata if you rename them. If a
transformation creates a new stub without these characteristics, supply
{cmd:hfn()} at estimation or choose explicit counts.

{marker examples}{...}
{title:Examples}

{pstd}
Run each numbered example as a separate do-file or selection. Save any open
data first. Both examples generate their own data and begin with {cmd:clear}.

{pstd}{bf:1. Check the construction by hand}{p_end}

{p 4 8 2}{cmd:clear}{p_end}
{p 4 8 2}{cmd:set obs 12}{p_end}
{p 4 8 2}{cmd:generate long time = ym(2020,1) + _n - 1}{p_end}
{p 4 8 2}{cmd:format time %tm}{p_end}
{p 4 8 2}{cmd:generate x = _n}{p_end}
{p 4 8 2}{cmd:mfcollapse x, date(time) frequency(quarterly)}{p_end}
{p 4 8 2}{cmd:return list}{p_end}
{p 4 8 2}{cmd:list time x_nhf x_ave x_ld0 x_ld1 x_ld2, noobs}{p_end}
{p 4 8 2}{cmd:assert x_ld0==3 & x_ld1==2 & x_ld2==1 in 1}{p_end}
{p 4 8 2}{cmd:assert x_ave==2 & x_nhf==3 in 1}{p_end}

{pstd}
For the first quarter of 2020, January through March have values 1, 2 and 3.
The average is 2 and the ordered block is 3, 2, 1. The default {cmd:ar(1)}
saves three terms because m = n = 3.

{pstd}{bf:2. Combine daily oil and weekly gasoline}{p_end}

{p 4 8 2}{cmd:clear}{p_end}
{p 4 8 2}{cmd:set seed 198411}{p_end}
{p 4 8 2}{cmd:tempfile petrol}{p_end}
{p 4 8 2}{cmd:set obs 1304}{p_end}
{p 4 8 2}{cmd:generate long date = mdy(1,4,1999)+7*(_n-1)}{p_end}
{p 4 8 2}{cmd:format date %td}{p_end}
{p 4 8 2}{cmd:assert dow(date)==1}{p_end}
{p 4 8 2}{cmd:generate double gas = rnormal()}{p_end}
{p 4 8 2}{cmd:mfcollapse gas, date(date) frequency(monthly) periods(2)}{p_end}
{p 4 8 2}{cmd:assert inlist(gas_nhf,4,5)}{p_end}
{p 4 8 2}{cmd:save `petrol'}{p_end}
{p 4 8 2}{cmd:clear}{p_end}
{p 4 8 2}{cmd:set obs 9131}{p_end}
{p 4 8 2}{cmd:generate long date = mdy(1,1,1999)+_n-1}{p_end}
{p 4 8 2}{cmd:format date %td}{p_end}
{p 4 8 2}{cmd:drop if inlist(dow(date),0,6)}{p_end}
{p 4 8 2}{cmd:generate double oil = rnormal()}{p_end}
{p 4 8 2}{cmd:mfcollapse oil, date(date) frequency(monthly) periods(2)}{p_end}
{p 4 8 2}{cmd:merge 1:1 date using `petrol', assert(match) nogenerate}{p_end}
{p 4 8 2}{cmd:tsset date}{p_end}
{p 4 8 2}{cmd:assert _N==300}{p_end}

{p 4 8 2}{cmd:list date oil_nhf gas_nhf oil_ld0 gas_ld0 in 1/5, noobs}{p_end}
{p 4 8 2}{cmd:char list oil_ld0[]}{p_end}
{p 4 8 2}{cmd:char list gas_ld0[]}{p_end}

{pstd}
Each Monday is an observation date and an assumed release date. The datasets
share 300 months. Oil has 43 slots and weekly gasoline has 9. The merge
checks that both cover the entire interval. In applications examine unmatched
dates before dropping them. A daily date variable does not change the
sampling frequency of weekly gasoline.

{pstd}
Continue with {help bumidas##fixedexample:step 2 of the inflation example} to
estimate a mixed-frequency equation. With your own monthly outcome, merge its
data by the same monthly date and issue {cmd:tsset date} again.

{pstd}{bf:Other conversions}{p_end}

{pstd}
The repository file {cmd:examples/mfcollapse_example.do} also illustrates
missing daily prices, three series with a common schedule, monthly-to-quarterly
conversion and an explicit maximum suffix.

{marker results}{...}
{title:Stored results}

{pstd}
{cmd:mfcollapse} stores the following in {cmd:r()}. Use {cmd:return list}
immediately after the command. Save any values needed later before another
r-class command replaces them.

{synoptset 24 tabbed}{...}
{syntab:Scalars}
{synopt:{cmd:r(N_hf)}}retained source observations after removing missing anchor rows{p_end}
{synopt:{cmd:r(N_lf)}}occupied target periods in the output{p_end}
{synopt:{cmd:r(N_dropped)}}selected rows removed for a missing anchor{p_end}
{synopt:{cmd:r(hfmean)}}mean count m before rounding{p_end}
{synopt:{cmd:r(hfn)}}ceiling of the mean count{p_end}
{synopt:{cmd:r(terms)}}number of individual HF columns per series{p_end}
{synopt:{cmd:r(maxlag)}}largest suffix, equal to {cmd:r(terms)} minus one{p_end}
{synopt:{cmd:r(ar)}}order if the default or explicit {cmd:ar()} rule was used{p_end}
{synopt:{cmd:r(periods)}}number of periods if {cmd:periods()} was used{p_end}
{syntab:Macros}
{synopt:{cmd:r(date)}}name of the converted date variable{p_end}
{synopt:{cmd:r(varlist)}}input series in the specified order{p_end}
{synopt:{cmd:r(anchor)}}series defining the observation schedule{p_end}
{synopt:{cmd:r(source_frequency)}}daily, weekly or monthly{p_end}
{synopt:{cmd:r(frequency)}}weekly, monthly or quarterly{p_end}
{synopt:{cmd:r(lagrule)}}applied rule with its argument, for example {cmd:lags(5)}{p_end}
{synoptline}
{p2colreset}{...}

{pstd}
The sum of {cmd:x_nhf} over output dates equals {cmd:r(N_hf)}. The sum of
{cmd:r(N_hf)} and {cmd:r(N_dropped)} equals the number of selected source rows.
The {cmd:lags()} argument is available as {cmd:r(maxlag)}.

{marker diagnostics}{...}
{title:Diagnostics}

{pstd}{bf:Date errors}{p_end}

{pstd}
Check {cmd:describe date}, {cmd:isid date} and {cmd:duplicates report date}. A
string, timestamp, business-calendar index or integer such as 20260131 must
first be converted to a supported Stata date. Changing the display format alone
cannot convert the underlying value. See {help datetime}.

{pstd}{bf:Different observation schedules}{p_end}

{pstd}
For two series, inspect {cmd:list date x z if missing(x)!=missing(z)}. Correct
data errors or collapse the series separately. With no overlap between source
dates, filtering to complete rows would lose both histories.

{pstd}{bf:Insufficient history or invalid generated names}{p_end}

{pstd}
Shorten the requested history or supply earlier observations. If you need
earlier predictors for an evaluation period, collapse the longer history and
restrict target dates at estimation. Use short input names so the longest
generated suffix fits within the Stata variable-name limit. Check that
generated names do not conflict with retained inputs.

{marker references}{...}
{title:References and citation}

{pstd}
Please cite the software and the paper by Lee and Snudden. Include the method
reference relevant to your specification.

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
Benmoussa, A. A., R. Ellwanger, and S. Snudden. 2026. Carpe diem: Can daily oil
prices improve model-based forecasts of the real price of crude oil?
{it:International Journal of Forecasting} 42(1), 281-295.
{browse "https://doi.org/10.1016/j.ijforecast.2025.02.009":doi:10.1016/j.ijforecast.2025.02.009}.

{marker author}{...}
{title:Author}

{pstd}
Stephen Snudden, Wilfrid Laurier University{break}
{browse "https://stephensnudden.com/":Author website}   {browse "https://github.com/SSEconomics/bumidas-stata":Software and examples}   {browse "https://github.com/SSEconomics/bumidas-stata/issues":Report an issue}

{marker alsosee}{...}
{title:Also see}

{psee}
{help bumidas}, {help umidas}, {help rmidas}

{psee}
{help tsset}, {help merge}, {help char}, {help tsfill}, {help preserve}
