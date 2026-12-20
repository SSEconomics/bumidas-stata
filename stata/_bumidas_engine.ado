*! version 1.0.0 19dec2026
program define _bumidas_engine, eclass sortpreserve
    version 11.0
    // Leave the comma in local 0 for syntax when checkma has only options.
    gettoken who 0 : 0, parse(" ,")
    // Embedded Mata functions are private to this ado-file. Keep their
    // callers and the locals read or written through st_local() together.
    if "`who'"=="predict" {
        syntax varname(numeric) [, Residuals STRUCTural CONTRibution(string)]
        local out "`varlist'"
        quietly tsset
        local clock "`r(timevar)'"
        local delta = r(tdelta)
        if "`clock'"!="`e(timevar)'" | "`r(panelvar)'"!="" | `delta'!=e(tdelta) {
            di as error "restore the estimation time settings before prediction"
            exit 459
        }
        sort `clock'
        local cvars
        foreach cv in `e(controls)' {
            quietly fvrevar `cv'
            local cvars `cvars' `r(varlist)'
        }
        if e(ma)>0 & "`structural'"=="" & ("`contribution'"=="" | "`contribution'"=="ma") {
            if missing(e(first),e(last)) {
                di as error "Missing saved estimation calendar. Refit this MA model."
                exit 459
            }
        }
        mata: _bmd_predict()
        quietly replace `out' = . if missing(`clock')
        exit
    }
    if "`who'"=="weighttable" {
        syntax name(name=target) [, HF(string) NORMALized Level(cilevel)]
        mata: _bmd_wtable()
        exit
    }
    if "`who'"=="rootstable" {
        syntax name(name=target)
        mata: _bmd_rootstable()
        exit
    }
    if "`who'"=="checkma" {
        // Check the filter in its own namespace, without changing e().
        syntax , THETA(numlist) HORIZON(integer)
        if `horizon'<1 exit 198
        tempname admissible
        mata: st_numscalar(st_local("admissible"), _bmd_invertible(strtoreal(tokens(st_local("theta")))', _bmd_num("horizon")))
        if scalar(`admissible')==0 exit 459
        exit
    }
    if !inlist("`who'","bumidas","umidas","rmidas") {
        di as error "unknown BUMIDAS engine operation"
        exit 198
    }
    syntax varname(numeric) [if] [in] [, HF(string) LF(string) ///
        HFN(numlist >=1) PORDER(numlist integer max=1 >=1) COMMON MA(string) ///
        METHOD(string) DEGree(numlist integer max=1 >=0) STEPS(numlist integer max=1 >=1) ///
        CONTROLS(varlist numeric ts fv) HORIZON(integer 1) ///
        SEARCH(string) IC(string) noCONstant TRACE VCE(string)]
    local vce = lower(itrim(trim("`vce'")))
    if "`vce'"=="" local vce conventional
    local bandwidth 0
    if regexm("`vce'","^hac nwest [0-9]+$") {
        local bandwidth : word 3 of `vce'
        local bandwidth = real("`bandwidth'")
        local vce hac
    }
    else if !inlist("`vce'","conventional","robust") {
        di as error "specify vce(conventional), vce(robust), or vce(hac nwest #)"
        exit 198
    }
    local depvar "`varlist'"
    marksample touse
    foreach opt in search ic method ma {
        local `opt' = lower(trim("``opt''"))
    }
    if "`search'"=="" local search full
    if "`ic'"=="" local ic bic
    if !inlist("`ic'","bic","aic","hqic") | !inlist("`search'","full","recursive") {
        di as error "specify ic(bic|aic|hqic) and search(full|recursive)"
        exit 198
    }
    if "`porder'"=="" local porder 0
    if `horizon'<1 {
        di as error "horizon() and conventional orders must be positive"
        exit 198
    }
    if "`who'"=="bumidas" & `porder' {
        di as error "use hf() and lf() counts with bumidas"
        exit 198
    }
    if "`degree'"=="" local degree -1
    if "`steps'"=="" local steps -1
    if "`who'"=="rmidas" {
        if !inlist("`method'","almon","step","legendre","expalmon","beta") {
            di as error "specify method(almon|step|legendre|expalmon|beta)"
            exit 198
        }
        if "`hf'"=="" {
            di as error "rmidas requires hf()"
            exit 198
        }
        if inlist("`method'","almon","legendre") & `degree'==-1 {
            local degree = cond("`method'"=="almon",2,3)
        }
        if "`method'"=="step" & `steps'==-1 local steps 3
    }
    if ("`who'"!="rmidas" & "`method'"!="") | ///
        (`degree'!=-1 & !inlist("`method'","almon","legendre")) | ///
        (`steps'!=-1 & "`method'"!="step") | `degree'<-1 | `steps'<-1 | `steps'==0 {
        di as error "check method(), degree() and steps() for this command"
        exit 198
    }
    local addcons = ("`constant'"=="")
    if "`ma'"=="" local ma 0
    if regexm("`ma'","[0-9] +[0-9]") {
        di as error "ma() accepts an order or range, not a list of lag numbers"
        exit 198
    }
    local ma : subinstr local ma " " "", all
    // Parse only the parts supplied. Older regex engines report a range
    // error on regexs() for an optional group that did not participate.
    local joint = strpos("`ma'",",")>0
    if `joint' {
        if !regexm("`ma'","^[0-9]+/[0-9]+,joint$") {
            di as error "joint requires an MA range, for example ma(0/2, joint)"
            exit 198
        }
        local ma = substr("`ma'",1,strpos("`ma'",",")-1)
    }
    if !regexm("`ma'","^[0-9]+(/[0-9]+)?$") {
        di as error "specify ma(q), ma(lo/hi), or ma(lo/hi, joint)"
        exit 198
    }
    local slash = strpos("`ma'","/")
    if `slash' {
        local qlo = real(substr("`ma'",1,`slash'-1))
        local qhi = real(substr("`ma'",`slash'+1,.))
    }
    else {
        local qlo = real("`ma'")
        local qhi = `qlo'
    }
    if `qlo'>`qhi' | `qhi'>= . | (`joint' & `qlo'==`qhi') {
        di as error "ma() requires an ascending order range for joint selection"
        exit 198
    }
    capture quietly tsset
    if _rc {
        di as error "tsset the low-frequency time variable first"
        exit 459
    }
    local clock "`r(timevar)'"
    local delta = r(tdelta)
    if "`clock'"=="" | "`r(panelvar)'"!="" {
        di as error "use a single tsset time series"
        exit 459
    }
    sort `clock'
    markout `touse' `clock'
    // Expand controls once, retaining the exact same coding for predict.
    local cnames
    local cvars
    if "`controls'"!="" {
        quietly fvexpand `controls' if `touse'
        local expanded "`r(varlist)'"
        foreach cv of local expanded {
            quietly _ms_parse_parts `cv'
            if r(omit)!=1 {
                local cnames `cnames' `cv'
                quietly fvrevar `cv'
                local cvars `cvars' `r(varlist)'
            }
        }
        if "`cvars'"!="" markout `touse' `cvars'
    }
    quietly count if `touse'
    if !r(N) error 2000

    tempname B V ORD MAXO USABLE TERMS RATIO AVAIL W LFCOEF CTRL SW SP PATH MAOUT
    tempname MODEL CAL SHORT LAGTAB GN MINROOT GAP
    tempname RSS LL SCORE BCONS
    mata: _bmd_estimate()
    local k = colsof(`B')
    local df = `N'-`k'
    ereturn post `B' `V', depname(`depvar') obs(`N') dof(`df') esample(`touse')
    ereturn local estat_cmd "_bumidas_estat"
    ereturn local vce "`vce'"
    if "`vce'"!="conventional" {
        ereturn matrix V_modelbased = `MODEL'
        ereturn local vcetype "Robust"
    }
    if "`vce'"=="hac" {
        ereturn local vcetype "HAC"
        ereturn local kernel "bartlett"
        ereturn scalar hac_lag = `bandwidth'
    }
    ereturn scalar first = `CAL'[1,1]
    ereturn scalar last = `CAL'[rowsof(`CAL'),2]
    ereturn matrix calendar = `CAL'
    ereturn matrix selection_table = `SHORT'
    if "`masearch'"=="sequential" ereturn matrix lagtable = `LAGTAB'
    ereturn scalar N_ma_rejected = `invalidmoves'
    ereturn scalar N_ma_near = `nearfits'
    ereturn scalar N_ma_excluded = `nexcluded'
    ereturn scalar ma_retry = `retryma'
    ereturn scalar N_rank = `nrank'
    ereturn scalar N_infeasible = `ninsuff'
    ereturn scalar N_precluded = `npre'
    ereturn scalar N_starts = `nstarts'
    ereturn scalar N_valid = `nvalid'
    ereturn scalar start = `winner'
    ereturn scalar iterations = `nit'
    ereturn scalar gradient = scalar(`GN')
    ereturn local solver "`solver'"
    ereturn scalar ma_margin = scalar(`GAP')
    ereturn scalar ma_minroot = scalar(`MINROOT')
    ereturn scalar near_boundary = (e(ma_margin)<1e-4)
    ereturn scalar rank = `k'
    ereturn scalar rss = scalar(`RSS')
    ereturn scalar ll = scalar(`LL')
    ereturn scalar rmse = sqrt(e(rss)/`df')
    ereturn scalar horizon = `horizon'
    ereturn scalar icvalue = scalar(`SCORE')
    ereturn scalar ma = `q'
    ereturn scalar N_common = `N'
    ereturn scalar N_models = `fits'
    ereturn scalar N_skipped = `nskip'
    ereturn scalar N_failed = `nfail'
    ereturn scalar N_requested = `fits' + `nskip'
    ereturn scalar converged = 1
    ereturn scalar constant = scalar(`BCONS')
    ereturn scalar hascons = `addcons'
    ereturn scalar tdelta = `delta'
    ereturn scalar common = ("`common'"!="")
    if `porder'>0 ereturn scalar p = `porder'
    if `degree'>=0 ereturn scalar degree = `degree'
    if `steps'>0 ereturn scalar steps = `steps'
    if `blocks'>0 {
        ereturn matrix orders = `ORD'
        ereturn matrix maxorders = `MAXO'
        ereturn matrix usableorders = `USABLE'
    }
    if `nhf'>0 {
        ereturn matrix hfterms = `TERMS'
        ereturn matrix hfn = `RATIO'
        ereturn matrix hfavailable = `AVAIL'
        if `maxhf'>0 ereturn matrix weights = `W'
        if `has_shape' {
            ereturn matrix shapeweights = `SW'
            ereturn matrix shapeparams = `SP'
            ereturn scalar shape_warning = `warn'
        }
    }
    if `nlf'>0 ereturn matrix lfcoef = `LFCOEF'
    if "`cvars'"!="" ereturn matrix controlcoef = `CTRL'
    if `q'>0 ereturn matrix macoef = `MAOUT'
    if "`mode'"=="recursive" ereturn matrix path = `PATH'
    // predict needs the original outcome for residuals and the MA recursion.
    ereturn local depvar "`depvar'"
    ereturn local cmd "`who'"
    ereturn local predict "`who'_p"
    ereturn local timevar "`clock'"
    ereturn local order_names "`names'"
    ereturn local order_types "`types'"
    ereturn local hf "`hfnames'"
    ereturn local lf "`lfnames'"
    ereturn local hfspec "`hf'"
    ereturn local lfspec "`lf'"
    ereturn local controls "`cnames'"
    ereturn local ic "`ic'"
    ereturn local search "`mode'"
    ereturn local selection "`selection'"
    ereturn local masearch "`masearch'"
    ereturn local engine "`engine'"
    ereturn local rmtype "`method'"
    ereturn local weight "`method'"
    ereturn local rhs "`rhs'"
    ereturn local title "`title'"
end

version 11.0
mata:
mata set matastrict on

struct _bmd_data {
    string scalar who, method, ic, mode
    string rowvector names, ctrl, raw
    real scalar nh, nb, h, cons, degree, steps, shape, trace, joint
    real scalar qlo, qhi, penalty, fits, skipped, failed
    real rowvector ratio, avail, cap, start, grp, sizes, high
    real scalar nrank, ninsuff, npre, invalidmoves, nearfits
    real scalar excluded, retry
    real matrix levels, X, Z, path, shortlist, lagtable
    real colvector t, y, mask
}

struct _bmd_result {
    real scalar score, rss, ll, q, k, starts, valid, winner, nit, rejected
    real rowvector ord
    real colvector b
    real matrix V
}

struct _bmd_model {
    real matrix X, raw, lag
    real rowvector widths
    real colvector y
    string scalar method
    real scalar q, h, a
}

void _bmd_error(string scalar msg)
{
    errprintf("%s\n",msg)
    exit(198)
}

string scalar _bmd_s(real scalar i)
{
    return(strtrim(strofreal(i,"%21.0f")))
}

real scalar _bmd_num(string scalar name)
{
    return(strtoreal(st_local(name)))
}

void _bmd_set(string scalar name, real scalar n)
{
    st_local(name,_bmd_s(n))
}

string scalar _bmd_lname(real scalar h, string scalar name)
{
    if (h==1) return("L."+name)
    return("L"+_bmd_s(h)+"."+name)
}

// Positions in the actual time index. Row n+1 is a sentinel, never a lead.
real colvector _bmd_at(real colvector t, real scalar h)
{
    real scalar i, j, n
    real colvector ix
    n=rows(t)
    ix=J(n,1,n+1)
    j=1
    for (i=1; i<=n; i++) {
        if (t[i]>=.) continue
        while (j<i & t[j]<t[i]-h) j++
        if (t[j]==t[i]-h) ix[i]=j
    }
    return(ix)
}

real colvector _bmd_clock()
{
    real colvector t
    t=st_data(.,st_local("clock"))
    if (rows(t)==0) _error(2000)
    t=(t:-t[1]):/_bmd_num("delta")
    if (any((abs(t-round(t)):>1e-6) :& (t:<.))) {
        _bmd_error("time points do not follow the declared tsset delta")
    }
    return(round(t))
}

real matrix _bmd_controls(real scalar cons)
{
    real matrix Z
    Z=J(st_nobs(),0,.)
    if (st_local("cvars")!="") Z=st_data(.,tokens(st_local("cvars")))
    if (cons) Z=(Z,J(st_nobs(),1,1))
    return(Z)
}

// Use counts observed in the marked training window. Edge periods can be
// incomplete. If counts were discarded, only a full-sample mean remains.
real scalar _bmd_ratio(string scalar v, real colvector use)
{
    real scalar m
    real colvector z
    string scalar cnt
    cnt=st_global(v+"[mfcollapse_count]")
    if (cnt!="") {
        if (_st_varindex(cnt)<.) {
            z=st_data(.,cnt)
            z=select(z,use :& (z:<.) :& (z:>0))
            if (rows(z)>2) return(mean(z[2::(rows(z)-1)]))
            if (rows(z)) return(mean(z))
        }
    }
    m=strtoreal(st_global(v+"[mfcollapse_hfmean]"))
    if (m>=.) m=strtoreal(st_global(v+"[mfcollapse_hfn]"))
    if (sum(use)<rows(use)) return(.)
    return(m)
}

real scalar _bmd_available(string scalar stub)
{
    real scalar j, k
    string scalar v
    for (j=0; j<=st_nvar(); j++) {
        v=stub+_bmd_s(j)
        k=_st_varindex(v)
        if (k>=.) break
        if (!st_isnumvar(k)) _bmd_error(v+" must be numeric")
    }
    if (j==0) _bmd_error("expected "+stub+"0 as the latest observation in hf()")
    return(j)
}

real scalar _bmd_p(string scalar s)
{
    return(substr(s,strlen(s),1)=="p")
}

real scalar _bmd_count(string scalar s)
{
    real scalar value
    if (!regexm(s,"^[0-9]+p?$")) _bmd_error("invalid order "+s)
    value=strtoreal(subinstr(s,"p",""))
    if (value>=.) _bmd_error("invalid order "+s)
    return(value)
}

// Each row of levels is in terms. A shared index links period ranges only.
void _bmd_spec(struct _bmd_data scalar d)
{
    real scalar i, j, nh, nb, eq, slash, p, common, link, bare, n, a, b, m
    real scalar minp, maxp, shared, conv, shift, k
    string rowvector hf, lf, sp, names
    string scalar v, expr, left, right
    real rowvector supplied, lo, hi, per, dim, values
    hf=tokens(st_local("hf"))
    lf=tokens(st_local("lf"))
    nh=cols(hf)
    p=_bmd_num("porder")
    common=(st_local("common")!="")
    bare=(nh>0 & strpos(st_local("hf"),"=")==0)
    conv=(d.who!="bumidas" & bare)
    if (p & !conv) _bmd_error("porder() requires bare HF stubs in umidas or rmidas")
    if (conv) {
        if (!p) p=1
        if (!cols(lf)) lf=st_local("depvar")+"="+_bmd_s(p)
        _bmd_set("porder",p)
    }
    sp=(hf,lf)
    nb=cols(sp)
    if (!nb & cols(d.ctrl)==0 & !d.qhi) _bmd_error("supply hf(), lf(), controls() or ma()")
    d.nb=nb
    d.nh=nh
    supplied=strtoreal(tokens(st_local("hfn")))
    if (cols(supplied)>0 & (!nh | (cols(supplied)!=1 & cols(supplied)!=nh))) {
        _bmd_error("hfn() takes a single ratio or one per HF block")
    }
    d.avail=d.ratio=J(1,nh,.)
    names=J(1,nb,"")
    lo=hi=per=J(1,nb,0)
    minp=0
    maxp=.
    link=0
    for (i=1;i<=nb;i++) {
        eq=strpos(sp[i],"=")
        if (eq) {
            v=substr(sp[i],1,eq-1)
            expr=strlower(substr(sp[i],eq+1,.))
        }
        else {
            v=sp[i]
            expr="1"
        }
        if (!strlen(v) | !strlen(expr)) _bmd_error("use name=count with no spaces around =")
        for (j=1;j<i;j++) {
            if ((j<=nh)==(i<=nh) & names[j]==v) _bmd_error("duplicate block "+v)
        }
        names[i]=v
        m=.
        if (i<=nh) {
            d.avail[i]=_bmd_available(v)
            if (cols(supplied)) m=supplied[min((i,cols(supplied)))]
            else m=_bmd_ratio(v+"0",d.mask)
            if ((strpos(expr,"p") | conv) & (m<1 | m>=.)) {
                _bmd_error("supply hfn() or keep mfcollapse counts for "+v)
            }
            d.ratio[i]=m
            if (conv) {
                if (ceil(m)<2) _bmd_error("conventional orders require n >= 2")
                expr=_bmd_s(p*(ceil(m)-1))
            }
            else if (!eq & d.who!="bumidas") {
                _bmd_error("use explicit counts for all HF blocks or supply only bare stubs")
            }
        }
        else {
            k=_st_varindex(v)
            if (k>=.) _bmd_error("unknown LF variable "+v)
            if (!st_isnumvar(k)) _bmd_error(v+" must be numeric")
            if (strpos(expr,"p")) _bmd_error("period suffix p is for hf() only")
        }
        slash=strpos(expr,"/")
        left=right=expr
        if (slash) {
            left=substr(expr,1,slash-1)
            right=substr(expr,slash+1,.)
        }
        a=_bmd_count(left)
        b=_bmd_count(right)
        if (_bmd_p(left) & !_bmd_p(right)) _bmd_error("end a period range with #p")
        if (_bmd_p(left)) {
            per[i]=1
            if (a<b & common) {
                link++
                minp=max((a,minp))
                maxp=min((b,maxp))
            }
        }
        else if (_bmd_p(right)) b=round(b*m)
        if (a>b | b>=. | b>2147483647) _bmd_error("reversed or invalid range in "+sp[i])
        lo[i]=a
        hi[i]=b
    }
    if (common & (link<2 | minp>maxp)) {
        _bmd_error("common requires overlapping period ranges for two or more HF blocks")
    }
    d.names=names
    d.grp=J(1,nb,0)
    dim=J(1,0,.)
    shared=0
    d.levels=J(nb,1,.)
    d.cap=J(1,nb,0)
    for (i=1;i<=nb;i++) {
        a=lo[i]
        b=hi[i]
        if (common & per[i] & a<b) {
            a=minp
            b=maxp
            if (shared==0) {
                dim=(dim,b-a+1)
                shared=cols(dim)
            }
            d.grp[i]=shared
        }
        else {
            dim=(dim,b-a+1)
            d.grp[i]=cols(dim)
        }
        n=b-a+1
        if (n>1000000) _bmd_error("narrow the order range for "+names[i])
        values=(a..b)
        if (per[i]) values=round(values:*d.ratio[i])
        shift=n-cols(d.levels)
        if (shift>0) d.levels=(d.levels,J(nb,shift,.))
        d.levels[i,1..n]=values
        d.cap[i]=values[n]
    }
    d.sizes=dim
    if (d.qhi-d.qlo>1000000) _bmd_error("narrow the MA range")
    if (d.mode=="full" & sum(ln(dim))>ln(2^52)) _bmd_error("narrow the grid or use search(recursive)")
    if (sum(dim:>1)==0) d.mode="fixed"
    st_local("names",invtokens(names))
    st_local("types",invtokens((J(1,nh,"HF"),J(1,nb-nh,"LF"))))
    if (nh) st_local("hfnames",invtokens(names[1..nh]))
    if (nb>nh) st_local("lfnames",invtokens(names[(nh+1)..nb]))
    _bmd_set("nhf",nh)
    _bmd_set("blocks",nb)
}

// Build lagged raw columns once. Forecasting calls this with selected widths.
void _bmd_columns(struct _bmd_data scalar d, real rowvector widths)
{
    real scalar i, j, r, k
    real colvector at, z
    string scalar v
    d.X=J(rows(d.t),sum(widths),.)
    d.raw=J(1,sum(widths),"")
    d.start=J(1,d.nb,.)
    at=_bmd_at(d.t,d.h)
    r=0
    for (i=1;i<=d.nb;i++) {
        d.start[i]=r+1
        for (j=1;j<=widths[i];j++) {
            r++
            v=d.names[i]
            if (i<=d.nh) v=v+_bmd_s(j-1)
            k=st_varindex(v)
            z=(st_data(.,k)\.)
            if (i<=d.nh) {
                d.X[,r]=z[at]
                d.raw[r]=_bmd_lname(d.h,v)
            }
            else {
                d.X[,r]=z[_bmd_at(d.t,d.h+j-1)]
                d.raw[r]=_bmd_lname(d.h+j-1,v)
            }
        }
    }
}

real scalar _bmd_width(struct _bmd_data scalar d, real scalar i, real scalar n)
{
    if (!n | i>d.nh | d.method=="") return(n)
    if (d.shape) return(3)
    if (d.method=="step") return(d.steps)
    return(d.degree+1)
}

real scalar _bmd_k(struct _bmd_data scalar d, real rowvector o, real scalar q)
{
    real scalar i, k
    k=cols(d.Z)+q
    for (i=1;i<=d.nb;i++) k=k+_bmd_width(d,i,o[i])
    return(k)
}

real rowvector _bmd_ord(struct _bmd_data scalar d, real rowvector pos)
{
    real scalar i
    real rowvector o
    o=J(1,d.nb,.)
    for (i=1;i<=d.nb;i++) o[i]=d.levels[i,pos[d.grp[i]]]
    return(o)
}

real rowvector _bmd_idx(struct _bmd_data scalar d, real rowvector o)
{
    real scalar i
    real rowvector ix
    ix=J(1,0,.)
    for (i=1;i<=d.nb;i++) {
        if (o[i]) ix=(ix,d.start[i]..(d.start[i]+o[i]-1))
    }
    return(ix)
}

real colvector _bmd_complete(struct _bmd_data scalar d, real rowvector o)
{
    real rowvector ix
    ix=_bmd_idx(d,o)
    if (!cols(ix)) return(d.mask)
    return(d.mask :& (rowmissing(d.X[,ix]):==0))
}

real scalar _bmd_grid(real rowvector sizes)
{
    real scalar i, n
    n=1
    for (i=1;i<=cols(sizes);i++) n=n*sizes[i]
    return(n)
}

real colvector _bmd_scale(real matrix A)
{
    real colvector z
    z=sqrt(colsum(A:^2))'
    return(z:+(z:==0))
}

// Remove unusable levels before constructing a common sample. A requested
// but unavailable long history must never empty the sample for shorter fits.
void _bmd_prepare(struct _bmd_data scalar d)
{
    real scalar i, j, g, r, ok, q, n, old, best, cut, room, qcount, totallevels
    real rowvector widths, pos, o, top, base
    real matrix R
    real colvector sc, check
    real scalar rk
    real colvector mask, trial
    n=sum(d.mask)
    q=0
    if (d.qlo==d.qhi | d.joint) q=d.qlo
    qcount=1
    if (d.joint) qcount=d.qhi-d.qlo+1
    widths=d.cap
    totallevels=sum(d.sizes)
    old=_bmd_grid(d.sizes)
    for (i=1;i<=d.nb;i++) {
        if (i<=d.nh) widths[i]=min((d.cap[i],d.avail[i]))
        if (i>d.nh | d.method=="") widths[i]=min((widths[i],n))
    }
    _bmd_columns(d,widths)
    for (g=1;g<=cols(d.sizes);g++) {
        r=0
        for (j=1;j<=d.sizes[g];j++) {
            ok=1
            for (i=1;i<=d.nb;i++) {
                if (d.grp[i]!=g) continue
                if (d.levels[i,j]>widths[i] |
                    d.levels[i,j]<_bmd_width(d,i,d.levels[i,j])) ok=0
            }
            if (ok) {
                r++
                for (i=1;i<=d.nb;i++) {
                    if (d.grp[i]==g) d.levels[i,r]=d.levels[i,j]
                }
            }
            else if (d.trace) printf("Excluded group %g level %g (width or restriction)\n",g,j)
        }
        if (!r) _bmd_error("no admissible width for block group "+_bmd_s(g)+
            ". Check available suffixes and the restriction dimension")
        d.sizes[g]=r
    }
    base=J(1,cols(d.sizes),1)
    // A candidate must have positive residual degrees of freedom even
    // on its own data with the other blocks at their smallest orders.
    for (g=1;g<=cols(d.sizes);g++) {
        pos=base
        for (j=d.sizes[g];j>=1;j--) {
            pos[g]=j
            o=_bmd_ord(d,pos)
            trial=_bmd_complete(d,o)
            ok=(sum(trial)>_bmd_k(d,o,q))
            if (ok & d.method=="" & d.sizes[g]>1 & sum(o)>0) {
                // Rank failure in an unrestricted prefix persists in supersets.
                R=select((d.X[,_bmd_idx(d,o)],d.Z),trial)
                sc=_bmd_scale(R)
                check=qrsolve(R:/sc',J(rows(R),1,1),rk)
                ok=(rk==cols(R))
            }
            if (ok) break
            if (d.trace) printf("Excluded group %g level %g (sample size or rank)\n",g,j)
        }
        if (!j) _bmd_error("insufficient usable observations for the minimum specification")
        d.sizes[g]=j
    }
    // If different missing-value patterns jointly destroy the minimum
    // model, relax the highest level recovering the most complete rows.
    while (1) {
        top=_bmd_ord(d,d.sizes)
        mask=_bmd_complete(d,top)
        room=sum(mask)-_bmd_k(d,_bmd_ord(d,base),q)
        if (room>0) break
        best=-1
        cut=0
        for (g=1;g<=cols(d.sizes);g++) {
            if (d.sizes[g]<2) continue
            pos=d.sizes
            pos[g]=pos[g]-1
            trial=_bmd_complete(d,_bmd_ord(d,pos))
            if (sum(trial)>best) {
                best=sum(trial)
                cut=g
            }
        }
        if (!cut) _bmd_error("no common estimation sample")
        d.sizes[cut]=d.sizes[cut]-1
        if (d.trace) printf("Excluded upper level of group %g (common sample)\n",cut)
    }
    d.high=top
    if (d.mode=="recursive") d.skipped=(totallevels-sum(d.sizes))*qcount
    else d.skipped=(old-_bmd_grid(d.sizes))*qcount
    st_store(.,st_local("touse"),mask)
    d.t=select(d.t,mask)
    d.y=select(d.y,mask)
    d.Z=select(d.Z,mask)
    d.X=select(d.X,mask)
    n=rows(d.y)
    d.penalty=ln(n)
    if (d.ic=="aic") d.penalty=2
    if (d.ic=="hqic") d.penalty=2*ln(ln(n))

}

real matrix _bmd_basis(string scalar method, real scalar n, real scalar k)
{
    real matrix A
    real colvector z
    real scalar j
    A=J(n,k,0)
    if (method=="step") {
        for (j=1;j<=k;j++) A[(floor((j-1)*n/k)+1)::floor(j*n/k),j]=J(floor(j*n/k)-floor((j-1)*n/k),1,1)
        return(A)
    }
    A[,1]=J(n,1,1)
    if (k==1) return(A)
    z=(1::n)
    if (method=="legendre") z=2:*(z:-1):/(n-1):-1
    A[,2]=z
    for (j=3;j<=k;j++) {
        if (method=="almon") A[,j]=A[,j-1]:*z
        else A[,j]=((2*j-3):*z:*A[,j-1]-(j-2):*A[,j-2]):/(j-1)
    }
    return(A)
}

// Normalized shape and both analytical derivatives. Center before exp().
real matrix _bmd_shape(string scalar method, real scalar n, real colvector c)
{
    real colvector z, eta, w, a
    real matrix L
    z=(1::n)
    if (method=="expalmon") {
        L=(z,z:^2)
        eta=L*c
    }
    else {
        if (max(c)>700) return(J(n,3,.))
        z=z:/(n+1)
        L=(ln(z),ln(1:-z))
        a=exp(c)
        eta=L*(a:-1)
        L=L:*a'
    }
    if (hasmissing(eta)) return(J(n,3,.))
    w=exp(eta:-max(eta))
    w=w:/sum(w)
    return((w,w:*(L:-(w'*L))))
}

// Invertibility of 1 + theta_1 L^h + ... + theta_q L^(h+q-1).
// Schur step-down checks the intervening zero coefficients as well.
real scalar _bmd_invertible(real colvector theta, real scalar h)
{
    real colvector x, z
    real scalar m, a
    if (hasmissing(theta)) return(0)
    if (rows(theta)==1) return(abs(theta[1])<1-1e-8)
    x=(J(h-1,1,0)\theta)
    for (m=rows(x);m>0;m--) {
        a=x[m]
        if (abs(a)>=1-1e-8) return(0)
        if (m>1) {
            z=x[1::(m-1)]
            x=(z-a*z[(m-1)::1]):/(1-a^2)
        }
    }
    return(1)
}

// Delayed MA polynomial. Zeros between the constant and lag h matter.
real scalar _bmd_margin(real colvector theta, real scalar h)
{
    real scalar j, a, smallest
    real colvector x, z
    if (!rows(theta)) return(.)
    if (rows(theta)==1) return(1-abs(theta[1]))
    x=(J(h-1,1,0)\theta)
    smallest=1
    for (j=rows(x);j>=1;j--) {
        a=x[j]
        smallest=min((smallest,1-abs(a)))
        if (smallest<=0) return(smallest)
        if (j>1) {
            z=x[1::(j-1)]
            x=(z-a*z[(j-1)::1]):/(1-a*a)
        }
    }
    return(smallest)
}

// Exclude boundary solutions before IC ranking in an order search.
// Fixed orders retain the strict filter check and a separate warning.
real scalar _bmd_interior(real colvector theta, real scalar h)
{
    real scalar gap
    gap=_bmd_margin(theta,h)
    return(gap>=1e-6 & gap<.)
}

// Build the regression with one loading per active nonlinear block.
// Parameters are loadings/basis terms, LF terms, controls, constant,
// shape pairs by active block, and finally q MA coefficients.
void _bmd_model_make(struct _bmd_data scalar d, real rowvector o, real scalar q,
    struct _bmd_model scalar m)
{
    real scalar i, j, k, n
    real matrix R
    n=rows(d.y)
    m.y=d.y
    m.method=d.method
    m.h=d.h
    m.q=q
    m.lag=J(n,q,.)
    for (j=1;j<=q;j++) m.lag[,j]=_bmd_at(d.t,d.h+j-1)
    m.X=m.raw=J(n,0,.)
    m.widths=J(1,0,.)
    for (i=1;i<=d.nb;i++) {
        if (!o[i]) continue
        R=d.X[,d.start[i]..(d.start[i]+o[i]-1)]
        if (i>d.nh | d.method=="") m.X=(m.X,R)
        else if (d.shape) {
            m.widths=(m.widths,o[i])
            m.raw=(m.raw,R)
            m.X=(m.X,rowsum(R):/o[i])
        }
        else {
            k=_bmd_width(d,i,o[i])
            m.X=(m.X,R*_bmd_basis(d.method,o[i],k))
        }
    }
    m.X=(m.X,d.Z)
    m.a=cols(m.widths)
}

// Conditional innovation vector and negative residual Jacobian. The
// recursion uses actual dates, with zeros for unobserved past innovations.
real scalar _bmd_eval(struct _bmd_model scalar m, real colvector b,
    real colvector u, real matrix H)
{
    real scalar i, j, r, s, w, p, n, k, l
    real matrix A, R
    real colvector theta
    n=rows(m.y)
    p=cols(m.X)
    k=rows(b)
    if (hasmissing(b)) return(.)
    if (m.q) {
        theta=b[(k-m.q+1)::k]
        if (!_bmd_invertible(theta,m.h)) return(.)
    }
    H=(m.X,J(n,k-p,0))
    s=0
    for (i=1;i<=m.a;i++) {
        r=p+2*i-1
        w=m.widths[i]
        R=m.raw[,(s+1)..(s+w)]
        A=_bmd_shape(m.method,w,b[r::(r+1)])
        if (hasmissing(A)) return(.)
        H[,i]=R*A[,1]
        H[,r..(r+1)]=b[i]*(R*A[,2..3])
        s=s+w
    }
    u=m.y
    if (p) u=m.y-H[,1..p]*b[1::p]
    if (m.q) {
        for (i=1;i<=n;i++) {
            for (j=1;j<=m.q;j++) {
                l=m.lag[i,j]
                if (l>n) continue
                u[i]=u[i]-theta[j]*u[l]
                H[i,]=H[i,]-theta[j]*H[l,]
                H[i,k-m.q+j]=H[i,k-m.q+j]+u[l]
            }
        }
    }
    if (hasmissing(u) | hasmissing(H)) return(.)
    return(quadcross(u,u))
}

// QR on normalized columns avoids squaring the condition number. The
// covariance uses the same Jacobian as the final conditional fit.
real scalar _bmd_finish(real matrix H, real scalar rss, struct _bmd_result scalar f)
{
    real matrix P
    real colvector sc, junk
    real scalar rk
    if (rss>=. | rss<=0 | rows(H)<=cols(H)) return(0)
    sc=_bmd_scale(H)
    junk=qrsolve(H:/sc',J(rows(H),1,1),rk)
    if (rk!=cols(H)) return(0)
    P=qrinv(H:/sc'):/sc
    f.V=quadcross(P',P')*(rss/(rows(H)-cols(H)))
    f.V=(f.V+f.V'):/2
    return(!hasmissing(f.V))
}

real scalar _bmd_nls(struct _bmd_model scalar m, struct _bmd_result scalar f,
    real scalar final, real scalar retry)
{
    real scalar i, j, k, p, n, s, w, rk, start, turns, step, conv, lambda
    real scalar best, ss, next, change, sign0, screened
    real colvector b, btry, u, un, scale, grad, move, bbest, init
    real matrix H, Hn, A, Hbest, augmented
    n=rows(m.y)
    p=cols(m.X)
    k=p+2*m.a+m.q
    best=.
    turns=3
    if (m.a) turns=5
    f.starts=turns
    f.valid=0
    screened=0
    for (start=1;start<=turns;start++) {
        b=J(k,1,0)
        sign0=0
        if (start>1) sign0=2*mod(start,2)-1
        A=m.X
        s=0
        for (i=1;i<=m.a;i++) {
            j=p+2*i-1
            w=m.widths[i]
            if (m.method=="expalmon") {
                b[j]=2*sign0/w
                if (start>=4) b[j+1]=-4*sign0/(w*w)
            }
            else {
                b[j]=sign0*0.5
                b[j+1]=-b[j]
                if (start>=4) b[j+1]=b[j]
            }
            H=_bmd_shape(m.method,w,b[j::(j+1)])
            A[,i]=m.raw[,(s+1)..(s+w)]*H[,1]
            s=s+w
        }
        if (p) {
            scale=_bmd_scale(A)
            init=qrsolve(A:/scale',m.y,rk):/scale
            if (rk!=p | hasmissing(init)) continue
            b[1::p]=init
        }
        if (m.q) b[k-m.q+1]=sign0*0.35
        ss=_bmd_eval(m,b,u,H)
        if (ss>=.) continue
        lambda=1e-3
        conv=0
        for (step=1;step<=200;step++) {
            scale=_bmd_scale(H)
            A=H:/scale'
            grad=quadcross(A,u)
            if (max(abs(grad))<=1e-9*max((sqrt(ss),1e-14))) {
                conv=1
                break
            }
            // Solve the damped problem on the scaled Jacobian directly.
            augmented=(A\sqrt(lambda)*I(k))
            move=qrsolve(augmented,(u\J(k,1,0)),rk):/scale
            if (rk!=k | hasmissing(move)) break
            btry=b+move
            next=_bmd_eval(m,btry,un,Hn)
            if (next>=. & m.q) {
                if (!hasmissing(btry)) {
                    if (!_bmd_invertible(btry[(k-m.q+1)::k],m.h)) f.rejected=f.rejected+1
                }
            }
            if (next<ss) {
                change=(ss-next)/max((ss,1e-30))
                b=btry
                u=un
                H=Hn
                ss=next
                lambda=max((lambda/3,1e-12))
                if (change<1e-12 & max(abs(move):/(1:+abs(b)))<1e-7) {
                    conv=1
                    break
                }
            }
            else {
                lambda=lambda*10
                if (lambda>1e14) {
                    if (max(abs(grad))<1e-6*sqrt(ss)) conv=1
                    break
                }
            }
        }
        if (!conv | ss>=. | ss<=0) continue
        scale=_bmd_scale(H)
        init=qrsolve(H:/scale',u,rk)
        if (rk!=k | hasmissing(init)) continue
        // Only a positive-order range with no eligible first-pass fit
        // may substitute an interior local solution for its RSS winner.
        if (retry & m.q) {
            if (!_bmd_interior(b[(k-m.q+1)::k],m.h)) {
                screened=1
                continue
            }
        }
        // Use assignment so Mata does not print each start's counter.
        f.valid=f.valid+1
        if (ss>=best) continue
        f.winner=start
        f.nit=step
        bbest=b
        best=ss
        Hbest=H
    }
    if (best>=.) {
        if (screened) return(-1)
        return(0)
    }
    f.b=bbest
    f.rss=best
    if (final) return(_bmd_finish(Hbest,best,f))
    return(1)
}

// Search visits and final refits use the same scaled QR solver.
// Codes 1 to 4 distinguish infeasibility, linear rank/variance problems,
// nonlinear failure and a converged fit excluded by the order screen.
real scalar _bmd_fit(struct _bmd_data scalar d, real rowvector o,
    real scalar q, real scalar final, struct _bmd_result scalar f)
{
    struct _bmd_model scalar m
    real scalar k, n, rk, ok
    real colvector sc, u
    f.rejected=0
    k=_bmd_k(d,o,q)
    n=rows(d.y)
    if (k==0 | k>=n) return(1)
    if (q & d.h+q-1>d.t[n]-d.t[1]) return(1)
    f.starts=f.valid=f.winner=f.nit=0
    _bmd_model_make(d,o,q,m)
    if (m.a | q) {
        ok=_bmd_nls(m,f,final,d.retry)
        if (ok<0) return(4)
        if (!ok) return(3)
        if (q & d.qlo!=d.qhi) {
            if (!_bmd_interior(f.b[(k-q+1)::k],d.h)) return(4)
        }
    }
    else {
        sc=_bmd_scale(m.X)
        f.b=qrsolve(m.X:/sc',m.y,rk):/sc
        if (rk!=k | hasmissing(f.b)) return(2)
        u=m.y-m.X*f.b
        f.rss=quadcross(u,u)
        if (f.rss<=0 | f.rss>=.) return(2)
        if (final) {
            if (!_bmd_finish(m.X,f.rss,f)) return(2)
        }
    }
    f.ord=o
    f.k=k
    f.q=q
    f.ll=-n/2*(ln(2*pi())+1+ln(f.rss/n))
    f.score=-2*f.ll+d.penalty*k
    return(0)
}

real scalar _bmd_better(struct _bmd_result scalar f, struct _bmd_result scalar best)
{
    real scalar i
    if (f.score>=.) return(0)
    if (best.score>=.) return(1)
    if (abs(f.score-best.score)>1e-9) return(f.score<best.score)
    if (f.k!=best.k) return(f.k<best.k)
    for (i=1;i<=cols(f.ord);i++) {
        if (f.ord[i]!=best.ord[i]) return(f.ord[i]<best.ord[i])
    }
    return(f.q<best.q)
}

// Retain at most 20 distinct visited specifications per stage. Keep
// the IC tie rule used by _bmd_better. Search itself never reads this list.
void _bmd_add(struct _bmd_data scalar d, struct _bmd_result scalar f)
{
    real scalar i, j, k, a
    real rowvector w
    w=(f.ord,f.q,f.k,f.score)
    k=cols(w)
    a=rows(d.shortlist)
    if (a==20) {
        if (w[k]>d.shortlist[20,k]+1e-9) return
    }
    for (i=1;i<=a;i++) {
        if (abs(w[k]-d.shortlist[i,k])<=1e-9) {
            if (w[k-1]<d.shortlist[i,k-1]) break
            if (w[k-1]>d.shortlist[i,k-1]) continue
            for (j=1;j<=k-2;j++) {
                if (w[j]!=d.shortlist[i,j]) break
            }
            if (j>k-2) return
            if (w[j]<d.shortlist[i,j]) break
        }
        else if (w[k]<d.shortlist[i,k]) break
    }
    if (i>20) return
    if (a<20) d.shortlist=(d.shortlist\w)
    for (j=min((a+1,20));j>i;j--) d.shortlist[j,]=d.shortlist[j-1,]
    d.shortlist[i,]=w
}

void _bmd_visit(struct _bmd_data scalar d, real rowvector o, real scalar q,
    struct _bmd_result scalar best)
{
    struct _bmd_result scalar f
    real scalar rc
    string rowvector reason
    rc=_bmd_fit(d,o,q,0,f)
    d.invalidmoves=d.invalidmoves+f.rejected
    if (d.trace) printf("Terms [%s]  MA(%g)  ",invtokens(strofreal(o)),q)
    if (rc) {
        reason=("insufficient observations or no coefficients",
            "rank deficiency or zero residual variance","nonlinear fit failed or unidentified",
            "Schur margin below 1e-6 in MA order search")
        d.skipped=d.skipped+1
        if (rc==1) d.ninsuff=d.ninsuff+1
        if (rc==2) d.nrank=d.nrank+1
        if (rc==3) d.failed=d.failed+1
        if (rc==4) d.excluded=d.excluded+1
        if (d.trace) printf("excluded, %s\n",reason[rc])
        if (d.mode=="fixed" & d.qlo==d.qhi) {
            if (d.shape & rc==3) {
                _bmd_error("fixed normalized fit failed or is unidentified. Check the sample and try a shorter window, method(almon), method(legendre) or method(step)")
            }
            _bmd_error("fixed specification cannot be estimated ("+reason[rc]+")")
        }
        return
    }
    d.fits=d.fits+1
    if (q) {
        if (_bmd_margin(f.b[(f.k-q+1)::f.k],d.h)<1e-4) d.nearfits=d.nearfits+1
    }
    _bmd_add(d,f)
    if (d.trace) printf("%s = %12.6f\n",strupper(d.ic),f.score)
    if (_bmd_better(f,best)) best=f
}

void _bmd_group(struct _bmd_data scalar d, real rowvector pos,
    struct _bmd_result scalar best)
{
    real scalar q
    real rowvector o
    o=_bmd_ord(d,pos)
    if (d.qlo==d.qhi | d.joint) {
        for (q=d.qlo;q<=d.qhi;q++) _bmd_visit(d,o,q,best)
    }
    else _bmd_visit(d,o,0,best)
}

// Rebuild the path, shortlist and counts on each pass. A retry must
// traverse the same joint search, including any new improving neighbors.
void _bmd_pass(struct _bmd_data scalar d, struct _bmd_result scalar best)
{
    struct _bmd_result scalar step, cand
    real rowvector pos, trial, win, hold
    real scalar i, g, q, done
    pos=J(1,cols(d.sizes),1)
    d.shortlist=J(0,d.nb+3,.)
    d.invalidmoves=d.nearfits=d.nrank=d.ninsuff=0
    d.fits=d.failed=d.excluded=0
    d.skipped=d.npre
    best.score=.
    if (d.mode!="recursive") {
        done=0
        while (!done) {
            _bmd_group(d,pos,best)
            done=1
            for (i=cols(pos);i>=1;i--) {
                if (pos[i]<d.sizes[i]) {
                    pos[i]=pos[i]+1
                    done=0
                    break
                }
                pos[i]=1
            }
        }
    }
    else {
        _bmd_group(d,pos,best)
        d.path=J(0,d.nb+2,.)
        if (best.score<.) d.path=(best.ord,best.q,best.score)
        while (1) {
            step.score=.
            for (g=1;g<=cols(pos);g++) {
                if (pos[g]>=d.sizes[g]) continue
                trial=pos
                trial[g]=trial[g]+1
                cand.score=.
                _bmd_group(d,trial,cand)
                if (_bmd_better(cand,step)) {
                    step=cand
                    win=trial
                }
            }
            if (!_bmd_better(step,best)) break
            pos=win
            best=step
            d.path=(d.path\(best.ord,best.q,best.score))
        }
    }
    if (best.score>=.) return
    if (d.qlo!=d.qhi & !d.joint) {
        hold=best.ord
        d.lagtable=d.shortlist
        d.shortlist=J(0,d.nb+3,.)
        if (d.qlo==0) _bmd_add(d,best)
        if (d.qlo>0) best.score=.
        // q=0 was already scored at the selected orders.
        for (q=max((1,d.qlo));q<=d.qhi;q++) _bmd_visit(d,hold,q,best)
    }
}

void _bmd_search(struct _bmd_data scalar d, struct _bmd_result scalar best)
{
    struct _bmd_result scalar last
    real scalar rc
    string scalar rule
    rule="fixed"
    if (d.joint) rule="joint"
    else if (d.qlo!=d.qhi) rule="sequential"
    d.npre=d.skipped
    d.retry=0
    _bmd_pass(d,best)
    if (best.score>=. & d.qlo>0 & d.qlo<d.qhi & d.excluded>0) {
        if (d.trace) printf("No eligible positive order. Retrying with interior starts only.\n")
        d.retry=1
        _bmd_pass(d,best)
    }
    if (best.score>=.) {
        if (d.excluded) _bmd_error("no eligible MA fit after boundary screening. Check trace or revise the requested range")
        if (d.qlo!=d.qhi & d.qlo>0) _bmd_error("no requested positive MA order could be fitted. Check trace")
        if (d.shape & d.failed>0) {
            _bmd_error("no estimable normalized model. Check trace and compare a shorter window or a linear restriction")
        }
        _bmd_error("no estimable lag specification. Check trace, sample and collinearity")
    }
    st_local("masearch",rule)
    // Keep the pass policy in force when reproducing the selected solution.
    rc=_bmd_fit(d,best.ord,best.q,1,last)
    if (rc) _bmd_error("final estimation or covariance calculation failed")
    if (abs(last.rss-best.rss)>1e-9*max((1,best.rss))) {
        _bmd_error("selected and refitted residual sums of squares differ")
    }
    best=last
}

void _bmd_matrix(string scalar key, real matrix X, string rowvector names)
{
    string scalar v
    v=st_local(key)
    st_matrix(v,X)
    if (cols(names)) st_matrixcolstripe(v,(J(cols(names),1,""),names'))
}

void _bmd_rows(string scalar key, string rowvector names)
{
    st_matrixrowstripe(st_local(key),(J(cols(names),1,""),names'))
}

real matrix _bmd_roots(real colvector theta, real scalar h)
{
    real scalar k, i
    real matrix C, R
    numeric vector z
    k=h+rows(theta)-1
    if (k>512) _bmd_error("explicit root tables support delayed polynomials through degree 512")
    C=-(J(1,h-1,0),theta')
    if (k>1) C=(C\(I(k-1),J(k-1,1,0)))
    z=eigenvalues(C)
    R=J(k,6,.)
    for (i=1;i<=k;i++) {
        R[i,4..6]=(Re(z[i]),Im(z[i]),abs(z[i]))
        if (abs(z[i])>0) R[i,1..3]=(Re(1/z[i]),Im(1/z[i]),1/abs(z[i]))
    }
    return(R)
}

void _bmd_rootstable()
{
    real matrix R
    R=_bmd_roots(st_matrix("e(macoef)")',st_numscalar("e(horizon)"))
    _bmd_matrix("target",R,("realpart","imagpart","modulus","invreal","invimag","invmod"))
}

// Save contiguous runs of actual dates, preserving holes and tsset delta.
// Reconstruct the selected Jacobian once, outside the search. The QR
// pseudoinverse times the innovations gives the per-date influences.
void _bmd_infer(struct _bmd_data scalar d, struct _bmd_result scalar f)
{
    struct _bmd_model scalar m
    real scalar i, j, n, k, L, ss, gn, margin, radius, a, nrun
    real colvector dates, sc, u, ix, t, th, use
    real matrix dateset, H, V, A, P, R
    n=rows(d.y)
    k=f.k
    use=st_data(.,st_local("touse"))
    dates=select(st_data(.,st_local("clock")),use)
    nrun=1
    for (i=2;i<=n;i++) {
        if (d.t[i]!=d.t[i-1]+1) nrun++
    }
    dateset=J(nrun,2,.)
    j=1
    dateset[j,1]=dates[1]
    for (i=2;i<=n;i++) {
        if (d.t[i]!=d.t[i-1]+1) {
            dateset[j,2]=dates[i-1]
            j++
            dateset[j,1]=dates[i]
        }
    }
    dateset[j,2]=dates[n]
    _bmd_matrix("CAL",dateset,("first","last"))
    _bmd_model_make(d,f.ord,f.q,m)
    ss=_bmd_eval(m,f.b,u,H)
    if (ss>=. | abs(ss-f.rss)>1e-7*max((1,f.rss))) _bmd_error("final innovation check failed")
    sc=_bmd_scale(H)
    gn=max(abs(quadcross(H:/sc',u)))/sqrt(ss)
    st_numscalar(st_local("GN"),gn)
    radius=margin=.
    if (f.q) {
        th=f.b[(k-f.q+1)::k]
        margin=_bmd_margin(th,d.h)
        if (f.q==1) {
            if (th[1]!=0) radius=abs(th[1])^(-1/d.h)
        }
        else if (d.h+f.q-1<=512) {
            R=_bmd_roots(th,d.h)
            a=max(R[,6])
            if (a>0 & a<.) radius=1/a
        }
    }
    st_numscalar(st_local("MINROOT"),radius)
    st_numscalar(st_local("GAP"),margin)
    if (st_local("vce")=="conventional") return
    L=_bmd_num("bandwidth")
    if (L>=n | L<0) _bmd_error("HAC lag must be between zero and N-1")
    P=(qrinv(H:/sc'):/sc)'
    P=P:*u
    V=quadcross(P,P)
    for (j=1;j<=L;j++) {
        ix=_bmd_at(d.t,j)
        t=select((1::n),ix:<=n)
        if (!rows(t)) continue
        A=quadcross(P[t,],P[ix[t],])
        V=V+(1-j/(L+1))*(A+A')
    }
    f.V=((V+V'):/2)*(n/(n-k))
    if (hasmissing(f.V)) _bmd_error("could not compute requested covariance")
}


void _bmd_output(struct _bmd_data scalar d, struct _bmd_result scalar f)
{
    real scalar i, j, k, n, off, a, pos, c, l, width, warn, mh, cons
    real matrix W, SW, SP, A, V
    real rowvector perm, o
    real colvector b
    string rowvector nm, sn, ln, mn, hf, on, cn
    string scalar tag, v, title
    o=f.ord
    b=f.b
    k=f.k
    c=cols(d.ctrl)
    a=0
    mh=0
    hf=J(1,0,"")
    on=d.names
    if (d.nh) {
        hf=d.names[1..d.nh]
        mh=max(o[1..d.nh])
        if (d.shape) a=sum(o[1..d.nh]:>0)
    }
    for (i=d.nh+1;i<=d.nb;i++) {
        if (any(hf:==on[i])) on[i]="LF"+_bmd_s(i-d.nh)
    }
    _bmd_set("maxhf",mh)
    _bmd_set("has_shape",a>0)
    if (d.nb) {
        _bmd_matrix("ORD",o,on)
        _bmd_matrix("MAXO",d.cap,on)
    }
    if (d.nb) _bmd_matrix("USABLE",d.high,on)
    _bmd_matrix("SHORT",d.shortlist,(on,"MA","K","IC"))
    if (st_local("masearch")=="sequential") _bmd_matrix("LAGTAB",d.lagtable,(on,"MA","K","IC"))
    _bmd_set("invalidmoves",d.invalidmoves)
    _bmd_set("nearfits",d.nearfits)
    _bmd_set("nexcluded",d.excluded)
    _bmd_set("retryma",d.retry)
    _bmd_set("nrank",d.nrank)
    _bmd_set("ninsuff",d.ninsuff)
    _bmd_set("npre",d.npre)
    _bmd_set("nstarts",f.starts)
    _bmd_set("nvalid",f.valid)
    _bmd_set("winner",f.winner)
    _bmd_set("nit",f.nit)
    st_local("solver","qr")
    if (f.starts) st_local("solver","qr_lm")
    if (d.mode=="recursive") _bmd_matrix("PATH",d.path,(on,"MA","IC"))
    if (d.nh) {
        _bmd_matrix("TERMS",o[1..d.nh],hf)
        _bmd_matrix("RATIO",d.ratio,hf)
        _bmd_matrix("AVAIL",d.avail,hf)
    }
    W=SW=J(d.nh,mh,.)
    SP=J(d.nh,3,.)
    nm=sn=ln=mn=J(1,0,"")
    off=0
    pos=k-f.q-2*a
    warn=0
    for (i=1;i<=d.nh;i++) {
        n=o[i]
        if (!n) continue
        width=_bmd_width(d,i,n)
        tag="HF"+_bmd_s(i)+"_"
        if (d.method=="") {
            W[i,1..n]=b[(off+1)::(off+n)]'
            nm=(nm,d.raw[d.start[i]..(d.start[i]+n-1)])
            off=off+n
        }
        else if (!d.shape) {
            A=_bmd_basis(d.method,n,width)
            W[i,1..n]=(A*b[(off+1)::(off+width)])'
            v=strupper(substr(d.method,1,1))
            for (j=1;j<=width;j++) nm=(nm,tag+v+_bmd_s(j-1+(v=="S")))
            off=off+width
        }
        else {
            off++
            A=_bmd_shape(d.method,n,b[(pos+1)::(pos+2)])
            SW[i,1..n]=A[,1]'
            SP[i,]=(b[off],b[pos+1],b[pos+2])
            W[i,1..n]=b[off]*A[,1]'
            if (max(A[,1])>0.999 | min(A[,1])<1e-14 | abs(b[off])<1e-8) warn=1
            nm=(nm,tag+"b")
            sn=(sn,tag+"c1",tag+"c2")
            pos=pos+2
        }
    }
    if (mh) {
        cn=J(1,mh,"")
        for (j=1;j<=mh;j++) cn[j]="lag"+_bmd_s(j-1)
        _bmd_matrix("W",W,cn)
        _bmd_rows("W",hf)
        if (a) {
            _bmd_matrix("SW",SW,cn)
            _bmd_rows("SW",hf)
            _bmd_matrix("SP",SP,("scale","c1","c2"))
            _bmd_rows("SP",hf)
        }
    }
    _bmd_set("warn",warn)
    for (i=d.nh+1;i<=d.nb;i++) {
        if (o[i]) ln=(ln,d.raw[d.start[i]..(d.start[i]+o[i]-1)])
    }
    l=cols(ln)
    _bmd_set("nlf",l)
    if (l) _bmd_matrix("LFCOEF",b[(off+1)::(off+l)]',ln)
    off=off+l
    if (c) _bmd_matrix("CTRL",b[(off+1)::(off+c)]',d.ctrl)
    off=off+c
    for (i=1;i<=f.q;i++) mn=(mn,"ma"+_bmd_s(i))
    if (f.q) _bmd_matrix("MAOUT",b[(k-f.q+1)::k]',mn)
    nm=(nm,ln,d.ctrl,sn,mn)
    st_local("rhs",invtokens(nm))
    cons=0
    perm=1..k
    if (d.cons) {
        cons=b[off+1]
        nm=(nm,"_cons")
        if (off+1<k) perm=(select(perm,perm:!=(off+1)),off+1)
    }
    if (rows(uniqrows(nm'))!=cols(nm)) _bmd_error("coefficient name collision. Rename a control")
    st_numscalar(st_local("BCONS"),cons)
    if (st_local("vce")!="conventional") {
        _bmd_matrix("MODEL",f.V[perm,perm],nm)
        _bmd_rows("MODEL",nm)
    }
    _bmd_infer(d,f)
    V=f.V[perm,perm]
    _bmd_matrix("B",b[perm]',nm)
    _bmd_matrix("V",V,nm)
    _bmd_rows("V",nm)
    st_numscalar(st_local("LL"),f.ll)
    st_numscalar(st_local("SCORE"),f.score)
    st_numscalar(st_local("RSS"),f.rss)
    _bmd_set("q",f.q)
    _bmd_set("N",rows(d.y))
    _bmd_set("fits",d.fits)
    _bmd_set("nskip",d.skipped)
    _bmd_set("nfail",d.failed)
    st_local("mode",d.mode)
    if (d.mode=="fixed" & d.qlo==d.qhi) st_local("selection","fixed")
    else st_local("selection","ic")
    if (a | f.q) st_local("engine","nls")
    else st_local("engine","ols")
    title="Bottom-Up MIDAS regression"
    if (d.who=="umidas") title="Unrestricted MIDAS regression"
    if (d.who=="rmidas") title="Restricted MIDAS regression"
    st_local("title",title)
}

void _bmd_estimate()
{
    struct _bmd_data scalar d
    struct _bmd_result scalar f
    d.who=st_local("who")
    d.method=st_local("method")
    d.ic=st_local("ic")
    d.mode=st_local("search")
    d.h=_bmd_num("horizon")
    d.degree=_bmd_num("degree")
    d.steps=_bmd_num("steps")
    d.cons=_bmd_num("addcons")
    d.shape=(d.method=="expalmon" | d.method=="beta")
    d.joint=_bmd_num("joint")
    d.qlo=_bmd_num("qlo")
    d.qhi=_bmd_num("qhi")
    d.trace=(st_local("trace")!="")
    d.fits=d.failed=d.skipped=0
    d.mask=st_data(.,st_local("touse"))
    d.ctrl=tokens(st_local("cnames"))
    d.t=_bmd_clock()
    d.y=st_data(.,st_local("depvar"))
    d.Z=_bmd_controls(d.cons)
    _bmd_spec(d)
    _bmd_prepare(d)
    _bmd_search(d,f)
    _bmd_output(d,f)
}

// Compute transformed weights and cumulative standard errors in the
// published e(b) order, with the constant last and shape parameters
// following all the linear terms and controls.
void _bmd_wtable()
{
    real scalar i,j,n,k,m,pos,w,crit,z,row,normalized,shape,active,s
    real scalar se,cse,v,cs
    real rowvector o,b,der,cder
    real matrix V,W,D,B,T,S
    string rowvector names
    string scalar method,hf
    names=tokens(st_global("e(hf)"))
    hf=st_local("hf")
    if (!cols(names)) _bmd_error("model has no high-frequency blocks")
    if (hf!="" & !any(names:==hf)) _bmd_error("hf() must identify one fitted high-frequency stub")
    o=st_matrix("e(hfterms)")
    method=st_global("e(rmtype)")
    normalized=(st_local("normalized")!="")
    shape=(method=="expalmon" | method=="beta")
    if (normalized & !shape) _bmd_error("normalized requires beta or expalmon weights")
    m=sum(o)
    if (hf!="") m=sum(o:*(names:==hf))
    if (!m) _bmd_error("selected block has zero terms")
    W=st_matrix("e(weights)")
    V=st_matrix("e(V)")
    b=st_matrix("e(b)")
    k=cols(b)
    active=sum(o:>0)
    s=k-st_numscalar("e(hascons)")-st_numscalar("e(ma)")-2*active
    if (shape) S=st_matrix("e(shapeparams)")
    crit=invttail(st_numscalar("e(df_r)"),(100-_bmd_num("level"))/200)
    T=J(m,10,.)
    row=pos=0
    for (i=1;i<=cols(o);i++) {
        n=o[i]
        if (!n) continue
        w=n
        if (shape) w=1
        else if (method=="step") w=st_numscalar("e(steps)")
        else if (method!="") w=st_numscalar("e(degree)")+1
        if (hf=="" | hf==names[i]) {
            if (shape) D=_bmd_shape(method,n,S[i,2..3]')
            else if (method!="") B=_bmd_basis(method,n,w)
            cder=J(1,k,0)
            cs=0
            for (j=1;j<=n;j++) {
                der=J(1,k,0)
                v=W[i,j]
                if (shape) {
                    z=1
                    if (normalized) v=D[j,1]
                    else {
                        z=b[pos+1]
                        der[pos+1]=D[j,1]
                    }
                    der[(s+1)..(s+2)]=z*D[j,2..3]
                }
                else if (method=="") der[pos+j]=1
                else der[(pos+1)..(pos+w)]=B[j,]
                cs=cs+v
                cder=cder+der
                se=sqrt(max((0,der*V*der')))
                cse=sqrt(max((0,cder*V*cder')))
                if (normalized & j==n) {
                    cs=1
                    cse=0
                }
                row++
                T[row,]=(i,j-1,v,se,v-crit*se,v+crit*se,cs,cse,cs-crit*cse,cs+crit*cse)
            }
        }
        pos=pos+w
        if (shape) s=s+2
    }
    _bmd_matrix("target",T,("block","lag","estimate","se","lo","hi","cumulative","cumse","cumlo","cumhi"))
}

// Use the original dates even after estimates use has cleared e(sample).
real colvector _bmd_used()
{
    real matrix C
    real colvector t, use
    real scalar j, i, a, delta
    C=st_matrix("e(calendar)")
    t=st_data(.,st_local("clock"))
    delta=st_numscalar("e(tdelta)")
    use=J(rows(t),1,0)
    i=1
    for (j=1;j<=rows(C);j++) {
        while (i<=rows(t)) {
            if (t[i]>=C[j,1]) break
            i++
        }
        for (a=0;a<=round((C[j,2]-C[j,1])/delta);a++) {
            if (i>rows(t)) _bmd_error("MA prediction requires the original training dates")
            if (abs(t[i]-C[j,1]-a*delta)>1e-6*delta) _bmd_error("missing or misaligned MA training date")
            use[i]=1
            i++
        }
    }
    if (sum(use)!=st_numscalar("e(N)")) _bmd_error("incompatible MA training calendar")
    return(use)
}

void _bmd_predict()
{
    struct _bmd_data scalar d
    real scalar i, j, n, q, r, last, pos, wanted, ma, check
    real colvector b, fit, u, used, part, term, extra
    real rowvector o, theta
    real matrix W, lag
    string scalar component, kind
    string rowvector tokenset
    d.t=_bmd_clock()
    d.h=st_numscalar("e(horizon)")
    d.names=tokens(st_global("e(order_names)"))
    d.nb=cols(d.names)
    d.nh=cols(tokens(st_global("e(hf)")))
    n=rows(d.t)
    component=st_local("contribution")
    tokenset=tokens(component)
    kind=""
    wanted=0
    if (cols(tokenset)) {
        kind=tokenset[1]
        if (kind=="hf" | kind=="lf") {
            if (cols(tokenset)!=2) _bmd_error("specify contribution(hf stub) or contribution(lf variable)")
            for (i=1;i<=d.nb;i++) {
                if ((i<=d.nh)==(kind=="hf") & d.names[i]==tokenset[2]) wanted=i
            }
            if (!wanted) _bmd_error("unknown contribution block")
        }
        else if (cols(tokenset)!=1 | (kind!="ma" & kind!="controls" & kind!="constant")) {
            _bmd_error("specify hf, lf, ma, controls, or constant in contribution()")
        }
    }
    q=st_numscalar("e(ma)")
    ma=(q>0 & st_local("structural")=="" & (kind=="" | kind=="ma"))
    o=J(1,0,.)
    if (d.nb) o=st_matrix("e(orders)")
    _bmd_columns(d,o)
    fit=J(n,1,st_numscalar("e(constant)"))
    part=J(n,1,0)
    if (kind=="constant") part=fit
    r=pos=0
    for (i=1;i<=d.nb;i++) {
        if (!o[i]) continue
        if (i<=d.nh) {
            W=st_matrix("e(weights)")
            b=W[i,1..o[i]]'
        }
        else {
            W=st_matrix("e(lfcoef)")
            b=W[1,(pos+1)..(pos+o[i])]'
            pos=pos+o[i]
        }
        term=d.X[,(r+1)..(r+o[i])]*b
        if (i==wanted) part=term
        fit=fit+term
        r=r+o[i]
    }
    if (st_local("cvars")!="") {
        term=_bmd_controls(0)*st_matrix("e(controlcoef)")'
        fit=fit+term
        if (kind=="controls") part=term
    }
    if (ma | st_local("residuals")!="") d.y=st_data(.,st_global("e(depvar)"))
    if (ma) {
        theta=st_matrix("e(macoef)")
        used=_bmd_used()
        last=max(select((1::n),used))
        lag=J(n,q,.)
        for (j=1;j<=q;j++) lag[,j]=_bmd_at(d.t,d.h+j-1)
        u=J(n+1,1,0)
        extra=J(n,1,0)
        for (i=1;i<=n;i++) {
            for (j=1;j<=q;j++) extra[i]=extra[i]+theta[j]*u[lag[i,j]]
            fit[i]=fit[i]+extra[i]
            if (used[i] & (d.y[i]>=. | fit[i]>=.)) _bmd_error("incomplete MA estimation history")
            if ((used[i] | i>last) & d.y[i]<. & fit[i]<.) u[i]=d.y[i]-fit[i]
        }
        term=select(u[1::n],used)
        check=st_numscalar("e(rss)")
        if (abs(quadcross(term,term)-check)>1e-7*max((1,check))) {
            _bmd_error("estimation history changed. Restore the training inputs or refit the MA model")
        }
        if (kind=="ma") part=extra
    }
    if (kind!="") {
        for (i=1;i<=n;i++) {
            if (fit[i]>=.) part[i]=.
        }
        fit=part
    }
    if (st_local("residuals")!="") fit=d.y-fit
    st_store(.,st_local("out"),fit)
}

end
