// RMIDAS 1.0.0. Test basis restrictions and recovery of effective weights.
clear
set seed 443
set obs 400
generate t=_n
tsset t
generate double c=rnormal()
forvalues j=0/5 {
    generate double x`j'=rnormal()
    generate double z`j'=rnormal()
}
generate double y=0.1*rnormal()+0.3*c
forvalues j=0/5 {
    local a=`j'+1
    replace y=y+exp(-0.35*`a'+0.015*`a'^2)*x`j'[_n-1] ///
        +exp(0.28*`a'-0.05*`a'^2)*z`j'[_n-1] if _n>1
}
foreach h in 1 3 {
    generate double w0=0
    generate double w1=0
    generate double w2=0
    forvalues j=0/5 {
        forvalues r=0/2 {
            replace w`r'=w`r'+(`j'+1)^`r'*L`h'.x`j'
        }
    }
    regress y w0 w1 w2 L`h'.y c
    predict double bench
    foreach type in almon legendre {
        rmidas y, hf(x=6) lf(y=1) method(`type') degree(2) horizon(`h') controls(c)
        predict double fitted
        assert abs(bench-fitted)<1e-8 if e(sample)
        matrix W=e(weights)
        matrix LFc=e(lfcoef)
        matrix Cc=e(controlcoef)
        generate double manual=e(constant)+LFc[1,1]*L`h'.y+Cc[1,1]*c
        forvalues j=0/5 {
            replace manual=manual+W[1,`j'+1]*L`h'.x`j'
        }
        assert abs(fitted-manual)<1e-9 if e(sample)
        drop fitted manual
    }
    drop bench w0 w1 w2
}

generate double s1=L.x0+L.x1
generate double s2=L.x2+L.x3
generate double s3=L.x4+L.x5
regress y s1 s2 s3, noconstant
predict double stepfit
rmidas y, hf(x=6) method(step) steps(3) noconstant
predict double sf
assert abs(sf-stepfit)<1e-9 if e(sample)
assert e(constant)==0
rmidas y, hf(x=2/5 z=4) method(almon) degree(2)
assert e(N_skipped)==1 & e(N_models)==3
rmidas y, hf(x=1p/2p z=1p/2p) hfn(3) common method(step) steps(2)
assert e(N_models)==2
rmidas y, hf(x z) hfn(7 5) porder(1) method(legendre) degree(2)
matrix O=e(orders)
assert O[1,1]==6 & O[1,2]==4 & O[1,3]==1
rmidas y, hf(x=6 z=6) method(expalmon) controls(c) regression
matrix S=e(shapeweights)
matrix W=e(weights)
matrix P=e(shapeparams)
predict double fit
predict double residual, residuals
assert abs(fit+residual-y)<1e-9 if e(sample)
forvalues i=1/2 {
    scalar total=0
    forvalues j=1/6 {
        assert S[`i',`j']>=0
        assert abs(S[`i',`j']*P[`i',1]-W[`i',`j'])<1e-9
        scalar total=total+S[`i',`j']
    }
    assert abs(total-1)<1e-10
}
rmidas
rmidas, regression
foreach invalid in "hf(x=2) method(almon) degree(2)" "hf(x=2) method(beta)" "hf(x=3) method(legendre) degree(3)" "hf(x=3) method(step) steps(4)" "hf(x=3) method(bad)" "hf(x=3) method(beta) degree(2)" {
    capture noisily rmidas y, `invalid'
    assert _rc!=0
}
di as result "All rmidas regression tests passed."
