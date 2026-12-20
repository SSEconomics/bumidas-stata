// Internal to validate_release.do. Use a new, isolated PLUS for each test.
// The caller restores the original PLUS mapping and search path on return.
version 15.0
args kind legacy
if !inlist("`kind'","clean","upgrade") exit 198
// net can cache a literal path independently of sysdir. Check its actual
// destination before installation and when the driver restores the session.
// Use only the ado line. Neither the 'from' site nor the log path is a target.
capture program drop _bmd_net_at_plus
program define _bmd_net_at_plus, rclass
    version 15.0
    tempfile query
    tempname channel stream
    local width = c(linesize)
    set linesize 255
    quietly log using "`query'", name(`channel') text replace
    capture noisily net query
    local qrc = _rc
    quietly log close `channel'
    set linesize `width'
    if `qrc' exit `qrc'
    local target
    file open `stream' using "`query'", read text
    file read `stream' line
    while r(eof)==0 {
        if regexm(strtrim(`"`macval(line)'"'),"^ado +(.+)$") {
            local target = strtrim(regexs(1))
        }
        file read `stream' line
    }
    file close `stream'
    local plus "`c(sysdir_plus)'"
    foreach item in target plus {
        local `item' = subinstr("``item''",char(92),"/",.)
        if c(os)=="Windows" local `item' = lower("``item''")
        local `item' = regexr("``item''","/+$","")
    }
    return scalar matches = ("`target'"!="" & ("`target'"=="`plus'" | inlist(upper("`target'"),"PLUS","(PLUS)")))
end

local src "`c(pwd)'"
confirm file "`src'/bumidas.pkg"
tempfile token
local dest "`token'_bumidas_`kind'"
mkdir "`dest'"
// Prefer the session default, which can follow the PLUS mapping. Avoid
// pinning net to a literal temp path unless it still targets another folder.
sysdir set PLUS "`dest'"
adopath ++ PLUS
_bmd_net_at_plus
if !r(matches) {
    net set ado PLUS
    _bmd_net_at_plus
    if !r(matches) {
        di as error "Unable to verify the temporary net destination. No installation attempted."
        exit 459
    }
}
if "`kind'"=="upgrade" {
    confirm file "`legacy'/bumidas.pkg"
    confirm file "`legacy'/stata/nlrmidas_lse.ado"
    net install bumidas, from("`legacy'")
    quietly findfile nlrmidas_lse.ado, path("`dest'")
    local oldfile "`r(fn)'"
    confirm file "`oldfile'"
    ado describe bumidas, from("`dest'")
    ado uninstall bumidas, from("`dest'")
    capture confirm file "`oldfile'"
    if !_rc {
        di as error "Upgrade retained the retired 0.2.0 evaluator."
        exit 9
    }
}
net install bumidas, from("`src'")
ado describe bumidas, from("`dest'")
capture findfile nlrmidas_lse.ado, path("`dest'")
if _rc!=601 {
    di as error "Unexpected legacy evaluator or lookup error in temporary install."
    exit 9
}

// Compare the file resolved on the active path with the temporary installation.
// Stata may install in a lettered subdirectory. Exclude shadowing user copies.
tempname manifest
file open `manifest' using "`src'/bumidas.pkg", read text
file read `manifest' line
local n 0
while r(eof)==0 {
    if substr(`"`line'"',1,2)=="f " {
        local rel : word 2 of `line'
        local leaf = subinstr("`rel'","stata/","",1)
        quietly findfile `leaf', path("`dest'")
        local testfile "`r(fn)'"
        quietly findfile `leaf'
        local active "`r(fn)'"
        if lower(subinstr("`testfile'",char(92),"/",.))!=lower(subinstr("`active'",char(92),"/",.)) {
            di as error "A different copy of `leaf' shadows the installed file."
            exit 9
        }
        quietly checksum "`active'"
        if missing(r(filelen)) | r(filelen)<=0 exit 9
        local ++n
    }
    file read `manifest' line
}
file close `manifest'
if `n'!=16 exit 9
which bumidas
which umidas
which rmidas
which mfcollapse
findfile bumidas_postestimation.sthlp

// Exercise the installed Mata source, predictors and estat dispatch.
clear
quietly set obs 240
generate long day = mdy(1,1,2010)+_n-1
format day %td
generate double z=sin(.1*day)
mfcollapse z, date(day) frequency(monthly) lags(1)
assert r(terms)==2 & _N==8
clear
quietly set obs 80
generate long t=_n
tsset t
generate double x0 = sin(t*.3)
generate double y = .5 + .7*L.x0 + .1*cos(t*.47)
quietly regress y L.x0 if t<=70
quietly predict double gold, xb
foreach cmd in bumidas umidas rmidas {
    local opt
    if "`cmd'"=="rmidas" local opt method(step) steps(1)
    quietly `cmd' y if t<=70, hf(x=1) `opt'
    assert e(N)==69 & "`e(cmd)'"=="`cmd'"
    quietly predict double fitted
    assert abs(fitted-gold)<1e-8 if t>1
    quietly estat accuracy if t>70
    assert r(N)==10 & r(msfe)>0 & r(msfe)<.
    drop fitted
}
clear
// Cleanup is restricted to the new temporary directory.
ado uninstall bumidas, from("`dest'")
di as result "The `kind' installation passed all 16 file lookups and command checks."
