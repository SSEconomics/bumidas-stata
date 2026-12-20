// MA timing, filter initialization, stability and out-of-sample behavior.
clear
set seed 18004
set obs 360
generate t=_n
tsset t
generate double x0=rnormal()
generate double x1=rnormal()
generate double noise=rnormal()
generate double y=0.4+0.6*L2.x0+noise+0.64*L2.noise
foreach cmd in bumidas umidas rmidas {
    local opts
    if "`cmd'"=="rmidas" local opts method(step) steps(1)
    // An omitted order and explicit zero must give the same fixed model.
    `cmd' y in 1/300, hf(x=1) `opts' horizon(2)
    assert e(ma)==0 & "`e(masearch)'"=="fixed" & "`e(depvar)'"=="y"
    matrix b_default = e(b)
    `cmd' y in 1/300, hf(x=1) `opts' horizon(2) ma(0)
    assert e(ma)==0 & e(N_models)==1
    matrix b_zero = e(b)
    assert mreldif(b_default,b_zero)<1e-12
    `cmd' y in 1/300, hf(x=1) `opts' horizon(2) ma(1)
    assert e(ma)==1 & abs(_b[ma1])<1 & _b[ma1]>0.35
    assert e(N_models)==1 & e(N)==298
    matrix W=e(weights)
    predict double f
    predict double u, residuals
    generate double manual=e(constant)+W[1,1]*L2.x0
    replace manual=manual+_b[ma1]*L2.u if t>4
    assert abs(f-manual)<1e-8 if t>2
    assert abs(y-f-u)<1e-9 if t>2
    predict double sub if t==302
    assert abs(sub-f)<1e-9 if t==302
    assert missing(sub) if t!=302
    // At target 302, innovations dated 301 and 302 cannot enter.
    generate double backup=y
    replace y=10000+t if t>=301
    predict double after
    assert abs(after-f)<1e-10 if t==302
    assert abs(after-f)>1 if t==303
    replace y=backup
    drop backup f u sub after manual
    `cmd' y, hf(x=1/2) `opts' horizon(2) ma(1)
    assert e(ma)==1 & e(N_models)==2
    `cmd' y, hf(x=1/2) `opts' horizon(2) ma(0/1)
    assert "`e(masearch)'"=="sequential" & e(N_models)==3
    `cmd' y, hf(x=1/2) `opts' horizon(2) ma(0/1, joint)
    assert "`e(masearch)'"=="joint" & e(N_models)==4
}
// Missing targets inside the training window are excluded from the filter.
bumidas y if t!=92, hf(x=1) horizon(2) ma(1)
predict double gap
assert abs(gap-_b[_cons]-_b[L2.x0]*L2.x0)<1e-9 if t==94
drop gap
// Nonunit delta with an actual gap in the time axis.
drop if t==140
replace t=2*t
tsset t, delta(2)
umidas y, hf(x=1) horizon(2) ma(1)
predict double gap
predict double err, residuals
// With delta(2), L2 refers to t-4. Removing 280 makes the regressor
// unavailable at 284. The first two dates also lack the required history.
assert e(N)==356
assert e(sample)==(!inlist(t,2,4,284))
assert missing(L2.x0) & missing(gap) & missing(err) if t==284
assert !missing(gap,err) if e(sample)

// The residual at 284 is missing in the output. Its contribution to the
// conditional prediction at 288 is zero, just as at the start of the sample.
assert missing(L2.err)==inlist(t,6,8,288) if e(sample)
assert abs(gap-_b[_cons]-_b[L2.x0]*L2.x0)<1e-8 if inlist(t,6,8,288)
// Check the uninterrupted sequence at 286 and 290 and the return of the
// MA term at 292, which uses the innovation from 288.
assert !missing(L2.err) if inlist(t,286,290,292)
assert abs(gap-_b[_cons]-_b[L2.x0]*L2.x0-_b[ma1]*L2.err)<1e-8 ///
    if e(sample) & !inlist(t,6,8,288)
// Estimation and prediction must use the same calendar and initialization.
generate double err2=err^2 if e(sample)
quietly summarize err2, meanonly
assert reldif(r(sum),e(rss))<1e-10
capture noisily bumidas y, hf(x=1) ma(1 3)
assert _rc==198
capture noisily bumidas y, hf(x=1) ma(1, joint)
assert _rc==198
capture noisily bumidas y, hf(x=1) ma(0/1, bad)
assert _rc==198
capture noisily bumidas y, hf(x=1) ma(0/)
assert _rc==198
capture noisily umidas y, hf(x=1) ma(400)
assert _rc!=0
// Test the real filter through its owning ado-file. Requesting a
// noninvertible polynomial must return the specific diagnostic code.
_bumidas_engine checkma, theta(0.5 -0.2) horizon(1)
capture noisily _bumidas_engine checkma, theta(0.9 -0.9) horizon(1)
assert _rc==459
capture noisily _bumidas_engine checkma, theta(0.8 0.8) horizon(2)
assert _rc==459
di as result "All MA regression tests passed."
