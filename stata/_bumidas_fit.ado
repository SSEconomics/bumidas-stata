*! version 1.0.0 19dec2026
program define _bumidas_fit, eclass
    version 11.0
    gettoken who 0 : 0
    if replay() {
        if "`e(cmd)'"!="`who'" error 301
        syntax [, REGression Level(cilevel)]
        _bumidas_show, `regression' level(`level')
        exit
    }
    local call `"`who' `0'"'
    // Parse display options once and forward all model options intact.
    syntax varname(numeric) [if] [in] [, REGression Level(cilevel) *]
    _bumidas_engine `who' `varlist' `if' `in', `options'
    ereturn local cmdline `"`call'"'
    _bumidas_show, `regression' level(`level')
end

program define _bumidas_show
    version 11.0
    syntax [, REGression Level(cilevel)]
    di _n as txt "`e(title)'   " as res "`e(depvar)'" as txt "   N = " as res e(N)
    di as txt "Horizon = " as res e(horizon) as txt "   Lag selection = " ///
        as res "`e(search)'" as txt "   MA order = " as res e(ma) ///
        as txt " (`e(masearch)')"
    di as txt upper("`e(ic)'") " = " as res %12.5f e(icvalue) ///
        as txt "   Models fitted = " as res e(N_models)
    if e(N_skipped)>0 {
        di as txt "Specifications excluded = " as res e(N_skipped) as txt ///
            "   Nonlinear fit failures = " as res e(N_failed) ///
            as txt "   Use trace for details."
    }
    if e(N_ma_excluded)>0 & e(N_ma_excluded)<. {
        di as txt "MA specifications excluded before ranking (Schur margin below 1e-6)   " as res e(N_ma_excluded)
    }
    if e(ma_retry)==1 di as txt "Positive MA orders required a second pass using interior solutions."
    if "`e(rmtype)'"!="" di as txt "HF restriction = " as res "`e(rmtype)'"
    if "`e(vce)'"=="hac" di as text "Newey-West HAC covariance, lag " as result e(hac_lag)
    if "`e(vce)'"=="robust" di as text "Heteroskedasticity-robust covariance"
    local note = (e(horizon)>1)
    if "`e(vce)'"=="hac" & `note' local note = (e(hac_lag)==0)
    if `note' {
        di as txt "Note: Direct multistep forecast errors may be serially correlated."
        di as txt "Consider vce(hac nwest #) with a positive lag for inference."
    }
    if e(near_boundary)==1 di as error "Warning: MA close to invertibility boundary. See estat diagnostics."
    if e(gradient)>1e-4 & e(gradient)<. di as error "Warning: large normalized gradient. See estat diagnostics."
    if e(shape_warning)==1 {
        di as txt "Warning: concentrated or weakly identified weights. See estat diagnostics."
        di as txt "Compare a shorter window, method(almon), method(legendre) or method(step)."
    }
    if "`e(order_names)'"!="" {
        tempname O
        matrix `O' = e(orders)
        local i 0
        local types "`e(order_types)'"
        di _n as txt "Block" _col(40) "Terms"
        foreach nm in `e(order_names)' {
            local ++i
            local kind : word `i' of `types'
            di as txt "`kind'  `nm'" _col(39) as res %6.0f `O'[1,`i']
        }
    }
    if "`regression'"!="" ereturn display, level(`level')
end
