// BUMIDAS for Stata 1.0.0 | Run from the repository root in a fresh session.
// No installation or network access is required. Save any work first.
version 11.0
args scope
if !inlist("`scope'","","release") exit 198
if c(changed) {
    di as error "Save your unsaved data and start a fresh session for certification."
    exit 4
}
clear all
set more off
set linesize 120
confirm file "stata/_bumidas_engine.ado"
confirm file "tests/reference_test.do"
confirm file "tests/solver_test.do"
confirm file "stata/bumidas_postestimation.sthlp"
confirm file "stata/_bumidas_estat.ado"
foreach cmd in bumidas umidas rmidas {
    confirm file "stata/`cmd'.sthlp"
}
local here "`c(pwd)'"
local savedpath "$S_ADO"
adopath ++ "`here'/stata"
capture log close bmdcert
log using "certify_all.log", name(bmdcert) text replace
di as text "BUMIDAS 1.0.0 certification on Stata `c(stata_version)'"
di as text "Working directory   `here'"
foreach cmd in mfcollapse bumidas umidas rmidas _bumidas_fit _bumidas_engine _bumidas_predict _bumidas_estat bumidas_p umidas_p rmidas_p {
    which `cmd'
}
// Log a reproducible fingerprint for each installed file and each test input.
local suites "mfcollapse bumidas umidas rmidas ma solver reference vce inference postestimation timing comparison advisory"
local nsuites : word count `suites'
local dofx = (real("`c(stata_version)'")>=12)
local doinfl = (real("`c(stata_version)'")>=15)
local total = `nsuites'+4+`dofx'+`doinfl'
local extra "applications/inflation_daily.csv applications/inflation_monthly.csv applications/README.md"
local extra "`extra' tests/application_reference.py tests/reference.py tests/inference_reference.py tests/install_test.do"
local extra "`extra' simulations/bumidas_simulation.do validate_release.do README.md CHANGELOG.md CITATION.cff LICENSE tests/README.md"
local files "certify_all.do bumidas.pkg stata.toc applications/fx_example.do applications/inflation_example.do applications/DataD.xlsx `extra'"
foreach suite of local suites {
    local files "`files' tests/`suite'_test.do"
}
foreach cmd in mfcollapse bumidas umidas rmidas {
    local files "`files' examples/`cmd'_example.do"
}
tempname pkg
file open `pkg' using "bumidas.pkg", read text
file read `pkg' line
local shipped 0
while r(eof)==0 {
    if substr(`"`line'"',1,2)=="f " {
        local member : word 2 of `line'
        local files "`files' `member'"
        local ++shipped
    }
    file read `pkg' line
}
file close `pkg'
local failed
if `shipped'!=16 local failed manifest
tempname audit
if "`scope'"=="release" {
    file open `audit' using "validation_summary.txt", write text append
    file write `audit' _n "Source files checked at certification" _n
}
foreach f of local files {
    capture quietly checksum "`f'"
    if _rc {
        di as error "FAILED   Cannot fingerprint `f'"
        local failed `failed' file_check
    }
    else {
        di as text "File  `f'   bytes " as result %12.0f r(filelen) ///
            as text "   checksum " as result %18.0f r(checksum)
        if "`scope'"=="release" {
            file write `audit' "File `f' bytes " %12.0f (r(filelen)) " checksum " %18.0f (r(checksum)) _n
        }
    }
}
if "`scope'"=="release" file close `audit'
// Exercise the local package through its public commands, including predict.
capture program drop _bmd_cert_smoke
program define _bmd_cert_smoke
    version 11.0
    clear
    quietly set obs 48
    quietly generate long t = _n
    quietly tsset t
    quietly generate double x0 = sin(t*0.41)
    quietly generate double y = 0.75 + 1.4*L.x0 + 0.15*cos(t*1.71)
    quietly regress y L.x0
    quietly predict double benchmark, xb
    foreach cmd in bumidas umidas rmidas {
        local opts
        if "`cmd'"=="rmidas" local opts method(step) steps(1)
        di as text "Checking estimation and prediction with `cmd'"
        `cmd' y, hf(x=1) `opts'
        assert e(N)==47 & "`e(cmd)'"=="`cmd'"
        predict double fitted, xb
        predict double err, residuals
        assert abs(fitted-benchmark)<1e-9 if e(sample)
        assert abs(err+fitted-y)<1e-9 if e(sample)
        drop fitted err
    }
    clear
end
capture noisily _bmd_cert_smoke
local loadrc = _rc
program drop _bmd_cert_smoke
if `loadrc' {
    di as error "FAILED   Initial estimation and prediction check   r(`loadrc')"
    if inlist(`loadrc',3000,3499) {
        di as error "Resolve the Mata load error before running the certification groups."
        log close bmdcert
        global S_ADO "`savedpath'"
        exit `loadrc'
    }
    local failed `failed' initial_check
    di as text "Continuing with all groups to collect diagnostics."
}
else di as result "Initial fits and predictions passed for all three estimators."
local passed 0
foreach suite of local suites {
    di _newline as text "Running tests/`suite'_test.do"
    capture noisily do "tests/`suite'_test.do"
    local rc = _rc
    if `rc' {
        di as error "FAILED   `suite'   r(`rc')"
        local failed `failed' `suite'
    }
    else {
        local ++passed
        di as result "PASS     `suite'"
    }
}
foreach cmd in mfcollapse bumidas umidas rmidas {
    di _newline as text "Running examples/`cmd'_example.do"
    capture noisily do "examples/`cmd'_example.do"
    local rc = _rc
    if `rc' {
        di as error "FAILED   `cmd' example   r(`rc')"
        local failed `failed' `cmd'_example
    }
    else {
        local ++passed
        di as result "PASS     `cmd' example"
    }
}
// Run the real FX pipeline at the four endpoint/horizon combinations.
if `dofx' {
    di _newline as text "Running applications/fx_example.do check"
    capture noisily do "applications/fx_example.do" check
    local rc=_rc
    if `rc' {
        di as error "FAILED   FX application   r(`rc')"
        local failed `failed' fx_endpoints
    }
    else {
        local ++passed
        di as result "PASS     FX application endpoints"
    }
}
else di as txt "Skipped FX endpoint check. import excel requires Stata 12 or newer."
// All horizons of the offline inflation application, including BIC selection.
if `doinfl' {
    di _newline as text "Running applications/inflation_example.do check"
    capture noisily do "applications/inflation_example.do" check
    local rc=_rc
    if `rc' {
        di as error "FAILED   Inflation application   r(`rc')"
        local failed `failed' inflation
    }
    else {
        local ++passed
        di as result "PASS     Inflation application"
    }
}
else di as txt "Skipped inflation application. This example requires Stata 15 or newer."
if "`scope'"=="release" {
    file open `audit' using "validation_summary.txt", write text append
    file write `audit' _n "Certification groups passed   `passed' of `total'" _n
    if "`failed'"!="" file write `audit' "Failed checks   `failed'" _n
    if "`failed'"=="" & `doinfl' {
        file write `audit' _n "Inflation MSFE, December 2011 through December 2024, 157 targets" _n
        file write `audit' "h     AR1           BUMIDAS       BUMIDAS-BIC   UMIDAS        RMIDAS         BIC oil gas" _n
        local row 0
        foreach h in 1 3 12 {
            local ++row
            file write `audit' %2.0f (`h')
            forvalues j=1/5 {
                file write `audit' %14.9f (MSFE[`row',`j'])
            }
            file write `audit' %8.0f (BIC_terms[`row',1]) %4.0f (BIC_terms[`row',2]) _n
        }
    }
    file close `audit'
}
di _newline as text "Completed `passed' of `total' certification groups."
if "`failed'"!="" di as error "FAILED GROUPS    `failed'"
else di as result "All BUMIDAS 1.0.0 certification groups passed."
log close bmdcert
global S_ADO "`savedpath'"
if "`failed'"!="" exit 9
