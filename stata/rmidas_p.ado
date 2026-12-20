*! version 1.0.0 18dec2026
program define rmidas_p
    version 11.0
    if "`e(cmd)'"!="rmidas" error 301
    _bumidas_predict `0'
end
