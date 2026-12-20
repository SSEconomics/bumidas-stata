// -----------------------------------------------------------------------------
// fx_example.do
// Foreign-exchange application for bumidas
// BUMIDAS for Stata
// Version: 1.0.0
// -----------------------------------------------------------------------------
// Author: Stephen Snudden, PhD
// Wilfrid Laurier University
// Website: https://stephensnudden.com/
// Repository: https://github.com/SSEconomics/bumidas-stata
// -----------------------------------------------------------------------------

/*
This expanding-window illustration forecasts monthly-average exchange rates.
It uses the month-over-month transformation of each daily lag in Lee and
Snudden, appendix Table A15, panel B (December 2026 revision). The baseline
in the paper uses daily log changes. This exercise uses a single data vintage
and assumes prices dated through the origin are known. It does not reconstruct
historical publication delays. Both horizons share target months.

Data sources:

CAD/USD and NOK/USD
  Daily nominal spot exchange rates from the Federal Reserve Board H.10
  release, obtained through FRED (DEXCAUS and DEXNOUS).

WTI
  Daily Cushing, Oklahoma West Texas Intermediate spot price FOB from the
  U.S. Energy Information Administration (series RWTC), U.S. dollars per
  barrel.

Effective exchange rates
  BIS daily narrow nominal effective exchange-rate indices for Canada and Norway.

The paper application uses data beginning in 1986M1 and evaluates
monthly-average exchange-rate forecasts over 2000M1-2025M6.

See Lee, Quinlan and Stephen Snudden (2025),
"Bottom-Up Mixed-Frequency Data Sampling (BUMIDAS)," SSRN 5312038,
for complete data construction and application details.
*/

// -----------------------------------------------------------------------------

// Run from applications/ with the commands installed, or from the repo root
// with the local stata/ directory first on the ado-path. The check argument
// exercises both endpoints. validate runs all targets inside the parent log.
version 12.0
args mode
if !inlist("`mode'","","check","validate") exit 198
local standalone = ("`mode'"=="")
local check = ("`mode'"=="check")
local workbook "applications/DataD.xlsx"
capture confirm file "`workbook'"
if _rc local workbook "DataD.xlsx"
confirm file "`workbook'"
clear
set more off

// -----------------------------
// Choose Targets and benchmarks
// -----------------------------

// No-Change Forecast is AVE (ave) or EoM (ld0)
local ncfor="ave"

// Forecast Target is AVE (ave) or EoM (ld0)
local tar="ave"

// Forecast Variable
local vari="cad"
*local vari="nok"
*local vari="cadeern"
*local vari="nokeern"

// Lag order used by benchmark specifications
local ar=1

// Forecast horizons
local horizons "1 3"

// -----------------------------
// The certification run always checks the distributed CAD/USD design.
if !`standalone' {
    local vari "cad"
    local tar "ave"
    local horizons "1 3"
    local ar 1
}
// These dates are TARGET months. Fix ratios before the earliest origin.
local first = tm(2000m1)
local last = tm(2025m6)
local initial = tm(1986m1)
local calib = `first'
foreach h of local horizons {
    local calib = min(`calib', `first'-`h')
}
if `last'<`first' | `calib'<=`initial'+1 exit 198
if `standalone' {
    capture log close midaslog
    local logfile "MIDASfx_`vari'_VAR`ar'_`tar'TAR_`ncfor'NC.log"
    log using "`logfile'", replace text name(midaslog)
}
display as text "Target months " %tm `first' " through " %tm `last'
display as text "Sampling ratios fixed through " %tm `calib'

// -----------------------------
// Each market has its own daily calendar. Estimate the ceiling on the common
// initial window, excluding edge months as in mfcollapse. Construct the full
// history with an explicit width so later trading days cannot change the fit.
tempfile fxblock
foreach src in `vari' wti {
    import excel using "`workbook'", sheet("`src'") firstrow clear
    gen long time = mdy(mod(floor(date/100),100),mod(date,100),floor(date/10000))
    format time %td
    isid time, sort
    keep if inrange(mofd(time),`initial',`last')
    preserve
    quietly mfcollapse `src' if mofd(time)<=`calib', date(time) frequency(monthly) ar(`ar')
    local hfn_`src' = r(hfn)
    local slots = `ar'*(r(hfn)-1)
    restore
    display as text "`src' initial ceiling = " `hfn_`src'' "   terms = " `slots'
    mfcollapse `src', date(time) frequency(monthly) lags(`=`slots'-1')
    if "`src'"!="wti" save `fxblock'
}
merge 1:1 time using `fxblock', assert(match) nogenerate
sort time
assert time==`initial'+_n-1
assert time[_N]==`last'
foreach src in `vari' wti {
    quietly summarize `src'_nhf if time>`initial' & time<`calib', meanonly
    assert ceil(r(mean))==`hfn_`src''
}
if !`standalone' {
    assert `hfn_wti'==22 & `hfn_`vari''==21
    assert `calib'==tm(1999m10)
}

// ***************************
// Transform Data
// ***************************
tsset time

// Monthly Average data
qui gen double ao = (wti_ave/l.wti_ave-1)*100
qui gen double ae = (`vari'_`tar'/l.`vari'_`tar'-1)*100

// Mixed Frequency Data Transformation - Predictor
local npo = `ar'*(`hfn_wti'-1)
forvalues i = 0(1)`=`npo'-1'{
    qui gen double llo`i'= (wti_ld`i'/l.wti_ld`i'-1)*100
}

// Mixed Frequency Data Transformation - Target
local npe = `ar'*(`hfn_`vari''-1)
forvalues i = 0(1)`=`npe'-1'{
    qui gen double lle`i'= (`vari'_ld`i'/l.`vari'_ld`i'-1)*100
}

// ***************************
// Expanding Window Out-of-Sample Forecasts
// ***************************

// Use the same target rows for every horizon. Each fit ends at target minus h.
local firstrow = `first'-time[1]+1
local end = `last'-time[1]+1
local mods=5
assert `firstrow'>1 & `end'<=_N
foreach h of local horizons {
    forvalues i=1/`mods' {
        quietly generate double for`h'_mod`i' = .
    }
    forvalues startd=`firstrow'/`end' {
        if `check' & !inlist(`startd',`firstrow',`end') continue
        local start0 = `startd'-`h'
        local startd1 = `start0'+1
        assert time[`start0']==time[`startd']-`h'
        display as text "h=" `h' "   origin " %tm time[`start0'] "   target " %tm time[`startd']
        quietly gen double ax=ao in 1/`start0'
        quietly gen double ay=ae in 1/`start0'
        quietly gen double y=(`vari'_`tar'/L`h'.`vari'_`tar'-1)*100 in 1/`start0'
        quietly gen double yl=(`vari'_`tar'/L`h'.`vari'_ld0-1)*100 in 1/`start0'
        local vopt
        if `h'>1 local vopt "vce(hac nwest `h')"

        // -------
        // Model 1
        local method1 "BUMIDAS"
        qui bumidas yl in 1/`start0', hf(lle=`ar' llo=`ar') horizon(`h') noconstant `vopt'
        qui predict double f_y
        qui replace for`h'_mod1=f_y in `startd'/`startd'
        drop f_y

        // -------
        // Model 2
        local method2   "BUMIDAS-BIC"
        qui bumidas yl in 1/`start0', hf(lle=1/`npe' llo=1/`npo') search(recursive) ic(bic) horizon(`h') noconstant `vopt'
        qui predict double f_y in `startd'/`startd'
        qui replace for`h'_mod2=f_y in `startd'/`startd'
        drop f_y

        // -------
        // Model 3
        local method3 "LF VAR"
        qui var ay ax, lags(1/`ar')
        fcast compute f_, step(`h') nose
        qui gen double flvl = `vari'_`tar' in `start0'/`start0'
        qui replace flvl=(1+f_ay/100)*L.flvl in `startd1'/`startd'
        qui replace for`h'_mod3=100*(flvl/L`h'.`vari'_`tar'-1) in `startd'/`startd'
        drop f_ay f_ax flvl

        // -------
        // Model 4 - UMIDAS
        local method4 "UMIDAS"
        qui umidas y in 1/`start0', ///
            hf(llo) ///
            hfn(`hfn_wti') ///
            porder(`ar') ///
            horizon(`h') ///
            noconstant `vopt'
        qui predict double f_y in `startd'/`startd'
        qui replace for`h'_mod4=f_y in `startd'/`startd'
        drop f_y

        // -------
        // Model 5 - RMIDAS, linear Almon
        local method5 "RMIDAS"
        qui rmidas y in 1/`start0', ///
            hf(llo) ///
            hfn(`hfn_wti') ///
            porder(`ar') ///
            method(almon) degree(2) ///
            horizon(`h') ///
            noconstant `vopt'
        qui predict double f_y in `startd'/`startd'
        qui replace for`h'_mod5=f_y in `startd'/`startd'
        drop f_y

        drop ax ay yl y
    }
    forvalues i=1/`mods' {
        quietly summarize time if !missing(for`h'_mod`i'), meanonly
        local nscore = r(N)
        assert r(min)==`first' & r(max)==`last'
        assert `nscore'==cond(`check',2,`last'-`first'+1)
        if `check' {
            assert missing(for`h'_mod`i')==!inlist(time,tm(2000m1),tm(2025m6))
            assert `end'-`firstrow'+1==306
        }
        else assert missing(for`h'_mod`i')==!inrange(time,`first',`last')
    }
    display as result "Verified all five models, h=" `h' "   targets per model = " `nscore'
}
if `check' {
    // Independent double-precision least-squares references, in percentage
    // points. Columns are the fixed BUMIDAS, UMIDAS and Almon predictions.
    // Rows are January 2000 and June 2025 at h=1, then the same dates at h=3.
    tempname expected
    // reference fx
    matrix `expected' = ( .1158266800,  .0542773824, -.0573302374 \ ///
                          -.0020957928,  .0280952222, -.0371642701 \ ///
                          -.0186560754, -.0140437384, -.0113257096 \ ///
                          -.0354475037,  .2509784781,  .0644133781 )
    local row 0
    foreach h in 1 3 {
        foreach r in `firstrow' `end' {
            local ++row
            local col 0
            foreach i in 1 4 5 {
                local ++col
                assert abs(for`h'_mod`i'[`r']-`expected'[`row',`col'])<2e-5
            }
        }
    }
    display as result "FX dates, initial sampling ratios and 12 endpoint references passed."
    exit
}

// ************************
// Summarize Forecast Performance
// ************************

// Forecast Target Level
qui gen double y= `vari'_`tar'

// Define Baseline No-change
gen double y_nc=`vari'_`ncfor'

// Model 0: End-of-Month No-Change
local method0 "EoP NC"
local datatype0 "Mixed"
foreach h in `horizons' {
    local startd=`firstrow'
    qui gen double lvlfor`h'_mod0=L`h'.`vari'_ld0 in `startd'/`end'
}

// Transform Forecasts if needed
forvalues i=1(1)`mods' {
    foreach h in `horizons' {
        local startd=`firstrow'
        if `i'==1 | `i'==2 qui gen double lvlfor`h'_mod`i'=(1+for`h'_mod`i'/100)*l`h'.`vari'_ld0 in `startd'/`end'
        else qui gen double lvlfor`h'_mod`i'=(1+for`h'_mod`i'/100)*l`h'.`vari'_`tar' in `startd'/`end'
    }
}

// MSFE ratios and one-sided DM p-values
foreach h in `horizons' {
    local startd=`firstrow'
    qui gen double error_rw=y-L`h'.y_nc in `startd'/`end'
    qui gen double error_rwsq=error_rw^2
    qui sum error_rwsq
    scalar msfe_rw=r(mean)
    forvalues i=0(1)`mods' {
        qui gen double error_mod`i'=y-lvlfor`h'_mod`i' in `startd'/`end'
        qui gen double error_mod`i'sq=error_mod`i'^2
        qui sum error_mod`i'sq
        scalar msfe_`i'=r(mean)
        assert r(N)==`last'-`first'+1 & msfe_`i'<. & msfe_rw>0 & msfe_rw<.
        // DM test with Newey-West HAC standard errors
        qui gen double d`i'=error_rwsq-error_mod`i'sq
        qui count if !missing(d`i') in `startd'/`end'
        local obs=r(N)
        local nlags=round(4*(`obs'/100)^(2/9))
        scalar pvalue`i'=.
        capture quietly newey d`i' in `startd'/`end', lag(`nlags')
        if !_rc {
            if _se[_cons]>0 & _se[_cons]<. scalar pvalue`i'=normal(-_b[_cons]/_se[_cons])
        }
        local stat : display %9.5f (msfe_`i'/msfe_rw)
        local pv : display %5.3f pvalue`i'
        local dmstat_`h'_`i'=trim("`stat'")
        local dmpv_`h'_`i'=trim("`pv'")
        drop error_mod`i' error_mod`i'sq d`i'
    }
    drop error_rw error_rwsq
}

// Mean directional accuracy and PT (2009) p-values
foreach h in `horizons' {
    local startd=`firstrow'
    qui gen byte signy=(y-L`h'.y_nc)>0 if !missing(y,L`h'.y_nc) in `startd'/`end'
    forvalues i=0(1)`mods' {
        qui gen byte da`i'=sign(y-L`h'.y_nc)==sign(lvlfor`h'_mod`i'-L`h'.y_nc) if !missing(y,L`h'.y_nc,lvlfor`h'_mod`i') in `startd'/`end'
        qui gen byte sign`i'=(lvlfor`h'_mod`i'-L`h'.y_nc)>0 if !missing(lvlfor`h'_mod`i',L`h'.y_nc) in `startd'/`end'
        qui sum da`i'
        scalar mda`i'=r(mean)
        local obs=r(N)
        assert `obs'==`last'-`first'+1 & inrange(mda`i',0,1)
        // PT (2009) test with Newey-West HAC standard errors
        local nlags=round(4*(`obs'/100)^(2/9))
        scalar pvsr`i'=.
        capture quietly newey signy sign`i' in `startd'/`end', lag(`nlags')
        if !_rc {
            if _se[sign`i']>0 & _se[sign`i']<. scalar pvsr`i'=normal(-_b[sign`i']/_se[sign`i'])
        }
        local stat : display %9.5f mda`i'
        local pv : display %5.3f pvsr`i'
        local srstat_`h'_`i'=trim("`stat'")
        local srpv_`h'_`i'=trim("`pv'")
        drop da`i' sign`i'
    }
    drop signy
}

// ************************
// DM tests: BUMIDAS (model 1) against models >1
// Positive loss differential favors BUMIDAS
// ************************

foreach h in `horizons' {
    local pvdm_`h'_0 "."
    local pvdm_`h'_1 "."

    if `mods'>1 {
        local startd=`firstrow'
        tempvar bumerror2
        qui gen double `bumerror2'=(y-lvlfor`h'_mod1)^2 in `startd'/`end'

        forvalues i=2/`mods' {
            tempvar alterror2 dmbum
            qui gen double `alterror2'=(y-lvlfor`h'_mod`i')^2 in `startd'/`end'
            qui gen double `dmbum'=`alterror2'-`bumerror2' in `startd'/`end'

            qui count if !missing(`dmbum') in `startd'/`end'
            local obs=r(N)
            local nlags=round(4*(`obs'/100)^(2/9))

            capture quietly newey `dmbum' in `startd'/`end', lag(`nlags')
            if _rc {
                local pvdm "."
            }
            else {
                local zdm=_b[_cons]/_se[_cons]
                local pvdm : display %5.3f normal(-`zdm')
                local pvdm=trim("`pvdm'")
            }

            local pvdm_`h'_`i' "`pvdm'"

            local methodlabel "`method`i''"
            if `"`methodlabel'"'=="" local methodlabel "Model `i'"

            display "Horizon `h': BUMIDAS vs. `methodlabel', one-sided DM p-value = `pvdm'"

            drop `alterror2' `dmbum'
        }
        drop `bumerror2'
    }
}

// -----------------------------
// Print forecast performance
// -----------------------------

// No-change benchmark
if "`ncfor'"=="ave" local nclabel "Average no-change"
else if "`ncfor'"=="ld0" local nclabel "EoM no-change"

di _newline as text "FX Forecast: " ///
    "Target=" as result "`vari'" ///
    as text " | AR=" as result %1.0f `ar' ///
    as text " | Benchmark=" as result "`nclabel'"

foreach h in `horizons' {
    forvalues i=0/`mods' {
        di as text "h=" as result %2.0f `h' ///
            as text " | " %-24s "`method`i''" ///
            as text " Rel. MSFE = " as result %5.3f `dmstat_`h'_`i'' ///
            as text " (" as result "`dmpv_`h'_`i''" as text ")" ///
            as text " [" as result %5.3f `pvdm_`h'_`i'' as text "]" ///
            as text " | MDA = " as result %5.3f `srstat_`h'_`i'' ///
            as text " (" as result "`srpv_`h'_`i''" as text ")"
    }
}

// -----------------------------
// Close log
// -----------------------------

if !`standalone' {
    assert `last'-`first'+1==306
    di as result "Full FX application passed for 306 target months at each horizon."
}
if `standalone' log close midaslog
