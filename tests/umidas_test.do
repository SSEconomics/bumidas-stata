// UMIDAS 1.0.0. Independent windows, common ranges and conventional orders.
clear
set seed 9271
set obs 240
generate long month = tm(2000m1)+_n-1
format month %tm
tsset month
forvalues j=0/43 {
    generate double oil`j'=rnormal()
    if `j'<10 generate double gas`j'=rnormal()
}
generate double inflation=rnormal()
generate double ip=rnormal()
replace inflation=inflation+L.oil0+0.3*L.gas1+0.25*L.ip if _n>1

foreach cmd in bumidas umidas {
    `cmd' inflation, hf(oil=1p/2p gas=1p/2p) hfn(21.7 4.33) lf(inflation=2 ip=1)
    matrix M=e(maxorders)
    assert M[1,1]==43 & M[1,2]==9 & M[1,3]==2 & M[1,4]==1
    assert e(N_models)==4
    `cmd' inflation, hf(oil=1p/2p gas=1p/2p) hfn(21.7 4.33) common
    assert e(N_models)==2
    matrix K=e(hfterms)
    assert (K[1,1]==22 & K[1,2]==4) | (K[1,1]==43 & K[1,2]==9)
    `cmd' inflation, hf(oil=2/2p gas=4/2p) hfn(21.7 4.33)
    assert e(N_models)==42*6
    `cmd' inflation, hf(oil=2 gas=4) lf(inflation=2 ip=1) horizon(3)
    predict double f_`cmd'
}
assert abs(f_bumidas-f_umidas)<1e-10 if e(sample)
regress inflation L3.oil0 L3.oil1 L3.gas0 L3.gas1 L3.gas2 L3.gas3 L3.inflation L4.inflation L3.ip
predict double f_ols
assert abs(f_umidas-f_ols)<1e-9 if e(sample)

umidas inflation, hf(oil gas) hfn(21 5) porder(1)
matrix C=e(orders)
assert C[1,1]==20 & C[1,2]==4 & C[1,3]==1
predict double conventional
umidas inflation, hf(oil=20 gas=4) lf(inflation=1)
predict double explicit
assert abs(explicit-conventional)<1e-10 if e(sample)
umidas, regression
umidas inflation in 1/14, hf(oil=1/15 gas=1/4) lf(inflation=2) trace
assert e(N_models)>0 & e(N_skipped)>0 & e(N_requested)==60
capture noisily umidas inflation in 1/14, hf(oil=15 gas=4) lf(inflation=2)
assert _rc!=0
capture noisily umidas inflation, hf(oil=2) porder(2)
assert _rc==198
capture noisily umidas inflation, hf(oil gas) hfn(3 4 5)
assert _rc==198
capture noisily umidas inflation, hf(oil=1p/2p gas=3p/4p) hfn(5 2) common
assert _rc==198
di as result "All umidas regression tests passed."
