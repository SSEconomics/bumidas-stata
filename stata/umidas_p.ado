*! version 1.0.0 18dec2026
program define umidas_p
    version 11.0
    if "`e(cmd)'"!="umidas" error 301
    _bumidas_predict `0'
end
