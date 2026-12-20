// External checks of forecasts and information-criterion minima.
version 11.0
clear
set seed 736432
quietly set obs 260
generate int t=_n
tsset t
forvalues j=0/42 {
    gen double oil`j'=rnormal()
    if `j'<9 gen double gas`j'=rnormal()
}
gen double ip=rnormal()
gen double u=rnormal()
gen double y=u
replace y=.35*L.y+.5*L.oil0-.4*L.oil1+.6*L.gas0+.25*L.ip+u+.4*L.u if t>1
local T 200

// Compare every predicted row, including held-out targets, with direct OLS.
foreach h in 1 3 12 {
    local g=`h'+1
    quietly regress y L`h'.oil0 L`h'.oil1 L`h'.gas0 L`h'.gas1 ///
        L`h'.gas2 L`h'.gas3 L`h'.y L`g'.y L`h'.ip if t<=`T'
    quietly predict double ref, xb
    foreach cmd in bumidas umidas rmidas {
        local opt
        if "`cmd'"=="rmidas" {
            // Two steps on two terms are unrestricted in each block.
            quietly regress y L`h'.oil0 L`h'.oil1 L`h'.gas0 L`h'.gas1 L`h'.y L`g'.y L`h'.ip if t<=`T'
            drop ref
            quietly predict double ref, xb
            local opt "method(step) steps(2) hf(oil=2 gas=2)"
        }
        else local opt "hf(oil=2 gas=4)"
        quietly `cmd' y if t<=`T', `opt' lf(y=2 ip=1) horizon(`h') vce(hac nwest `h')
        assert e(converged)==1 & e(last)==`T'
        quietly predict double f
        assert missing(f)==missing(ref)
        assert abs(f-ref)<1e-8 if !missing(ref)
        quietly estat accuracy
        scalar ms=r(msfe)
        assert r(first)==`T'+`h' & r(N)==_N-`T'-`h'+1
        generate double loss=(y-f)^2 if t>=`T'+`h'
        quietly summarize loss, meanonly
        assert reldif(r(mean),scalar(ms))<1e-10
        drop f loss
    }
    drop ref
}

// Estimate the comparison BIC outside the package using the same target rows.
capture program drop _six_bic
program define _six_bic, rclass
    version 11.0
    args a b h
    local rhs L`h'.y L`h'.ip
    foreach v in oil gas {
        local n=cond("`v'"=="oil",`a',`b')
        forvalues j=0/`=`n'-1' {
            local rhs `rhs' L`h'.`v'`j'
        }
    }
    quietly regress y `rhs' if cmp
    return scalar bic=-2*e(ll)+ln(e(N))*e(rank)
end

// Two nominal months, 43 daily quotes and nine weekly quotes at the maximum.
foreach scheme in counts periods common {
    local block "oil=1p/2p gas=1p/2p"
    local aa "22 43"
    local bb "4 9"
    local flag
    if "`scheme'"=="common" local flag common
    if "`scheme'"=="counts" {
        local block "oil=2/2p gas=4/2p"
        local aa "2/43"
        local bb "4/9"
    }
    quietly bumidas y if t<=`T', hf(`block') hfn(21.7 4.33) lf(y=1 ip=1) horizon(3) `flag'
    gen byte cmp=e(sample)
    scalar selected=e(icvalue)
    matrix ord=e(orders)
    local expected=e(N_models)
    scalar bestscore=.
    local visits 0
    foreach a of numlist `aa' {
        foreach b of numlist `bb' {
            if "`scheme'"=="common" & ((`a'==22)!=(`b'==4)) continue
            local ++visits
            quietly _six_bic `a' `b' 3
            if r(bic)<scalar(bestscore)-1e-9 {
                scalar bestscore=r(bic)
                local oilbest `a'
                local gasbest `b'
            }
        }
    }
    assert `visits'==`expected' & abs(scalar(bestscore)-scalar(selected))<1e-6
    assert ord[1,1]==`oilbest' & ord[1,2]==`gasbest'
    drop cmp
}

// Check each accepted greedy step and the stopping rule independently.
quietly bumidas y if t<=`T', hf(oil=1/6 gas=1/5) lf(y=1 ip=1) search(recursive)
matrix path=e(path)
generate byte cmp=e(sample)
local a 1
local b 1
local row 1
quietly _six_bic 1 1 1
scalar cur=r(bic)
while 1 {
    assert `row'<=rowsof(path)
    assert path[`row',1]==`a' & path[`row',2]==`b'
    assert abs(path[`row',6]-scalar(cur))<1e-6
    scalar growoil=.
    scalar growgas=.
    if `a'<6 {
        quietly _six_bic `=`a'+1' `b' 1
        scalar growoil=r(bic)
    }
    if `b'<5 {
        quietly _six_bic `a' `=`b'+1' 1
        scalar growgas=r(bic)
    }
    if missing(scalar(growoil)) & missing(scalar(growgas)) continue, break
    if min(scalar(growoil),scalar(growgas))>=scalar(cur)-1e-9 continue, break
    if scalar(growgas)<=scalar(growoil)+1e-9 {
        local ++b
        scalar cur=scalar(growgas)
    }
    else {
        local ++a
        scalar cur=scalar(growoil)
    }
    local ++row
}
assert `row'==rowsof(path)
drop cmp
program drop _six_bic

// Compare joint and sequential order searches against a grid of 27 fixed fits.
local lf "lf(y=2 ip=1)"
quietly bumidas y if t<=`T', hf(oil=1/3 gas=0/2) `lf' ma(0/2, joint)
matrix joint=e(orders)
scalar js=e(icvalue)
local jq=e(ma)
generate byte cmp=e(sample)
quietly bumidas y if t<=`T', hf(oil=1/3 gas=0/2) `lf' ma(0/2)
matrix seq=e(orders)
scalar ss=e(icvalue)
local sq=e(ma)
assert cmp==e(sample)
matrix scores=J(9,3,.)
scalar low=.
scalar lowzero=.
forvalues a=1/3 {
    forvalues b=0/2 {
        local i=(`a'-1)*3+`b'+1
        forvalues q=0/2 {
            capture quietly bumidas y if cmp, hf(oil=`a' gas=`b') `lf' ma(`q')
            local rc=_rc
            if `rc' {
                assert `rc'==198 & `q'>0
                continue
            }
            assert cmp==e(sample)
            if `q'>0 & e(ma_margin)<1e-6 continue
            matrix scores[`i',`q'+1]=e(icvalue)
            if e(icvalue)<scalar(low)-1e-9 {
                scalar low=e(icvalue)
                assert e(ma)==`q'
                local ja `a'
                local jb `b'
                local jorder `q'
            }
            if !`q' & e(icvalue)<scalar(lowzero)-1e-9 {
                scalar lowzero=e(icvalue)
                local sa `a'
                local sb `b'
                local si `i'
            }
        }
    }
}
assert abs(scalar(js)-scalar(low))<1e-6 & `jq'==`jorder'
assert joint[1,1]==`ja' & joint[1,2]==`jb'
scalar slow=.
forvalues q=0/2 {
    if scores[`si',`q'+1]<scalar(slow)-1e-9 {
        scalar slow=scores[`si',`q'+1]
        local sorder `q'
    }
}
assert abs(scalar(ss)-scalar(slow))<1e-6 & `sq'==`sorder'
assert seq[1,1]==`sa' & seq[1,2]==`sb'
di as result "Direct forecasts, window searches, forward path and MA grids passed."
