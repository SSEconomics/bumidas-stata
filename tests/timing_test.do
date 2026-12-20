// Rebuild both price histories after changing unreleased values.
// Include a week straddling a month and a duplicate year-end Stata week.
version 11.0
clear
input int yr byte mo byte dy double price
2024 12 23 1
2024 12 30 2
2025  5 19 3
2025  5 26 4
2025  6  2 5
2025  6 30 6
end
gen long date=mdy(mo,dy,yr)
format date %td
gen long week=wofd(date)
format week %tw
assert week[1]==week[2]
assert mofd(dofw(week[5]))==tm(2025m5)
capture noisily mfcollapse price, date(week) frequency(monthly) lags(1)
assert _rc==459
preserve
// For an illustrative one-day reporting lag the June 30 quote arrives July 1.
replace date=date+1
mfcollapse price, date(date) frequency(monthly) lags(1)
assert _N==4 & date[4]==tm(2025m7)
assert price_ld0[3]==5 & price_ld0[4]==6 & price_ld1[4]==5
restore
mfcollapse price, date(date) frequency(monthly) lags(1)
assert _N==3 & date[2]==tm(2025m5) & date[3]==tm(2025m6)
assert price_ld0==2*_n & price_ld1==2*_n-1 & price_nhf==2
assert price_ave==2*_n-.5

local T=tm(2025m5)
local cut=dofm(`T'+1)-1
local start=mdy(1,1,2000)
local stop=mdy(6,30,2026)
tempfile oil ref
forvalues change=0/1 {
    clear
    set seed 192604
    quietly set obs `=`stop'-`start'+1'
    gen long date=`start'+_n-1
    format date %td
    quietly drop if inlist(dow(date),0,6)
    gen double oil=rnormal()+`change'*40*(date>`cut')
    mfcollapse oil, date(date) frequency(monthly) periods(2)
    save `oil', replace

    clear
    quietly set obs `=floor((`stop'-mdy(1,3,2000))/7)+1'
    gen long date=mdy(1,3,2000)+7*(_n-1)
    format date %td
    assert dow(date)==1
    gen double gas=rnormal()+`change'*50*(date>`cut')
    quietly summarize gas if date==mdy(5,26,2025), meanonly
    scalar lastgas=r(mean)
    quietly summarize gas if date==mdy(6,2,2025), meanonly
    scalar nextgas=r(mean)
    mfcollapse gas, date(date) frequency(monthly) periods(2)
    assert r(terms)==9
    assert gas_ld0==scalar(lastgas) & gas_nhf==4 if date==`T'
    assert gas_ld4==scalar(nextgas) & gas_nhf==5 if date==`T'+1
    merge 1:1 date using `oil', assert(match) nogenerate
    tsset date
    assert date==tm(2000m1)+_n-1
    gen double ip=rnormal()
    gen double u=rnormal()
    gen double y=u
    replace y=u+.25*L.u+.4*L.oil_ld0+.35*L.gas_ld1+.15*L2.ip if _n>2
    // At T only the monthly values through T-1 are released.
    replace ip=ip+`change'*35 if date>=`T'
    replace y=y+`change'*25 if date>=`T'
    gen double ip_known=L.ip
    gen double y_known=L.y
    if !`change' {
        preserve
        keep date oil_ld0 gas_ld0
        rename oil_ld0 oldoil
        rename gas_ld0 oldgas
        save `ref'
        restore
    }
    else {
        merge 1:1 date using `ref', assert(match) nogenerate
        tsset date
        assert oil_ld0==oldoil & gas_ld0==oldgas if date<=`T'
        assert oil_ld0!=oldoil & gas_ld0!=oldgas if date>`T'
    }
    foreach h in 1 3 12 {
        // Model 1 uses release-aligned LF inputs. Model 2 also filters MA
        // innovations, so explicitly mask every unreleased outcome.
        forvalues j=1/2 {
            preserve
            local rhs "hf(oil_ld=2 gas_ld=4) lf(y_known=2 ip_known=1)"
            if `j'==2 {
                replace y=. if date>=`T'
                local rhs "hf(oil_ld=1p/2p gas_ld=1p/2p) common lf(y_known=1 ip_known=1) ma(0/1)"
            }
            quietly bumidas y if date<=`T'-1, `rhs' horizon(`h') vce(hac nwest `h')
            assert e(last)==`T'-1
            if `j'==2 assert e(N_requested)==3
            quietly predict double pred if date==`T'+`h'
            quietly summarize pred, meanonly
            scalar value=r(mean)
            assert r(N)==1 & scalar(value)<.
            if !`change' scalar base`h'_`j'=scalar(value)
            else assert abs(scalar(value)-scalar(base`h'_`j'))<1e-9
            restore
        }
    }
}
di as result "Calendar boundaries and unreleased-data perturbations passed."
