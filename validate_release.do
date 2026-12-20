// BUMIDAS for Stata 1.0.0 | One offline validation run from the repository root.
// Start a fresh Stata session with default net settings. Save other work first.
//   do validate_release.do
//   do validate_release.do "path/to/original/v0.2.0"  // optional override
// Writes validate_release.log, certify_all.log and a path-free validation_summary.txt.
// Installs only under the system temporary directory. No remote calls or uploads.
version 15.0
args legacy
if c(changed) {
    di as error "Save unsaved data and start a fresh session."
    exit 4
}
confirm file "certify_all.do"
confirm file "tests/install_test.do"
confirm file "stata/_bumidas_engine.ado"
clear all
set more off
set linesize 120
local savedpath "$S_ADO"
local savedplus "`c(sysdir_plus)'"
local here "`c(pwd)'"
local supplied = ("`legacy'"!="")
if !`supplied' local legacy "`here'/../Full current repo download/bumidas-stata-main"
capture log close bmdfinal
log using "validate_release.log", text replace name(bmdfinal)
di as txt "BUMIDAS 1.0.0   release validation   " c(current_date) " " c(current_time)
di as txt "Stata " c(stata_version) "   Root " c(pwd)
tempname out
file open `out' using "validation_summary.txt", write text replace
file write `out' "BUMIDAS for Stata 1.0.0   validation started `c(current_date)' `c(current_time)'" _n
file write `out' "Stata `c(stata_version)'   A final RESULT line is required." _n
file close `out'
local failed
local skipped
local restart 0
local passed 0
local jobs "certification clean upgrade var1 var3 fx"
foreach job of local jobs {
    di _newline as text "======== `job'   " c(current_time) " ========"
    clear all
    set linesize 120
    global S_ADO "`savedpath'"
    local rc 0
    if "`job'"=="certification" {
        // Includes both the four FX endpoint cases and all 157 inflation targets.
        capture noisily do "certify_all.do" release
        local rc = _rc
        capture log close bmdcert
    }
    if inlist("`job'","clean","upgrade") {
        if "`job'"=="upgrade" & !`supplied' {
            capture confirm file "`legacy'/bumidas.pkg"
            if _rc {
                local skipped "upgrade"
                di as txt "SKIPPED  upgrade. Supply the 0.2.0 root as a quoted argument."
                continue
            }
        }
        capture noisily do "tests/install_test.do" "`job'" "`legacy'"
        local rc = _rc
        // Always restore the mapping and search path, even after a failed test.
        // A cached net destination must be handled separately. Do not create
        // the user's PLUS directory or require it to be writable for testing.
        capture noisily sysdir set PLUS "`savedplus'"
        local restorerc = _rc
        global S_ADO "`savedpath'"
        if !`restorerc' {
            capture noisily _bmd_net_at_plus
            local restorerc = _rc
            if !`restorerc' {
                if !r(matches) {
                    capture quietly net set ado PLUS
                    local resetrc = _rc
                    if `resetrc'==603 {
                        local restart 1
                        di as txt "Original PLUS unavailable for net writes. Restart Stata before installing packages."
                    }
                    else if `resetrc' local restorerc = `resetrc'
                    else {
                        capture noisily _bmd_net_at_plus
                        local restorerc = _rc
                        if !`restorerc' {
                            if !r(matches) local restorerc 459
                        }
                    }
                }
            }
        }
        if `restorerc' {
            di as error "Could not verify installation cleanup after `job' (r(`restorerc')). Restart Stata."
            local restart 1
            if !`rc' local rc = `restorerc'
        }
        else if !`restart' di as txt "Verified PLUS and net install destination after `job'."
        capture program drop _bmd_net_at_plus
    }
    if inlist("`job'","var1","var3","fx") {
        adopath ++ "`here'/stata"
        if "`job'"=="fx" {
            capture noisily do "applications/fx_example.do" validate
            local rc = _rc
        }
        else {
            local p = substr("`job'",4,1)
            capture noisily do "simulations/bumidas_simulation.do" `p' validate
            local rc = _rc
        }
    }
    global S_ADO "`savedpath'"
    local code_`job' = `rc'
    if `rc' {
        local failed `failed' `job'
        di as error "FAILED   `job'   r(`rc')"
    }
    else {
        local ++passed
        di as result "PASS     `job'"
    }
    if `rc'==1 {
        di as error "Stopped by user. Validation incomplete."
        log close bmdfinal
        exit 1
    }
}

// Confirm that all inputs have the same checksums as at certification.
tempname stream
file open `stream' using "validation_summary.txt", read text
file read `stream' line
local checked 0
local changed 0
while r(eof)==0 {
    if substr(`"`line'"',1,5)=="File " {
        local path : word 2 of `line'
        local size : word 4 of `line'
        local crc : word 6 of `line'
        capture quietly checksum "`path'"
        local bad = _rc
        if !`bad' local bad = (r(filelen)!=`size' | r(checksum)!=`crc')
        if `bad' {
            di as error "Changed or missing file   `path'"
            local ++changed
        }
        local ++checked
    }
    file read `stream' line
}
file close `stream'
if `checked'!=53 | `changed' local failed `failed' fingerprints
di _newline as text "====== BUMIDAS 1.0.0 final validation ======"
file open `out' using "validation_summary.txt", write text append
file write `out' _n "Final checks" _n
foreach job of local jobs {
    local msg "SKIPPED  `job'"
    if "`job'"!="`skipped'" {
        local msg "PASS     `job'"
        if `code_`job'' local msg "FAILED   `job'   r(`code_`job'')"
    }
    di as text "`msg'"
    file write `out' "`msg'" _n
}
local result "PASS"
if "`skipped'"!="" local result "INCOMPLETE"
if "`failed'"!="" local result "FAILED"
di as text "Completed `passed' of 6 stages. Files checked `checked', changed or missing `changed'."
file write `out' "Passed `passed' of 6 stages. Files checked `checked', changed or missing `changed'." _n
if "`failed'"!="" {
    di as error "Failures   `failed'"
    file write `out' "Failures   `failed'" _n
}
if `restart' {
    di as error "SESSION NOTICE   Restart Stata before installing packages. The net destination may still be temporary."
    file write `out' "SESSION NOTICE   Restart Stata before installing packages. The net destination may still be temporary." _n
}
file write `out' "Finished `c(current_date)' `c(current_time)'" _n "RESULT   `result'" _n
file close `out'
di as result "RESULT   `result'"
log close bmdfinal
global S_ADO "`savedpath'"
if "`result'"!="PASS" exit 9
