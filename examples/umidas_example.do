// UMIDAS 1.0.0 | Compare order-based, term-based and period-based models.
// Synthetic, already aligned daily oil and weekly gasoline slots. All origin values are observed.
clear
set seed 20261218
set obs 260
generate long m = tm(2000m1)+_n-1
format m %tm
tsset m
forvalues j=0/43 {
    generate double oil`j' = rnormal()
    if `j'<10 generate double gas`j' = rnormal()
}
generate double ip=rnormal()
generate double error=rnormal()
generate double inflation=error
replace inflation=0.45*L.inflation+0.3*L.oil0+0.1*L.gas0 ///
    +0.18*L.ip+error+0.55*L.error if _n>=2

// Conventional p=1 gives 20 oil terms, four gas terms and one LF target term.
umidas inflation, hf(oil gas) hfn(21 5) porder(1)
matrix list e(orders)

// Compare four combinations of one- and two-month windows.
umidas inflation, hf(oil=1p/2p gas=1p/2p) hfn(21.7 4.33) ///
    lf(inflation=2 ip=1) ma(0/1) trace
matrix list e(hfterms)
predict double xbhat
predict double innovations, residuals

// Link the two windows, then cross the two alternatives with both MA orders.
umidas inflation, hf(oil=1p/2p gas=1p/2p) hfn(21.7 4.33) ///
    lf(inflation=2 ip=1) common ma(0/1, joint) trace

// One direct equation at a three-month horizon with fixed order MA(1).
umidas inflation, hf(oil=2 gas=4) lf(inflation=2 ip=1) ma(1) horizon(3) vce(hac nwest 3)
umidas, regression
