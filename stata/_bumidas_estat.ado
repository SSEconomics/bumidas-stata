*! version 1.0.0 19dec2026
program define _bumidas_estat, rclass
    version 11.0
    if !inlist("`e(cmd)'","bumidas","umidas","rmidas") error 301
    gettoken sub rest : 0, parse(" ,")
    if "`sub'"=="weights" _bmd_weights `rest'
    else if "`sub'"=="selection" _bmd_selection `rest'
    else if "`sub'"=="diagnostics" _bmd_diagnostics `rest'
    else if "`sub'"=="accuracy" _bmd_accuracy `rest'
    else estat_default `0'
    return add
end

// Return the comparison in a caller-owned matrix. The original estimation
// results are restored even if the other model or its checks fail.
program define _bmd_peer
    version 11.0
    syntax name(name=result), COMPare(name) Level(cilevel) [HF(name) NORMALized]
    tempname saved calendar other
    local dep "`e(depvar)'"
    local clock "`e(timevar)'"
    local h=e(horizon)
    local delta=e(tdelta)
    local names "`e(hf)'"
    matrix `calendar'=e(calendar)
    _estimates hold `saved', restore
    quietly estimates restore `compare'
    if !inlist("`e(cmd)'","bumidas","umidas","rmidas") {
        di as error "compare() requires a stored MIDAS model"
        exit 198
    }
    if "`dep'"!="`e(depvar)'" | "`clock'"!="`e(timevar)'" | `h'!=e(horizon) | `delta'!=e(tdelta) {
        di as error "outcome, time setting or horizon differs"
        exit 459
    }
    matrix `other'=e(calendar)
    if rowsof(`calendar')!=rowsof(`other') {
        di as error "estimation dates differ"
        exit 459
    }
    if mreldif(`calendar',`other')!=0 {
        di as error "estimation dates differ"
        exit 459
    }
    if "`hf'"=="" & "`names'"!="`e(hf)'" {
        di as error "HF lists differ. Use hf() to compare one common block."
        exit 459
    }
    if "`hf'"!="" local block hf(`hf')
    _bumidas_engine weighttable `result', `block' `normalized' level(`level')
    if "`hf'"!="" {
        local index : list posof "`hf'" in names
        forvalues i=1/`=rowsof(`result')' {
            matrix `result'[`i',1]=`index'
        }
    }
end

program define _bmd_weights, rclass
    version 11.0
    syntax [, HF(name) CUMulative NORMALized Level(cilevel) COMPare(name) GRAPH NOCI *]
    if "`graph'"=="" & `"`options'`noci'"'!="" {
        di as error "specify graph to use graph options"
        exit 198
    }
    tempname T P G
    if "`hf'"!="" local block hf(`hf')
    _bumidas_engine weighttable `T', `block' `normalized' level(`level')
    if "`compare'"!="" _bmd_peer `P', compare(`compare') `block' `normalized' level(`level')
    local names "`e(hf)'"
    local kind "Effective HF coefficients"
    if "`normalized'"!="" local kind "Normalized shares"
    local col 3
    local alt 7
    if "`cumulative'"!="" {
        local kind "Cumulative `kind'"
        local col 7
        local alt 3
    }
    di as text "`kind'    Lag 0 is the latest observation at the origin"
    di as text "Covariance   `e(vce)'    Pointwise intervals conditional on the selected model"
    local matrices `T'
    if "`compare'"!="" local matrices `T' `P'
    foreach M of local matrices {
        if "`M'"=="`P'" di _n as text "Stored comparison    `compare'"
        local previous 0
        forvalues i=1/`=rowsof(`M')' {
            local g=`M'[`i',1]
            if `g'!=`previous' {
                local name : word `g' of `names'
                di _n as txt "Block `g'    `name'"
                local lastcol "Cumulative"
                if "`cumulative'"!="" local lastcol "Individual"
                di as txt "   Lag      Estimate     Std. err.       [`level'% conf. interval]    `lastcol'"
                local previous `g'
            }
            di as result %6.0f `M'[`i',2] %14.6g `M'[`i',`col'] %14.6g `M'[`i',`col'+1] ///
                %16.6g `M'[`i',`col'+2] %16.6g `M'[`i',`col'+3] %14.6g `M'[`i',`alt']
        }
    }
    if "`graph'"!="" {
        matrix `G'=(`T',J(rowsof(`T'),1,0))
        if "`compare'"!="" matrix `G'=(`G' \ (`P',J(rowsof(`P'),1,1)))
        matrix colnames `G'=block lag eff se lo hi cum cse clo chi peer
        preserve
        quietly drop _all
        quietly svmat double `G', names(col)
        tempname lab
        local i 0
        foreach v of local names {
            local ++i
            if `i'==1 label define `lab' 1 "`v'"
            else label define `lab' `i' "`v'", add
        }
        label values block `lab'
        local b eff
        local lower lo
        local upper hi
        if "`cumulative'"!="" {
            local b cum
            local lower clo
            local upper chi
        }
        local bands
        local lines "(connected `b' lag if !peer, sort mcolor(navy) lcolor(navy) msize(small))"
        local show off
        local leg
        if "`noci'"=="" local bands "(rcap `lower' `upper' lag if !peer, lcolor(blue))"
        if "`compare'"!="" {
            local lines "`lines' (connected `b' lag if peer, sort mcolor(maroon) lcolor(maroon) msymbol(Th) msize(small))"
            if "`noci'"=="" local bands "`bands' (rcap `lower' `upper' lag if peer, lcolor(maroon))"
            local show on
            local leg `"legend(order(1 "Current" 2 "`compare'"))"'
        }
        twoway `lines' `bands', by(block, note("") legend(`show')) ///
            `leg' yline(0, lcolor(gs10)) xtitle("Observations back from origin") ytitle("`kind'") `options'
        restore
    }
    return local hf "`names'"
    return scalar level=`level'
    return matrix table=`T'
    if "`compare'"!="" return matrix comparison=`P'
end

program define _bmd_selection, rclass
    version 11.0
    syntax [, TOP(integer 20) PATH LAGStage GRAPH *]
    if !inrange(`top',1,20) {
        di as error "top() must be between 1 and 20"
        exit 198
    }
    if "`graph'"=="" & `"`options'"'!="" exit 198
    if "`path'"!="" & "`lagstage'"!="" exit 198
    tempname S D O A B
    di as txt "Search   `e(search)'   MA   `e(masearch)'   Criterion   `e(ic)'   N = " as res e(N)
    di as txt "Requested " as res e(N_requested) as txt "   Fitted " as res e(N_models) ///
        as txt "   Skipped " as res e(N_skipped)
    di as txt "Pre-screened " as res e(N_precluded) as txt "   Infeasible " as res e(N_infeasible) ///
        as txt "   Rank or variance " as res e(N_rank) as txt "   Nonlinear failures " as res e(N_failed)
    if e(N_ma_excluded)<. {
        di as txt "MA boundary exclusions " as res e(N_ma_excluded) as txt "   Positive-order retry " as res e(ma_retry)
    }
    if e(ma_retry)==1 di as txt "Counts and rankings refer to the second pass."
    if e(N_ma_rejected)>0 | e(N_ma_near)>0 {
        di as txt "Noninvertible optimizer steps rejected " as res e(N_ma_rejected) ///
            as txt "   Near-boundary fitted candidates " as res e(N_ma_near)
    }
    if "`e(order_names)'"!="" {
        matrix `A'=e(maxorders)
        matrix `B'=e(usableorders)
        matrix `O'=e(orders)
        matrix `O'=(`A' \ `B' \ `O')
        matrix rownames `O'=requested feasible selected
        matrix list `O', noheader format(%10.0g)
    }
    local xlab "Rank of retained specification"
    local ylab "IC difference from best"
    if "`path'"!="" {
        if "`e(search)'"!="recursive" {
            di as error "path requires a recursive search"
            exit 198
        }
        matrix `S'=e(path)
        local xlab "Accepted step"
        local ylab "Information criterion"
        di as txt "Accepted steps before any sequential MA search"
    }
    else {
        if "`lagstage'"!="" {
            if "`e(masearch)'"!="sequential" {
                di as error "lagstage requires sequential MA selection"
                exit 198
            }
            matrix `S'=e(lagtable)
            di as txt "First stage with MA(0)"
        }
        else {
            matrix `S'=e(selection_table)
            if "`e(masearch)'"=="sequential" di as txt "Final MA stage at selected lag orders. Specify lagstage for the first stage."
        }
        local take=min(rowsof(`S'),`top')
        local k=colsof(`S')
        matrix `S'=`S'[1..`take',1..`k']
        matrix `D'=`S'[1..`take',`k'] - J(`take',1,`S'[1,`k'])
        matrix colnames `D'=deltaIC
        matrix `S'=(`S',`D')
        di as txt "Best visited candidates in this stage (up to 20 retained)"
    }
    matrix list `S', noheader format(%11.6g)
    if "`graph'"!="" {
        preserve
        quietly drop _all
        quietly set obs `=rowsof(`S')'
        quietly generate double score=`S'[_n,colsof(`S')]
        quietly generate long step=_n
        twoway connected score step, xtitle("`xlab'") ytitle("`ylab'") `options'
        restore
    }
    return scalar N_ma_excluded=e(N_ma_excluded)
    return scalar ma_retry=e(ma_retry)
    return scalar N_ma_rejected=e(N_ma_rejected)
    return scalar N_ma_near=e(N_ma_near)
    return scalar N_models=e(N_models)
    return scalar N_skipped=e(N_skipped)
    return matrix table=`S'
    if "`e(order_names)'"!="" return matrix orders=`O'
end

program define _bmd_diagnostics, rclass
    version 11.0
    syntax [, ROOTS GRAPH *]
    if "`graph'"=="" & `"`options'"'!="" exit 198
    di as txt "Final solver    `e(solver)'    Covariance    `e(vce)'    Rank " as res e(rank) ///
        as txt "    Converged " as res e(converged)
    if "`e(vce)'"=="hac" di as txt "Newey-West lag " as res e(hac_lag)
    if e(N_starts)>0 {
        di as txt "Usable starts " as res e(N_valid) "/" e(N_starts) as txt "   Chosen start " ///
            as res e(start) as txt "   Iterations " as res e(iterations)
    }
    di as txt "Normalized gradient    " as res %12.5g e(gradient)
    if e(gradient)>1e-4 & e(gradient)<. di as error "Large normalized gradient. Inspect identification and possible boundary solutions."
    if inlist("`e(rmtype)'","expalmon","beta") & e(shape_warning)<. {
        tempname W S Shape
        matrix `W'=e(shapeweights)
        matrix `S'=e(shapeparams)
        local names "`e(hf)'"
        matrix `Shape'=J(rowsof(`W'),4,.)
        matrix colnames `Shape'=scale min_share max_share warning
        matrix rownames `Shape'=`names'
        forvalues i=1/`=rowsof(`W')' {
            if missing(`S'[`i',1]) continue
            local little 1
            local big 0
            forvalues j=1/`=colsof(`W')' {
                if missing(`W'[`i',`j']) continue
                local little=min(`little',`W'[`i',`j'])
                local big=max(`big',`W'[`i',`j'])
            }
            matrix `Shape'[`i',1]=`S'[`i',1]
            matrix `Shape'[`i',2]=`little'
            matrix `Shape'[`i',3]=`big'
            matrix `Shape'[`i',4]=(abs(`S'[`i',1])<1e-8 | `little'<1e-14 | `big'>.999)
        }
        matrix list `Shape', noheader format(%12.5g)
        if e(shape_warning)==1 di as error "Concentrated or weakly identified normalized weights."
    }
    if e(N_ma_excluded)<. {
        di as txt "MA candidates excluded before ranking " as res e(N_ma_excluded) ///
            as txt "   Noninvertible optimizer steps " as res e(N_ma_rejected)
    }
    if e(ma_retry)==1 di as txt "Positive-order retry used. Counts refer to the second pass."
    di as txt "Horizon " as res e(horizon) as txt "   MA order " as res e(ma)
    if e(ma)>0 {
        tempname R
        tempname coefs
        matrix `coefs'=e(macoef)
        matrix list `coefs', noheader format(%15.10g)
        di as txt "Minimum Schur margin " as res %15.8g e(ma_margin) ///
            as txt "    Minimum root modulus " as res %17.11g e(ma_minroot)
        di as txt "Invertibility check passed for powers " as res e(horizon) as txt " through " as res e(horizon)+e(ma)-1
        if e(near_boundary) di as error "Near the invertibility boundary. Check sensitivity to MA order and initialization."
        if "`roots'`graph'"!="" {
            _bumidas_engine rootstable `R'
            di as txt "Polynomial roots followed by their inverses. A missing root with inverse zero is at infinity."
            matrix list `R', noheader format(%13.8g)
        }
        if "`graph'"!="" {
            preserve
            quietly drop _all
            quietly svmat double `R', names(col)
            twoway (scatter invimag invreal, mcolor(navy)) ///
                (function y=sqrt(max(0,1-x^2)), range(-1 1) lcolor(gs8)) ///
                (function y=-sqrt(max(0,1-x^2)), range(-1 1) lcolor(gs8)), ///
                aspectratio(1) xscale(range(-1.05 1.05)) yscale(range(-1.05 1.05)) ///
                xlabel(-1(.5)1) ylabel(-1(.5)1) xtitle("Real part") ytitle("Imaginary part") ///
                title("Inverse MA roots") legend(off) `options'
            restore
        }
    }
    else di as txt "MA(0) has no finite MA roots."
    return scalar N_ma_excluded=e(N_ma_excluded)
    return scalar ma_retry=e(ma_retry)
    return scalar N_ma_rejected=e(N_ma_rejected)
    return scalar N_ma_near=e(N_ma_near)
    return scalar gradient=e(gradient)
    return scalar rank=e(rank)
    return scalar ma=e(ma)
    return scalar margin=e(ma_margin)
    return scalar minroot=e(ma_minroot)
    return scalar near_boundary=e(near_boundary)
    return scalar shape_warning=e(shape_warning)
    if inlist("`e(rmtype)'","expalmon","beta") & e(shape_warning)<. return matrix shape=`Shape'
    if e(ma)>0 & "`roots'`graph'"!="" return matrix roots=`R'
end

program define _bmd_accuracy, rclass sortpreserve
    version 11.0
    syntax [if] [in] [, BENCHmark(varname numeric) INSAMPLE GRAPH *]
    if "`graph'"=="" & `"`options'"'!="" exit 198
    marksample use, novarlist
    local t "`e(timevar)'"
    local y "`e(depvar)'"
    confirm numeric variable `t' `y'
    tempvar fitted error squared absolute diff common
    tempname A
    quietly count if `use'
    local requested=r(N)
    if "`insample'"=="" {
        local start=e(last)+e(horizon)*e(tdelta)
        quietly replace `use'=0 if `t'<`start' | missing(`t')
        di as text "Out of sample    First eligible target " as result %15.0g `start'
    }
    else {
        quietly count if e(sample)
        if r(N)!=e(N) {
            di as error "Original e(sample) required for insample. Restore the sample or refit."
            exit 459
        }
        quietly replace `use'=0 if !e(sample)
        di as text "In-sample accuracy"
    }
    quietly count if `use'
    local eligible=r(N)
    if !`eligible' {
        di as error "No eligible target dates. Check the estimation cutoff and horizon."
        exit 2000
    }
    quietly predict double `fitted', xb
    quietly generate byte `common'=`use' & !missing(`y',`fitted')
    if "`benchmark'"!="" quietly replace `common'=0 if missing(`benchmark')
    quietly count if `common'
    local n=r(N)
    if !`n' {
        di as error "No complete forecast and outcome pairs on the requested dates"
        exit 2000
    }
    quietly summarize `t' if `common', meanonly
    local first=r(min)
    local last=r(max)
    local nr=1+("`benchmark'"!="")
    matrix `A'=J(`nr',7,.)
    matrix colnames `A'=N ME MSFE RMSFE MAE relMSFE R2_oos
    local rows model
    if `nr'==2 local rows model benchmark
    matrix rownames `A'=`rows'
    local i 0
    foreach f in `fitted' `benchmark' {
        local ++i
        quietly generate double `error'=`y'-`f' if `common'
        quietly generate double `squared'=`error'^2
        quietly generate double `absolute'=abs(`error')
        quietly summarize `error', meanonly
        matrix `A'[`i',1]=r(N)
        matrix `A'[`i',2]=r(mean)
        quietly summarize `squared', meanonly
        if r(N)!=`n' | missing(r(mean)) {
            di as error "Nonfinite squared errors. Check the scale of the outcome and forecasts."
            exit 459
        }
        matrix `A'[`i',3]=r(mean)
        matrix `A'[`i',4]=sqrt(`A'[`i',3])
        quietly summarize `absolute', meanonly
        matrix `A'[`i',5]=r(mean)
        drop `error' `squared' `absolute'
    }
    if `nr'==2 {
        di as text "Benchmark    `benchmark'"
        if `A'[2,3]>0 {
            matrix `A'[1,6]=`A'[1,3]/`A'[2,3]
            matrix `A'[2,6]=1
            if "`insample'"=="" {
                matrix `A'[1,7]=1-`A'[1,6]
                matrix `A'[2,7]=0
            }
        }
        else di as text "Benchmark MSFE is zero. Relative measures are undefined."
    }
    di as txt "Requested " as res `requested' as txt "   Eligible " as res `eligible' ///
        as txt "   Matched " as res `n' as txt "   Missing on eligible dates " as res `eligible'-`n'
    matrix list `A', noheader format(%12.6g)
    if "`graph'"!="" {
        sort `t'
        if `nr'==2 {
            quietly generate double `diff'=sum(cond(`common',(`y'-`benchmark')^2-(`y'-`fitted')^2,0))
            twoway line `diff' `t' if `common', yline(0, lcolor(gs10)) ///
                ytitle("Cumulative squared error gain") xtitle("Target date") `options'
        }
        else {
            twoway (line `y' `t' if `common') (line `fitted' `t' if `common'), ///
                legend(order(1 "Actual" 2 "Prediction")) xtitle("Target date") `options'
        }
    }
    return scalar N=`n'
    return scalar N_requested=`requested'
    return scalar N_eligible=`eligible'
    return scalar N_excluded=`requested'-`eligible'
    return scalar N_missing=`eligible'-`n'
    return scalar first=`first'
    return scalar last=`last'
    return scalar me=`A'[1,2]
    return scalar msfe=`A'[1,3]
    return scalar rmsfe=`A'[1,4]
    return scalar mae=`A'[1,5]
    return scalar relative=`A'[1,6]
    return scalar r2_oos=`A'[1,7]
    return matrix table=`A'
end
