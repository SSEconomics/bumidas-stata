*! version 1.0.0 19dec2026
program define mfcollapse, rclass
    version 11.0

    syntax varlist(min=1 numeric) [if] [in], ///
        DATE(varname numeric) FREQuency(string) ///
        [AR(numlist integer max=1 >=1) LAGS(numlist integer max=1 >=0) ///
        PERiods(numlist integer max=1 >=1) ///
        ANCHor(varname numeric)]

    // -----------------------------
    // Parse and validate options
    // -----------------------------

    if "`ar'"=="" local ar -1
    if "`lags'"=="" local lags -1
    if "`periods'"=="" local periods -1
    local frequency = lower("`frequency'")

    if !inlist("`frequency'","weekly","monthly","quarterly") {
        di as error "frequency() must be weekly, monthly, or quarterly"
        exit 198
    }

    // Infer source frequency from the date display format.
    // mofd(), qofd(), and wofd() require daily (%td) dates, so
    // weekly and monthly source dates are converted below before use.
    local dfmt : format `date'
    local fmt3 = substr("`dfmt'",1,3)

    if "`fmt3'"=="%td" {
        local source_frequency "daily"
        local srank 1
    }
    else if "`fmt3'"=="%tw" {
        local source_frequency "weekly"
        local srank 2
    }
    else if "`fmt3'"=="%tm" {
        local source_frequency "monthly"
        local srank 3
    }
    else {
        di as error "date() must have a %td, %tw, or %tm display format"
        exit 198
    }

    if "`frequency'"=="weekly"       local trank 2
    else if "`frequency'"=="monthly" local trank 3
    else                                local trank 4

    if `trank'<=`srank' {
        di as error ///
            "frequency() must be lower than the source frequency (`source_frequency')"
        exit 198
    }

    if (`ar'!=-1) + (`lags'!=-1) + (`periods'!=-1) > 1 {
        di as error "choose only one of ar(), lags(), and periods()"
        exit 198
    }

    // Default is ar(1)
    if `periods'!=-1 & `periods'<1 {
        di as error "periods() must be positive"
        exit 198
    }
    if `ar'==-1 & `lags'==-1 & `periods'==-1 local ar 1

    if `ar'!=-1 & `ar'<1 {
        di as error "ar() must be a positive integer"
        exit 198
    }

    if `lags'!=-1 & `lags'<0 {
        di as error "lags() must be a nonnegative integer"
        exit 198
    }

    // date() cannot also be one of the collapsed variables
    foreach v of local varlist {
        if "`v'"=="`date'" {
            di as error "date() may not also be included in varlist"
            exit 198
        }
    }

    // Default anchor is the first variable in varlist
    if "`anchor'"=="" local anchor : word 1 of `varlist'

    // anchor() must be one of the variables being collapsed
    local anchorok 0
    foreach v of local varlist {
        if "`v'"=="`anchor'" local anchorok 1
    }

    if !`anchorok' {
        di as error "anchor() must identify a variable in varlist"
        exit 198
    }

    marksample touse, novarlist

    // Protect the user's data if an error occurs during construction
    preserve

    quietly keep if `touse'
    quietly keep `date' `varlist'

    if _N==0 {
        di as error "no observations"
        exit 2000
    }

    if "`source_frequency'"=="weekly" {
        di as txt "Note: %tw assigns each observation to the first day of its Stata week."
        di as txt "For dated quotes, use the original %td observation or release date."
    }

    // date() must be observed and uniquely identify HF rows
    quietly count if missing(`date') | `date'!=floor(`date')
    if r(N)>0 {
        di as error "date() contains missing or noninteger values in the estimation sample"
        exit 459
    }

    sort `date'

    capture isid `date'
    if _rc {
        di as error "date() does not uniquely identify high-frequency observations"
        duplicates report `date'
        exit 459
    }

    // Convert the source clock to a daily date before constructing
    // lower-frequency periods.  For %tw data, dofw() uses the first
    // day of Stata's weekly period; for %tm data, dofm() uses the
    // first day of the month.
    tempvar dd
    if "`source_frequency'"=="daily" {
        quietly gen long `dd' = `date'
    }
    else if "`source_frequency'"=="weekly" {
        quietly gen long `dd' = dofw(`date')
    }
    else {
        quietly gen long `dd' = dofm(`date')
    }
    format `dd' %td

    // -----------------------------
    // Establish common HF schedule
    // -----------------------------

    // All variables on the same block must share the anchor's
    // observed/missing pattern.
    foreach v of local varlist {
        quietly count if missing(`anchor') != missing(`v')
        if r(N)>0 {
            di as error ///
                "`v' does not share the same observation schedule as anchor `anchor'"
            exit 459
        }
    }

    quietly count if missing(`anchor')
    local Ndropped = r(N)

    quietly drop if missing(`anchor')

    if _N==0 {
        di as error "anchor variable `anchor' contains no nonmissing observations"
        exit 2000
    }

    local Nhf = _N

    // -----------------------------
    // Sequential observed-HF clock
    // -----------------------------

    tempvar hfindex lfperiod nhf periodtag eop

    sort `date'
    quietly gen long `hfindex' = _n
    quietly tsset `hfindex'

    // -----------------------------
    // Define LF period
    // -----------------------------

    if "`frequency'"=="weekly" {
        quietly gen long `lfperiod' = wofd(`dd')
        format `lfperiod' %tw
        local lfformat "%tw"
    }
    else if "`frequency'"=="monthly" {
        quietly gen long `lfperiod' = mofd(`dd')
        format `lfperiod' %tm
        local lfformat "%tm"
    }
    else {
        quietly gen long `lfperiod' = qofd(`dd')
        format `lfperiod' %tq
        local lfformat "%tq"
    }

    // -----------------------------
    // Infer HF observations per LF period
    // -----------------------------

    quietly bysort `lfperiod': gen long `nhf' = _N
    quietly egen byte `periodtag' = tag(`lfperiod')

    quietly summarize `lfperiod', meanonly
    local firstperiod = r(min)
    local lastperiod  = r(max)

    // Exclude first and last periods because they may be partial
    quietly summarize `nhf' if `periodtag' ///
        & `lfperiod'>`firstperiod' ///
        & `lfperiod'<`lastperiod', meanonly

    // Fallback for samples with fewer than three LF periods
    if r(N)==0 {
        quietly summarize `nhf' if `periodtag', meanonly
    }

    local hfmean = r(mean)
    local hfn    = ceil(`hfmean')

    if `periods'!=-1 {
        local maxlag = round(`periods'*`hfmean')-1
        local lagrule "periods(`periods')"
    }
    else if `lags'!=-1 {
        local maxlag = `lags'
        local lagrule "lags(`lags')"
    }
    else {
        local maxlag = `ar'*(`hfn'-1)
        local lagrule "ar(`ar')"
    }

    if `maxlag'>=`Nhf' {
        di as error ///
            "requested maximum lag (`maxlag') exceeds available HF history (`Nhf' observations)"
        exit 198
    }

    // -----------------------------
    // Validate generated variable names
    // -----------------------------

    foreach v of local varlist {

        forvalues j=0/`maxlag' {
            local newvar "`v'_ld`j'"
            capture confirm new variable `newvar'
            if _rc {
                local rc = _rc
                di as error ///
                    "cannot create `newvar'; name is invalid or variable already exists"
                exit `rc'
            }
        }

        confirm new variable `v'_nhf
        local newvar "`v'_ave"
        capture confirm new variable `newvar'
        if _rc {
            local rc = _rc
            di as error ///
                "cannot create `newvar'; name is invalid or variable already exists"
            exit `rc'
        }
    }

    // -----------------------------
    // Construct observed-HF lags
    // -----------------------------

    sort `hfindex'
    quietly tsset `hfindex'

    local outvars ""

    foreach v of local varlist {

        quietly gen long `v'_nhf = `nhf'
        label variable `v'_nhf "Observed `v' values in this period"
        local outvars "`outvars' `v'_nhf"
        quietly gen double `v'_ld0 = `v'
        char `v'_ld0[mfcollapse_hfmean] "`hfmean'"
        char `v'_ld0[mfcollapse_hfn] "`hfn'"
        char `v'_ld0[mfcollapse_count] "`v'_nhf"
        char `v'_ld0[mfcollapse_frequency] "`frequency'" 
        label variable `v'_ld0 "`v': latest available HF observation"
        local outvars "`outvars' `v'_ld0"

        if `maxlag'>0 {
            forvalues j=1/`maxlag' {
                quietly gen double `v'_ld`j' = L`j'.`v'
                label variable `v'_ld`j' "`v': observed-HF lag `j'"
                local outvars "`outvars' `v'_ld`j'"
            }
        }
    }

    // -----------------------------
    // Construct LF averages
    // -----------------------------

    foreach v of local varlist {
        bysort `lfperiod': egen double `v'_ave = mean(`v')
        label variable `v'_ave "`v': `frequency' average"
        local outvars "`outvars' `v'_ave"
    }

    // -----------------------------
    // Keep latest HF observation in each LF period
    // -----------------------------

    quietly bysort `lfperiod' (`date'): gen byte `eop' = (_n==_N)

    quietly keep if `eop'
    quietly keep `lfperiod' `outvars'

    quietly rename `lfperiod' `date'
    format `date' `lfformat'
    label variable `date' "`frequency' period"

    sort `date'
    isid `date'
    quietly tsset `date'

    local Nlf = _N

    // Dataset metadata
    char _dta[source_frequency] "`source_frequency'"
    char _dta[lf_frequency] "`frequency'"
    char _dta[hfn] "`hfn'"
    char _dta[maxlag] "`maxlag'"
    char _dta[anchor] "`anchor'"

    // Keep the collapsed data in memory on successful completion
    restore, not

    // -----------------------------
    // Returned results
    // -----------------------------

    if `periods'!=-1 return scalar periods = `periods'
    return scalar terms     = `maxlag' + 1
    return scalar hfmean    = `hfmean'
    return scalar hfn       = `hfn'
    return scalar maxlag    = `maxlag'
    return scalar N_hf      = `Nhf'
    return scalar N_lf      = `Nlf'
    return scalar N_dropped = `Ndropped'

    if `ar'!=-1 {
        return scalar ar = `ar'
    }

    return local source_frequency "`source_frequency'"
    return local frequency        "`frequency'"
    return local anchor           "`anchor'"
    return local varlist   "`varlist'"
    return local date      "`date'"
    return local lagrule   "`lagrule'"

    // -----------------------------
    // Concise output
    // -----------------------------

    di as text "mfcollapse: " ///
        as result "`source_frequency'" ///
        as text " -> " as result "`frequency'" ///
        as text " | anchor=" as result "`anchor'" ///
        as text " | mean HF/LF=" as result %6.2f `hfmean' ///
        as text " | n=" as result %3.0f `hfn' ///
        as text " | max lag=" as result %4.0f `maxlag'

    if `Ndropped'>0 {
        di as text "  omitted " as result `Ndropped' ///
            as text " observation(s) with missing `anchor'"
    }
end
