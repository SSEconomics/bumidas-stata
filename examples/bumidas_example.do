// BUMIDAS for Stata 1.0.0 | Monthly inflation with daily oil and daily gasoline.
// These are synthetic price changes. The markets have different closing days.
// For the weekly gasoline variant see examples/mfcollapse_example.do.
clear
set seed 198411
tempfile petrol
set obs 9131
generate long date = mdy(1,1,1999)+_n-1
format date %td
drop if inlist(dow(date),0,6) | (month(date)==7 & day(date)==4)
generate double gas = rnormal()
mfcollapse gas, date(date) frequency(monthly) periods(2)
save `petrol'

clear
set obs 9131
generate long date = mdy(1,1,1999)+_n-1
format date %td
drop if inlist(dow(date),0,6)
generate double oil = rnormal()
mfcollapse oil, date(date) frequency(monthly) periods(2)
merge 1:1 date using `petrol', assert(match) nogenerate
tsset date
assert _N==300 & oil_nhf>=gas_nhf & gas_nhf>=19

// All simulated variables are observed at the end of their reference month.
generate double ip = rnormal()
generate double u = rnormal()
generate double inflation = u
replace inflation = 0.4*L.inflation - 0.15*L2.inflation + 0.18*L.ip ///
    + 0.3*L.oil_ld0 + 0.2*L.gas_ld1 + u + 0.45*L.u if _n>2

// Start with two daily oil quotes, four daily gas quotes and no MA terms.
bumidas inflation, hf(oil_ld=2 gas_ld=4) lf(inflation=2 ip=1) regression
assert e(ma)==0 & e(N)==298

// The simulation above also supplies a known MA(1) component.
bumidas inflation, hf(oil_ld=2 gas_ld=4) lf(inflation=2 ip=1) ma(1) regression
predict double fit
predict double innovation, residuals
assert abs(inflation-fit-innovation)<1e-9 if e(sample)

// Select blocks at MA(0), then compare three orders at the winning structure.
bumidas inflation, hf(oil_ld=0/5 gas_ld=0/4) lf(inflation=0/2 ip=0/1) ma(0/2)
matrix list e(orders)
display "Selected aggregate MA order = " e(ma)

// Search individual counts through two nominal months, subject to fixed minima.
bumidas inflation, hf(oil_ld=2/2p gas_ld=4/2p) lf(inflation=2 ip=1) search(recursive)
matrix list e(path)

// Forecast the last month with information through the preceding month.
local origin = _N-1
bumidas inflation in 1/`origin', hf(oil_ld=2 gas_ld=4) lf(inflation=2 ip=1) ma(0/1)
predict double forecast in L
assert !missing(forecast) in L
list date inflation forecast in L, noobs

// Alternative publication schedule. CPI and IP arrive one month late.
// At the end of December 2020, November is the last released target.
// Daily prices through December remain available for the March forecast.
generate double infl_known = L.inflation
generate double ip_known = L.ip
local T = tm(2020m12)
bumidas inflation if date<=`T'-1, hf(oil_ld=2 gas_ld=4) ///
    lf(infl_known=2 ip_known=1) horizon(3) vce(hac nwest 3)
predict double f3 if date==`T'+3
assert !missing(f3) if date==`T'+3
list date inflation f3 if date==`T'+3, noobs
