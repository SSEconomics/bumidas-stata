// Public postestimation interface, calendar, sample, stored models and graphs.
version 11.0
clear
set seed 19022
set obs 320
generate long t=_n
tsset t
forvalues j=0/5 {
    generate double x`j'=rnormal()
    generate double g`j'=rnormal()
}
generate double ip=rnormal()
generate double ctrl=sin(t*.34)
generate double u=rnormal()
generate double y=.1+.2*L2.x0-.25*L2.x1+.35*L2.g0+.25*L2.ip+.2*ctrl+u+.51*L2.u
generate double bench=L2.y
replace bench=. if t==291
foreach cmd in bumidas umidas rmidas {
    local opts
    if "`cmd'"=="rmidas" local opts method(step) steps(2)
    // A visible nonlinear fit should report its summary without printing
    // the running count of valid starts. Keep the main log open.
    tempfile fitlog
    tempname fitname stream
    quietly log using "`fitlog'", name(`fitname') text replace
    capture noisily `cmd' y if t<=280 & t!=60, hf(x=2 g=2) lf(ip=1 y=1) controls(ctrl) ///
        horizon(2) ma(1) `opts' vce(robust)
    local fitrc=_rc
    quietly log close `fitname'
    if `fitrc' exit `fitrc'
    local sawfit 0
    local stray 0
    file open `stream' using "`fitlog'", read text
    file read `stream' line
    while r(eof)==0 {
        if strpos(`"`macval(line)'"',"Horizon = 2") local sawfit 1
        if regexm(trim(`"`macval(line)'"'),"^[0-9]+$") local ++stray
        file read `stream' line
    }
    file close `stream'
    assert `sawfit'==1 & `stray'==0
    assert e(N_starts)==3 & inrange(e(N_valid),1,e(N_starts))
    assert e(first)==5 & e(last)==280 & e(N)==275
    matrix Calendar=e(calendar)
    assert rowsof(Calendar)==2 & Calendar[1,2]==59 & Calendar[2,1]==61
    predict double f, xb
    predict double r, residuals
    predict double s, structural
    predict double a, contribution(hf x)
    predict double b, contribution(hf g)
    predict double c, contribution(lf ip)
    predict double d, contribution(lf y)
    predict double m, contribution(ma)
    predict double ectrl, contribution(controls)
    predict double intercept, contribution(constant)
    assert abs(f-a-b-c-d-m-ectrl-intercept)<1e-8 if t>=5
    assert abs(s+m-f)<1e-9 & abs(f+r-y)<1e-9 if t>=5
    assert abs(ectrl-ctrl*_b[ctrl])<1e-9 if t>=5
    assert m==0 if t==62
    assert abs(m-_b[ma1]*L2.r)<1e-8 if t>=7 & t!=62
    assert abs(d-_b[L2.y]*L2.y)<1e-8 if t>=5
    predict double only if t==282, contribution(ma)
    assert only==m if t==282
    assert missing(only) if t!=282
    capture noisily predict double bad, contribution(hf wrong)
    assert _rc==198
    capture noisily predict double bad, structural residuals
    assert _rc==198
    estat diagnostics, roots
    matrix R=r(roots)
    assert rowsof(R)==2 & e(N_valid)>=1 & e(N_starts)==3 & e(iterations)>0
    assert abs(R[1,3]-abs(_b[ma1])^(-.5))<1e-7
    assert abs(R[1,6]*R[1,3]-1)<1e-8
    assert abs(e(ma_margin)-(1-abs(_b[ma1])))<1e-9
    estat accuracy if t>=281, benchmark(bench)
    matrix A=r(table)
    assert A[1,1]==38 & A[2,1]==38 & r(N_eligible)==39 & r(N_missing)==1
    assert r(first)==282 & r(last)==320 & r(N_excluded)==1
    generate double sq=r^2
    quietly summarize sq if t>=282 & !missing(bench), meanonly
    assert reldif(A[1,3],r(mean))<1e-10
    assert abs(A[1,7]-(1-A[1,3]/A[2,3]))<1e-10
    estat accuracy, insample
    assert r(N)==e(N) & reldif(r(msfe),e(rss)/e(N))<1e-9
    estat accuracy, benchmark(y)
    assert missing(r(relative)) & missing(r(r2_oos))
    capture noisily estat accuracy if t==281
    assert _rc==2000
    tempfile disk
    quietly estimates save "`disk'", replace
    quietly regress y x0
    quietly estimates use "`disk'"
    predict double loaded
    assert reldif(loaded,f)<1e-10 if t>=5
    estat accuracy
    assert r(N)==39
    preserve
    drop if t==100
    capture noisily predict double wrong
    local fail=_rc
    restore
    assert `fail'!=0
    preserve
    quietly replace y=y+10 if t==101
    capture noisily predict double changed
    local fail=_rc
    restore
    assert `fail'==198
    drop f r s a b c d m ectrl intercept only sq loaded
}

* Verify postestimation on a fixed design including generic Stata commands.
bumidas y if t<=280, hf(x=5 g=2) horizon(2)
estimates store BMDbase
test L2.x1 L2.x2
testparm L2.x1 L2.x2
lincom L2.x0+L2.x1
nlcom (sq: _b[L2.x0]^2)
testnl (_b[L2.x0]^2 = .04)
estat weights, hf(x) level(90)
matrix W=r(table)
assert rowsof(W)==5 & W[1,2]==0
assert abs(W[1,3]-_b[L2.x0])<1e-10
assert abs(W[1,5]-(_b[L2.x0]-invttail(e(df_r),.05)*_se[L2.x0]))<1e-9
capture noisily estat weights, normalized
assert _rc==198
predict double nom, contribution(ma)
assert nom==0 if t>=3
predict double linear
predict double structural, structural
assert linear==structural
umidas y if t<=270, hf(x=5 g=2) horizon(2)
estimates store BMDshort
rmidas y if t<=280, hf(x=5 g=2) horizon(2) method(almon) degree(1)
matrix first=e(b)
capture noisily estat weights, hf(x) compare(BMDshort)
assert _rc==459
assert "`e(cmd)'"=="rmidas"
estat weights, hf(x) compare(BMDbase) cumulative level(90) graph nodraw name(bmd_w, replace)
matrix U=r(comparison)
matrix T=r(table)
matrix after=e(b)
assert mreldif(U,W)<1e-8
assert mreldif(first,after)==0 & "`e(cmd)'"=="rmidas"
assert abs(T[1,3]-(_b[HF1_A0]+_b[HF1_A1]))<1e-9
lincom 2*HF1_A0+3*HF1_A1
assert abs(T[2,8]-r(se))<1e-8
estat weights, graph nodraw name(bmd_panels, replace)
estimates store BMDalmon
estimates table BMDbase BMDalmon
estimates stats BMDbase BMDalmon
estimates restore BMDbase
assert "`e(cmd)'"=="bumidas"
estimates drop BMDbase BMDshort BMDalmon

* Matrices retained at estimation and distinct MA selection stages.
bumidas y if t<=280, hf(x=1/6 g=1/6) horizon(2) ic(aic)
estat selection
matrix S=r(table)
assert rowsof(S)==20 & abs(S[1,5]-e(icvalue))<1e-7
forvalues j=2/20 {
    assert S[`j',6]>=S[`j'-1,6]-1e-8
}
estat selection, top(4) graph nodraw name(bmd_s, replace)
matrix S=r(table)
assert rowsof(S)==4 & S[1,6]==0
capture noisily estat selection, path
assert _rc==198
umidas y if t<=280, hf(x=1/3 g=1/2) horizon(2) ma(1/2) search(recursive)
estat selection, path
matrix S=r(table)
matrix P=e(path)
assert mreldif(P,S)==0
estat selection, lagstage
matrix S=r(table)
assert S[1,3]==0
estat selection
matrix S=r(table)
assert e(N_ma_rejected)>=0 & inrange(e(N_ma_near),0,e(N_models))
assert S[1,3]==e(ma) & e(ma)>0 & abs(S[1,5]-e(icvalue))<1e-7
assert r(N_ma_excluded)==e(N_ma_excluded) & r(ma_retry)==e(ma_retry)
assert e(N_skipped)==e(N_rank)+e(N_infeasible)+e(N_failed)+e(N_precluded)+e(N_ma_excluded)
estat diagnostics, graph nodraw name(bmd_r, replace)
estat accuracy, benchmark(bench) graph nodraw name(bmd_a, replace)
estat accuracy, graph nodraw name(bmd_f, replace)
assert e(N)==278 & e(sample)==inrange(t,3,280)
graph drop bmd_w bmd_panels bmd_s bmd_r bmd_a bmd_f
display as result "Postestimation checks passed."
