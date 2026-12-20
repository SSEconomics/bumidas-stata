*! version 1.0.0 18dec2026
program define bumidas_p
    version 11.0
    if "`e(cmd)'"!="bumidas" error 301
    _bumidas_predict `0'
end
