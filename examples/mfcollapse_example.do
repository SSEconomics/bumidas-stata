// -----------------------------------------------------------------------------
// mfcollapse_example.do
// Examples for mfcollapse
// BUMIDAS for Stata
// Version: 1.0.0
// -----------------------------------------------------------------------------
// Author: Stephen Snudden, PhD
// Wilfrid Laurier University
// Website: https://stephensnudden.com/
// Repository: https://github.com/SSEconomics/bumidas-stata
// -----------------------------------------------------------------------------
//
// This file demonstrates the main mfcollapse workflow for converting
// higher-frequency data to a lower-frequency dataset while retaining the
// high-frequency observations needed for mixed-frequency modeling.
//
// See help mfcollapse for complete syntax and option documentation.
// -----------------------------------------------------------------------------

clear
set more off

// -----------------------------
// Example 1: Daily -> monthly
// -----------------------------

clear
set obs 900

// Daily calendar
gen time = mdy(1,1,2020) + _n - 1
format time %td

// Keep weekdays only
drop if inlist(dow(time),0,6)

// Example daily series
gen x = 100 + _n

// Missing daily observations are allowed
replace x = . if inlist(time, ///
    mdy(1,20,2020), ///
    mdy(2,17,2020))

list time x in 1/10

mfcollapse x, date(time) frequency(monthly) periods(2)

list in 1/5
return list


// -----------------------------
// Example 2: Multiple HF variables
// -----------------------------

clear
set obs 900

gen time = mdy(1,1,2020) + _n - 1
format time %td
drop if inlist(dow(time),0,6)

gen x1 = 100 + _n
gen x2 = 200 + 2*_n
gen x3 = 300 + 3*_n

// Variables on the same tab/schedule share missing dates
replace x1 = . if time==mdy(1,20,2020)
replace x2 = . if time==mdy(1,20,2020)
replace x3 = . if time==mdy(1,20,2020)

mfcollapse x1 x2 x3, ///
    date(time) frequency(monthly) ar(1)

list time x1_ld0 x1_ld1 x1_ave ///
          x2_ld0 x2_ld1 x2_ave

return list


// -----------------------------
// Example 3: Monthly -> quarterly
// -----------------------------

clear
set obs 900

gen time = ym(2020,1) + _n - 1
format time %tm

gen x = 100 + _n

mfcollapse x, date(time) frequency(quarterly)

list in 1/5
return list


// -----------------------------
// Example 4: Explicit lag length
// -----------------------------

clear
set obs 900

gen time = mdy(1,1,2020) + _n - 1
format time %td
drop if inlist(dow(time),0,6)

gen x = 100 + _n

// Create lag 0 through lag 10 directly
mfcollapse x, ///
    date(time) frequency(monthly) lags(10)

return list
describe

// 5. Daily oil and weekly gasoline on separate calendars.
// Each quote is known on its recorded date here. Replace this date with the
// release date when the information arrives later. Never fill intervening days.
clear
set seed 198411
tempfile petrol
set obs 1304
generate long date = mdy(1,4,1999)+7*(_n-1)
format date %td
assert dow(date)==1
generate double gas = rnormal()
mfcollapse gas, date(date) frequency(monthly) periods(2)
assert inlist(gas_nhf,4,5)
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
assert _N==300
list date oil_nhf gas_nhf oil_ld0 gas_ld0 in 1/5, noobs
// There are four or five Monday quotes per month, one slot per observed quote.
generate double y = .3*L.oil_ld0 + .2*L.gas_ld1 + rnormal()
bumidas y, hf(oil_ld=1p/2p gas_ld=1p/2p) common
assert e(N_models)==2
matrix list e(hfterms)
di _newline as result "mfcollapse examples completed."
