// BUMIDAS for Stata 1.0.0 | Fixed-estimate US monthly inflation forecasts.
// From the repository root with the package installed or stata/ on adopath:
// do applications/inflation_example.do           // bundled CSVs and 45 checks
// do applications/inflation_example.do fred      // optional live update
// do applications/inflation_example.do "folder"  // own CSV pair or original inputs
// The original inputs are DataM.csv (year,m,cpi_us) and DataD.xlsx with sheets
// wti and gasg (numeric YYYYMMDD date and a column named after the sheet).
// All inputs are read only. See applications/README.md for dates and definitions.
version 15.0
args input
clear
set more off
local bundled = inlist(lower("`input'"),"", "check")
local live = (lower("`input'")=="fred")
local folder "`input'"
if `bundled' local folder "applications"
local T = tm(2010m12)
local final = tm(2024m12)
tempfile panel
local csv 0
if !`live' {
    capture confirm file "`folder'/inflation_monthly.csv"
    local csv = (_rc==0)
    if `bundled' | `csv' {
        confirm file "`folder'/inflation_monthly.csv"
        confirm file "`folder'/inflation_daily.csv"
    }
    else {
        confirm file "`folder'/DataM.csv"
        confirm file "`folder'/DataD.xlsx"
    }
}
if `bundled' di as text "Frozen data extract 20 Dec 2026, January 1988 through December 2024"
if `live' di as text "FRED retrieval " c(current_date) "   CPIAUCSL DCOILWTICO DGASUSGULF"
if !`bundled' di as txt "Alternative vintage. Frozen numeric references do not apply."

// Single vintage with a one-month CPI publication lag. Daily prices are
// assumed available by month end. Actual EIA postings may occur later.
if `live' {
    import fred CPIAUCSL, clear
    generate int month = mofd(daten)
    generate double cpi = CPIAUCSL
}
else {
    local monthly "DataM.csv"
    if `csv' local monthly "inflation_monthly.csv"
    import delimited using "`folder'/`monthly'", varnames(1) case(lower) stringcols(_all) clear
    generate int month = ym(real(year),real(m))
    generate double cpi = real(cpi_us)
}
keep month cpi
format month %tm
keep if inrange(month,tm(1988m1),`final')
isid month, sort
assert month==tm(1988m1)+_n-1 & cpi>0 & cpi<.
assert _N==444 & month[_N]==`final'
tsset month
generate double infl = 100*(cpi/L.cpi-1)
generate double known = L.infl
save `panel'

// Blank cells record nontrading days for an individual series. Collapse
// each market separately so an absent quote never shifts the other block.
foreach src in wti gasg {
    local id DCOILWTICO
    local stub oil
    if "`src'"=="gasg" {
        local id DGASUSGULF
        local stub gas
    }
    if `live' {
        import fred `id', clear
        generate long month = daten
        generate double `src' = `id'
    }
    else {
        if `csv' {
            import delimited using "`folder'/inflation_daily.csv", varnames(1) case(lower) stringcols(_all) clear
            keep date `src'
            generate long priceday = real(date)
            generate double value = real(`src')
            assert !missing(value) | inlist(strtrim(`src'),"",".")
            drop date `src'
            rename priceday date
            rename value `src'
        }
        else {
            import excel using "`folder'/DataD.xlsx", sheet("`src'") firstrow case(lower) clear
        }
        generate long month = mdy(mod(floor(date/100),100),mod(date,100),floor(date/10000))
    }
    format month %td
    isid month, sort
    keep if inrange(mofd(month),tm(1988m1),`final')
    mfcollapse `src', date(month) frequency(monthly) lags(47)
    if `bundled' {
        local quotes = r(N_hf)
        assert `quotes'==cond("`src'"=="wti",9316,9297)
    }
    merge 1:1 month using `panel', assert(match) nogenerate
    tsset month
    // Compare the j-th most recent quote with the same slot one month earlier.
    forvalues j=0/47 {
        generate double `stub'`j' = 100*(`src'_ld`j'/L.`src'_ld`j'-1)
    }
    char `stub'0[mfcollapse_count] "`src'_nhf"
    save `panel', replace
}

// Each group of three rows gives MSFE, first forecast and last forecast.
// Independent least squares with all 484 BIC candidates per horizon.
// See tests/application_reference.py. The frozen checks use double precision.
tempname expected ord
// reference inflation
matrix `expected' = ( ///
    .0751628320037, .0494904140890, .0509590846758, .0627325435335, .0538491542161 \ ///
    .2227794920619, .2106544173775, .2330064694291, .2631556062634, .2324712602044 \ ///
    .2301038178542, .1770034540493, .1711077966483, .2562762035508, .1988423853890 \ ///
    .0753928757779, .0840034151300, .0828893347564, .0930118807337, .0885198873053 \ ///
    .2301190701548, .1870413483808, .1852347947733, .2744953539026, .2526919326722 \ ///
    .2265279714434, .1915065066902, .2145179851498, .1870059843425, .2218842675035 \ ///
    .0793871820024, .0791046869138, .0786497000555, .0870877940585, .0822458163332 \ ///
    .2249348132781, .2813492809134, .2791468584914, .2596858556479, .2676303055078 \ ///
    .2416946594441, .1756806222718, .1992643169407, .2951848733715, .2220855307086 )

// At the December 2010 origin CPI is available through November. All
// equations are fitted once. At later origins update regressors only.
local begin = `T'+12
generate byte score = inrange(month,`begin',`final')
local firstrow = `begin'-month[1]+1
assert month[`firstrow']==tm(2011m12) & _N-`firstrow'+1==157
matrix MSFE = J(3,5,.)
matrix rownames MSFE = h1 h3 h12
matrix colnames MSFE = AR1 BUMIDAS BUMIDAS_BIC UMIDAS RMIDAS
matrix BIC_terms = J(3,2,.)
matrix rownames BIC_terms = h1 h3 h12
matrix colnames BIC_terms = oil gasoline
local row 0
foreach h in 1 3 12 {
    local ++row
    local r = 3*`row'-2
    local opts "horizon(`h') ma(0)"
    if `h'>1 local opts "`opts' vce(hac nwest `h')"
    local train "if inrange(month,tm(1989m1),`T'-1)"
    forvalues j=1/5 {
        display as text "Inflation   h=" `h' "   model " `j' " of 5"
        if `j'==1 bumidas infl `train', lf(known=1) `opts'
        // Fixed asymmetric counts illustrate separate choices for each market.
        if `j'==2 bumidas infl `train', hf(oil=2 gas=4) lf(known=2) `opts'
        if `j'==3 {
            bumidas infl `train', hf(oil=0/1p gas=0/1p) lf(known=2) search(full) ic(bic) `opts'
            matrix `ord'=e(orders)
            matrix BIC_terms[`row',1]=`ord'[1,1]
            matrix BIC_terms[`row',2]=`ord'[1,2]
            if `bundled' {
                assert e(N_models)==484 & e(N)==cond(`h'==12,260,263)
                assert `ord'[1,1]==1 & `ord'[1,2]==(`h'!=12)
            }
        }
        if `j'==4 umidas infl `train', hf(oil=1p gas=1p) lf(known=2) `opts'
        if `j'==5 rmidas infl `train', hf(oil=1p gas=1p) lf(known=2) method(almon) degree(2) `opts'
        assert e(last)==`T'-1 & e(ma)==0
        predict double f`h'_`j' if score
        assert !missing(f`h'_`j',infl) if score
        estat accuracy if score
        matrix MSFE[`row',`j'] = r(msfe)
        assert r(N)==157 & r(first)==`begin' & r(last)==`final'
        if `bundled' {
            assert abs(MSFE[`row',`j']-`expected'[`r',`j'])<1e-7
            assert abs(f`h'_`j'[`firstrow']-`expected'[`r'+1,`j'])<1e-7
            assert abs(f`h'_`j'[_N]-`expected'[`r'+2,`j'])<1e-7
        }
    }
}
display "Daily terms selected on the training sample"
matrix list BIC_terms, format(%4.0f)
display "MSFE in squared percentage points, 157 targets from December 2011 through December 2024"
matrix list MSFE, format(%12.8f)
if `bundled' di as result "Inflation checks passed for 15 MSFEs, 30 endpoint forecasts and all BIC counts."
