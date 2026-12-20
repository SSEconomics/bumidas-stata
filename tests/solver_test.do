// Scaled QR, delayed MA screening and positive-order recovery.
version 11.0
clear
set obs 18
generate long t=_n
tsset t
// The first innovation is one. The second pulse arrives h=2 dates later.
// The only regressor enters at the end. Thus b=0 and theta=pulse achieve
// the lower bound RSS=1. Both pulses below satisfy strict invertibility.
generate double x0=(t>=13 & t<=16)+(t==13)
generate double y=(t==3)+.99995*(t==5)
generate double z=(t==3)+.9999995*(t==5)
foreach cmd in bumidas umidas rmidas {
    local opt
    if "`cmd'"=="rmidas" local opt method(step) steps(1)
    local rhs hf(x=1) horizon(2) noconstant `opt'
    // A warning alone must leave an eligible solution in contention.
    `cmd' y, `rhs' ma(0/1)
    assert e(N)==16 & e(ma)==1 & e(near_boundary)==1
    assert e(N_models)==2 & e(N_ma_near)==1 & e(N_ma_excluded)==0
    assert e(ma_retry)==0 & "`e(solver)'"=="qr_lm"
    assert abs(e(ma_margin)-5e-5)<1e-7 & abs(e(rss)-1)<1e-8
    assert abs(e(ma_minroot)-(.99995)^(-.5))<1e-7
    // A fixed order is honored even below the search threshold.
    `cmd' z, `rhs' ma(1)
    assert e(ma)==1 & e(near_boundary)==1 & e(ma_retry)==0
    assert e(N_ma_near)==1 & e(N_ma_excluded)==0 & e(N_skipped)==0
    assert e(ma_margin)>1e-8 & e(ma_margin)<1e-6
    assert abs(_b[ma1]-.9999995)<1e-7 & abs(e(rss)-1)<1e-8
    scalar fixed_ic=e(icvalue)
    `cmd' z, `rhs'
    assert e(ma)==0 & "`e(solver)'"=="qr" & e(N_starts)==0
    assert e(icvalue)>fixed_ic
    matrix B0=e(b)
    scalar ss0=e(rss)
    foreach rule in "0/1" "0/1, joint" {
        `cmd' z, `rhs' ma(`rule') trace
        assert e(ma)==0 & "`e(solver)'"=="qr" & e(ma_retry)==0
        assert e(N_requested)==2 & e(N_models)==1 & e(N_ma_excluded)==1
        assert e(N_ma_near)==0 & e(N_skipped)==1 & e(N_failed)==0
        assert e(N_rank)==0 & e(N_infeasible)==0 & e(N_precluded)==0
        assert e(rss)==ss0 & e(near_boundary)==0 & missing(e(ma_margin))
        matrix B1=e(b)
        assert mreldif(B0,B1)<1e-12
        estat selection
        assert r(N_ma_excluded)==1 & r(ma_retry)==0
        matrix S=r(table)
        assert rowsof(S)==1 & S[1,2]==0 & abs(S[1,4]-e(icvalue))<1e-8
        estat diagnostics
        assert r(N_ma_excluded)==1 & r(ma_retry)==0 & r(N_ma_near)==0
    }
}

// Explicit data keep these examples independent of the Stata RNG.
// x gives an interior alternative, z has none, w admits order two
// in the first pass. Row t supplies the regressor for target t+1.
clear
input double x0 double yr double z0 double yf double w0 double ym
   20     .     3     .   -12     .
  -26   9.0     8  -2.1    18   2.4
    4   0.2     3  -8.6   -12   1.4
   -6   9.2   -13 -10.1    25  -6.6
   -5  -3.8     9  -6.9   -17   2.5
   -2  13.5     4  -0.3     4 -15.1
  -20  19.4    -5  11.2    -9  -5.8
   -2  -6.0     6  21.5   -14 -17.7
   -9  -7.6     4 -15.2    -8 -10.2
   33   0.3     3 -44.8   -28  17.6
    2  33.9     0 -20.1    12  21.6
   -4  16.6     5  -6.0     5  28.6
   -3  -6.2    -7  -0.5    -3  10.5
   -7   7.1    -2   1.9    -5   7.1
  -11  -1.1    -5  22.4    16  -3.5
   -4 -15.3     6   8.5   -16   7.8
    0   4.8     0 -13.2     0  14.2
end
generate long t=_n
tsset t
generate double x1=sin(.4*t)
foreach cmd in bumidas umidas rmidas {
    local opt
    if "`cmd'"=="rmidas" local opt method(step) steps(1)
    // Both lowest-RSS starts are screened. With zero allowed the
    // procedure must stop at MA(0), even though MA(1) has another start.
    `cmd' yr, hf(x=1) `opt' ma(0/2)
    assert e(N_ma_excluded)==2 & e(ma_retry)==0 & e(ma)==0
    assert e(N_requested)==3 & e(N_models)==1 & e(N_skipped)==2
    assert abs(e(rss)-1176.604532677442)<1e-6
    foreach rule in "1/2" "1/2, joint" {
        // The only admissible second-pass fit is the interior MA(1).
        `cmd' yr, hf(x=1) `opt' ma(`rule') trace
        assert e(ma)==1 & e(ma_retry)==1 & e(N_ma_excluded)==1
        assert e(N_failed)==0 & e(N_skipped)==1 & e(N_ma_near)==0
        assert e(N_requested)==2+("`rule'"=="1/2")
        assert e(N_requested)==e(N_models)+e(N_skipped)
        assert e(N_starts)==3 & inrange(e(N_valid),1,2)
        assert abs(_b[ma1]+.237472)<1e-4 & e(ma_margin)>.75
        assert abs(e(rss)-1163.63865852123)<1e-4
        matrix S=e(selection_table)
        assert rowsof(S)==1 & S[1,2]==1 & abs(S[1,4]-e(icvalue))<1e-8
        if "`rule'"=="1/2" {
            matrix L=e(lagtable)
            assert rowsof(L)==1 & L[1,2]==0
        }
        estat diagnostics, roots
        assert r(ma_retry)==1 & r(N_ma_excluded)==1 & r(minroot)>4
        estat selection
        assert r(ma_retry)==1 & r(N_ma_excluded)==1
        predict double eu, residuals
        generate double sq=eu^2
        quietly summarize sq if e(sample), meanonly
        assert reldif(r(sum),e(rss))<1e-10
        drop eu sq
        // A surviving positive order prevents retry of the other order.
        `cmd' ym, hf(w=1) `opt' ma(`rule')
        assert e(ma)==2 & e(ma_retry)==0 & e(N_ma_excluded)==1
        assert e(ma_margin)>.1 & abs(e(rss)-1154.27195345702)<1e-4
        // A required positive range must never silently return zero.
        capture noisily `cmd' yf, hf(z=1) `opt' ma(`rule')
        assert _rc==198
    }
}
// The retry must also rebuild a joint recursive path and refit the
// eligible start under an alternative covariance calculation.
umidas yr, hf(x=1/2) ma(1/2, joint) search(recursive) vce(hac nwest 2)
assert e(ma_retry)==1 & e(ma)==1 & e(N_ma_excluded)==3
assert e(N_requested)==4 & e(N_skipped)==3 & e(N_models)==1
assert abs(e(rss)-1163.63865852123)<1e-4
estat selection, path
matrix P=r(table)
assert rowsof(P)==1 & P[1,1]==1 & P[1,2]==1 & abs(P[1,3]-e(icvalue))<1e-8

// Identical fit and lag selection after rescaling the columns.
clear
set obs 180
generate long t=_n
tsset t
generate double x0=sin(.34*t*t)
generate double x1=cos(.37*t*t)
generate double x2=sin(.73*t)
generate double g0=x0*1e-6
generate double g1=x1*1e6
generate double g2=x2
generate double y=.5+.8*L.x0-.7*L.x1+.1*cos(.16*t*t)
umidas y, hf(x=1/3)
assert "`e(solver)'"=="qr" & e(N_models)==3
matrix Q=e(orders)
scalar qr_rss=e(rss)
predict double yhat
umidas y, hf(g=1/3)
matrix G=e(orders)
assert G[1,1]==Q[1,1] & G[1,1]==2
assert reldif(qr_rss,e(rss))<1e-10 & e(N_models)==3
predict double ghat
assert abs(yhat-ghat)<1e-9 if e(sample)
di as result "QR and MA boundary checks passed."
