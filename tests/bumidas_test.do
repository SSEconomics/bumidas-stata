// BUMIDAS 1.0.0. Common samples, exhaustive IC, timing and validation.
clear
set seed 17901
set obs 208
generate long t = _n
tsset t
forvalues j=0/5 {
    generate double x`j' = rnormal()
    generate double z`j' = rnormal()
}
generate double ip = rnormal()
generate double c = rnormal()
generate byte quarter = mod(t,4)
generate double y = rnormal()
replace y = 0.45*L.y + 0.6*L.x0 - 0.28*L.x1 + 0.25*L.ip + y if t>1
replace z2=. if t==31

foreach ic in aic bic hqic {
    bumidas y, hf(x=1/3 z=0/3) lf(y=0/2 ip=1) ic(`ic')
    assert e(N_models)==36
    assert e(N)==205
    assert !e(sample) if t==32
    matrix O = e(orders)
    scalar found = e(icvalue)
    generate byte use = e(sample)
    scalar best = .
    forvalues a=1/3 {
        forvalues b=0/3 {
            forvalues p=0/2 {
                local rhs L.ip
                forvalues j=1/`a' {
                    local rhs `rhs' L.x`=`j'-1'
                }
                forvalues j=1/`b' {
                    local rhs `rhs' L.z`=`j'-1'
                }
                forvalues j=1/`p' {
                    local rhs `rhs' L`j'.y
                }
                quietly regress y `rhs' if use
                scalar pen = ln(e(N))
                if "`ic'"=="aic" scalar pen=2
                if "`ic'"=="hqic" scalar pen=2*ln(ln(e(N)))
                scalar sc=-2*e(ll)+pen*e(rank)
                if sc<best {
                    scalar best=sc
                    matrix wanted=(`a',`b',`p',1)
                }
            }
        }
    }
    assert abs(best-found)<1e-7
    assert mreldif(O,wanted)==0
    drop use
}
bumidas y, hf(x=1/4 z=0/3) lf(y=0/2) search(recursive)
matrix Path = e(path)
matrix O = e(orders)
local r = rowsof(Path)
assert Path[`r',1]==O[1,1] & Path[`r',3]==O[1,3]
assert abs(Path[`r',5]-e(icvalue))<1e-7
assert e(N_models)<=48

// Direct horizon, unshifted controls, factor expansion and prediction.
regress y L3.x0 L3.x1 L3.y L4.y L3.ip c i.quarter
predict double direct
scalar refse = _se[L3.x1]
bumidas y, hf(x=2) lf(y=2 ip=1) controls(c i.quarter) horizon(3) regression
assert abs(_se[L3.x1]-refse)<1e-8
predict double fit
predict double err, residuals
assert abs(fit-direct)<1e-8 if e(sample)
assert abs(y-fit-err)<1e-10 if e(sample)
bumidas
bumidas, regression
capture noisily predict double bad, xb residuals
assert _rc==198

// LF-only models, zero terms, ties in the effective sample.
bumidas y, lf(y=0/2 ip=0/1)
assert e(N_models)==6
bumidas y, hf(x=0) lf(y=1)
assert e(rank)==2
bumidas y, hf(x=0)
assert e(rank)==1
predict double intercept
assert abs(intercept-_b[_cons])<1e-10

// A long unobservable prefix cannot erase the smaller models.
replace x4=. in 1/207
bumidas y, hf(x=1/7) trace
assert e(N_models)==4 & e(N_skipped)==3 & e(N)==207
capture noisily bumidas y, hf(x=5)
assert _rc!=0
replace x2=x1
bumidas y, hf(x=1/3)
assert e(N_models)==2 & e(N_skipped)==1
capture noisily bumidas y, hf(x=3)
assert _rc!=0
foreach invalid in "hf(x=2 x=1)" "hf(x=2/1)" "hf(x=1p)" "lf(ip=2p)" "hf(x=one)" "hf(no_stub=2)" "lf(y=1) horizon(0)" "hf(x=1) ma(2/1)" "hf(x=1) ic(bad)" "hf(x=1) common" {
    capture noisily bumidas y, `invalid'
    assert _rc!=0
}
di as result "All bumidas regression tests passed."
