// Inference should leave coefficients, forecasts, selection and the sample intact.
version 11.0
clear
set seed 19021
set obs 260
generate long t=_n
tsset t
generate double x0=rnormal()
generate double x1=rnormal()
generate double noise=(.5+abs(x0))*rnormal()
generate double y=1+.7*L2.x0-.15*L2.x1+noise+.5*L.noise
quietly regress y L2.x0 L2.x1 if t<=230, vce(robust)
matrix HC=e(V)
matrix refb=e(b)
quietly newey y L2.x0 L2.x1 if t<=230, lag(3)
matrix NW=e(V)
foreach cmd in bumidas umidas rmidas {
    local opts
    if "`cmd'"=="rmidas" local opts method(step) steps(2)
    local fixed "hf(x=2) horizon(2) `opts'"
    `cmd' y if t<=230, `fixed'
    matrix V0=e(V)
    matrix B0=e(b)
    assert mreldif(B0,refb)<1e-9
    predict double orig
    `cmd' y if t<=230, `fixed' vce(robust) regression
    matrix V=e(V)
    matrix model=e(V_modelbased)
    assert mreldif(V,HC)<1e-8 & mreldif(model,V0)<1e-10
    assert "`e(vce)'"=="robust"
    `cmd' y if t<=230, `fixed' vce(hac nwest 0)
    matrix V=e(V)
    assert mreldif(V,HC)<1e-8
    `cmd' y if t<=230, `fixed' vce(hac nwest 3)
    matrix V=e(V)
    matrix B=e(b)
    assert mreldif(V,NW)<1e-8 & mreldif(B,B0)<1e-10
    assert e(hac_lag)==3 & "`e(kernel)'"=="bartlett"
    predict double same
    assert reldif(orig,same)<1e-10 if t>2
    drop orig same
    estat vce
    estat ic
    estat weights
    matrix A=r(table)
    assert abs(A[1,4]^2-V[1,1])<1e-9
    assert abs(A[2,8]^2-(V[1,1]+V[2,2]+2*V[1,2]))<1e-9
}
bumidas y if t<=230, hf(x=1/2) ma(0/1, joint) horizon(2)
matrix B=e(b)
matrix L=e(selection_table)
generate byte used=e(sample)
bumidas y if t<=230, hf(x=1/2) ma(0/1, joint) horizon(2) vce(hac nwest 3)
matrix C=e(b)
matrix M=e(selection_table)
assert mreldif(B,C)<1e-10 & mreldif(L,M)<1e-10 & used==e(sample)
foreach bad in "cluster" "hac" "hac nwest" "hac nwest -1" "hac nwest 1.5" "hac nwest 999" "robust 2" {
    capture noisily bumidas y, hf(x=1) vce(`bad')
    assert _rc==198
}
display as result "Covariance checks passed."
