// RMIDAS 1.0.0 | Direct regressions with restricted HF coefficients.
clear
set seed 27006
set obs 360
generate long t=tm(1995m1)+_n-1
format t %tm
tsset t
generate double u=rnormal()
generate double y=u
generate double ip=rnormal()
forvalues j=0/7 {
    generate double x`j'=rnormal()
    if `j'<4 generate double z`j'=rnormal()
    replace y=y+0.65*exp(-0.11*`j'-0.033*`j'^2)*L.x`j' if t>t[1]
}
replace y=y+0.24*L.ip+0.35*L.u if _n>1

// At least three terms per active block for a quadratic Almon polynomial.
rmidas y, hf(x=8 z=4) lf(y=1 ip=1) method(almon) degree(2) ma(0/1)
matrix list e(weights)
rmidas y, hf(x=4/8) lf(y=1) method(step) steps(3) horizon(3) vce(hac nwest 3)
rmidas y, hf(x) hfn(5) porder(2) method(legendre) degree(3)

foreach shape in expalmon beta {
    rmidas y, hf(x=8) lf(ip=1) method(`shape') ma(1)
    estat diagnostics
    matrix list e(shapeweights)
    matrix list e(shapeparams)
    predict double fitted_`shape'
    predict double residual_`shape', residuals
}
rmidas, regression
list t y fitted_expalmon fitted_beta in -5/l, noobs
