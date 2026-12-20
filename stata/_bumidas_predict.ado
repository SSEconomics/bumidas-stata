*! version 1.0.0 19dec2026
program define _bumidas_predict, sortpreserve
    version 11.0
    syntax newvarname [if] [in] [, XB Residuals STRUCTural CONTRibution(string)]
    if ("`xb'"!="")+("`residuals'"!="")+("`structural'"!="")+("`contribution'"!="")>1 {
        di as error "choose one of xb, residuals, structural, or contribution()"
        exit 198
    }
    marksample use, novarlist
    tempvar out
    quietly generate double `out' = .
    local label "Direct prediction, `e(depvar)'"
    if "`residuals'"!="" local label "Innovation, `e(depvar)'"
    if "`structural'"!="" local label "Prediction excluding MA, `e(depvar)'"
    if "`contribution'"!="" {
        local contribution=itrim(trim("`contribution'"))
        local label "Contribution of `contribution', `e(depvar)'"
        local part contribution(`contribution')
    }
    _bumidas_engine predict `out', `residuals' `structural' `part'
    quietly generate `typlist' `varlist' = `out' if `use'
    label variable `varlist' "`label'"
end
