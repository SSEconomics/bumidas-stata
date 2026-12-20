// Capture the output actually seen by the user. The master log stays open.
version 11.0
clear
set seed 591221
quietly set obs 160
gen long t=_n
tsset t
gen double x0=rnormal()
gen double y=.4*L.x0+rnormal()

capture program drop _bmd_note_test
program define _bmd_note_test
    version 11.0
    args cmd h covariance expected
    local opt
    if "`cmd'"=="rmidas" local opt "method(step) steps(1)"
    tempfile excerpt
    tempname stream
    capture log close bmdnote
    log using "`excerpt'", text replace name(bmdnote)
    capture noisily `cmd' y, hf(x=1) `opt' horizon(`h') vce(`covariance')
    local rc=_rc
    log close bmdnote
    if `rc' exit `rc'
    file open `stream' using "`excerpt'", read text
    file read `stream' line
    local seen 0
    while r(eof)==0 {
        if strpos(`"`line'"',"Direct multistep forecast errors") local ++seen
        file read `stream' line
    }
    file close `stream'
    assert `seen'==`expected'
end
foreach cmd in bumidas umidas rmidas {
    _bmd_note_test `cmd' 1 conventional 0
    _bmd_note_test `cmd' 2 conventional 1
    _bmd_note_test `cmd' 2 robust 1
    _bmd_note_test `cmd' 2 "hac nwest 0" 1
    _bmd_note_test `cmd' 2 "hac nwest 3" 0
}
program drop _bmd_note_test

// A normalized kernel with identical lag columns has no identifiable shape.
// A linear one-step restriction is feasible on exactly the same data.
replace x0=cond(x0>=0,1,-1)
generate double x1=x0
generate double x2=x0
generate double x3=x0
foreach family in beta expalmon {
    capture noisily rmidas y, hf(x=4) method(`family')
    assert _rc==198
}
rmidas y, hf(x=4) method(step) steps(1)
assert e(converged)==1
di as result "Multistep advisories and the unidentified-kernel example passed."
