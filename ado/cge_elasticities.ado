*! cge_elasticities.ado  v0.55.0  2026-11-25
*! cge-stata: published elasticities, with their sources (docs/elasticities.md)
*! Lists or loads entries of the elasticity library, or turns them into
*! option values for cge_calibrate
*!
*! Author: Mustapha Wasseja Mohammed
*! Requires: Stata 13+

program define cge_elasticities, rclass
    version 13.0
    * estimation of an elasticity from data in memory (from version 0.55.0)
    gettoken first : 0, parse(" ,")
    if "`first'" == "estimate" {
        gettoken first 0 : 0, parse(" ,")
        _cge_elas_estimate `0'
        return add
        exit
    }
    syntax [name(name=parameter)] [using/] [, Country(string) CATegory(string) SOUrce(string) ///
        ID(string) CLEAR VALues MAP(string) OTHers(name) UNCertainty(name)]
    if "`uncertainty'" != "" & "`values'" == "" {
        display as error "uncertainty() needs values"
        exit 198
    }

    if "`clear'" != "" & "`values'" != "" {
        display as error "clear and values may not be combined"
        exit 198
    }
    if ("`map'" != "" | "`others'" != "") & "`values'" == "" {
        display as error "map() and others() need values"
        exit 198
    }
    if "`using'" != "" confirm file `"`using'"'
    _cge_load
    * the library and its sources from the package's bundle (from version
    * 0.44.0: Stata's package files take at most 100 files), each into a
    * file of its own name that lasts the session
    foreach f in lib src {
        local name = cond("`f'" == "lib", "cge_elasticities.csv", "cge_elasticity_sources.csv")
        mata: st_local("`f'", _cge_bundle_tmp("`name'"))
        mata: _cge_bundle_get("cge_elasticity_library.txt", "`name'", st_local("`f'"))
    }
    if "`clear'" != "" clear
    mata: _cge_elas("`parameter'", "`country'", "`category'", "`source'", "`id'", `"`lib'"', `"`src'"', ///
        `"`using'"', "`clear'" != "", "`values'" != "", "`map'", "`others'", "`uncertainty'")
    return add
end

* Estimation of an elasticity of substitution or transformation from data in
* memory (from version 0.55.0; Reference Manual, Estimating elasticities):
* the log ratio of two quantities on the log ratio of their prices, by OLS,
* with fixed effects of a panel, Newey-West standard errors or instruments,
* and the long-run elasticity of partial adjustment; the estimate and its
* standard error can be stored for cge_sensitivity, uncertainty()
program define _cge_elas_estimate, rclass
    syntax [if] [in], TYpe(string) Quantities(varlist numeric min=2 max=2) Prices(varlist numeric min=2 max=2) ///
        [ELement(string) CONTrols(varlist numeric ts fv) PANel(varname) IV(varlist numeric) DYNamic ///
        HAC(integer -1) STore(name) Level(cilevel)]

    local type = strlower(trim("`type'"))
    if inlist("`type'", "armington", "sigmaq", "q") local code q
    else if inlist("`type'", "cet", "sigmat", "t") local code t
    else if inlist("`type'", "va", "sigmava", "valueadded") local code va
    else {
        display as error "type() must be armington, cet or va"
        exit 198
    }
    if "`panel'" != "" & `hac' >= 0 {
        display as error "hac() and panel() may not be combined; panel() clusters the standard errors by panel"
        exit 198
    }
    if "`element'" == "" local element "*"
    marksample touse
    markout `touse' `quantities' `prices' `controls' `panel' `iv'
    tokenize `quantities'
    local qa `1'
    local qb `2'
    tokenize `prices'
    local pa `1'
    local pb `2'
    quietly count if `touse' & (`qa' <= 0 | `qb' <= 0 | `pa' <= 0 | `pb' <= 0)
    if r(N) {
        display as error "quantities and prices must be positive"
        exit 411
    }
    tempvar y x ly
    quietly generate double `y' = ln(`qa' / `qb') if `touse'
    * relative demand falls, and relative supply rises, with the relative price
    if "`code'" == "t" quietly generate double `x' = ln(`pa' / `pb') if `touse'
    else quietly generate double `x' = ln(`pb' / `pa') if `touse'
    local lag
    if "`dynamic'" != "" | `hac' >= 0 {
        capture tsset
        if _rc {
            display as error "dynamic and hac() need data declared with tsset or xtset"
            exit 459
        }
    }
    if "`dynamic'" != "" {
        quietly generate double `ly' = L.`y' if `touse'
        local lag `ly'
    }
    * the estimator
    if "`iv'" != "" {
        local fe
        if "`panel'" != "" local fe i.`panel'
        if "`panel'" != "" local vce vce(cluster `panel')
        else if `hac' >= 0 local vce vce(hac nwest `hac')
        else local vce vce(robust)
        quietly regress `x' `iv' `lag' `controls' `fe' if `touse'
        quietly test `iv'
        local ffirst = r(F)
        quietly ivregress 2sls `y' `lag' `controls' `fe' (`x' = `iv') if `touse', `vce'
        local est "instrumental variables (2SLS)"
    }
    else if "`panel'" != "" {
        quietly areg `y' `x' `lag' `controls' if `touse', absorb(`panel') vce(cluster `panel')
        local est "fixed effects of `panel', clustered standard errors"
    }
    else if `hac' >= 0 {
        quietly newey `y' `x' `lag' `controls' if `touse', lag(`hac')
        local est "OLS, Newey-West standard errors (`hac' lags)"
    }
    else {
        quietly regress `y' `x' `lag' `controls' if `touse', vce(robust)
        local est "OLS, robust standard errors"
    }
    local N = e(N)
    local df = e(df_r)
    local bsr = _b[`x']
    local sesr = _se[`x']
    if "`dynamic'" != "" {
        local rho = _b[`ly']
        quietly nlcom (lr: _b[`x'] / (1 - _b[`ly']))
        tempname bl Vl
        matrix `bl' = r(b)
        matrix `Vl' = r(V)
        local value = `bl'[1, 1]
        local se = sqrt(`Vl'[1, 1])
    }
    else {
        local value = `bsr'
        local se = `sesr'
    }
    if `df' < . local crit = invttail(`df', (100 - `level') / 200)
    else local crit = invnormal(1 - (100 - `level') / 200)
    local lb = `value' - `crit' * `se'
    local ub = `value' + `crit' * `se'

    local tname = cond("`code'" == "q", "Armington (sigmaq)", cond("`code'" == "t", "CET (sigmat)", "value added (sigmava)"))
    display as text _n "Elasticity of `tname'" cond("`element'" != "*", " for " + "`element'", "")
    display as text "Estimator: `est'; " as result `N' as text " observations"
    if "`dynamic'" != "" {
        display as text "Short run " as result %9.4f `bsr' as text " (s.e. " as result %7.4f `sesr' as text ")"
        display as text "Adjustment: lagged ratio " as result %9.4f `rho'
        display as text "Long run  " as result %9.4f `value' as text " (s.e. " as result %7.4f `se' as text ", delta method)"
    }
    else display as text "Estimate  " as result %9.4f `value' as text " (s.e. " as result %7.4f `se' as text ")"
    display as text "`level'% interval " as result %9.4f `lb' as text " to " as result %9.4f `ub'
    if "`iv'" != "" display as text "First-stage F of the instruments " as result %9.2f `ffirst'
    if `value' <= 0 display as text "Note: the estimate is not positive; an elasticity of substitution or transformation must be"
    if `value' <= 0 display as text "      positive, so the data, the instruments or the specification need another look"
    if "`store'" != "" {
        _cge_load
        mata: _cge_unc_store("`store'", "`code'", "`element'", `value', `se')
    }
    return scalar value = `value'
    return scalar se = `se'
    return scalar lb = `lb'
    return scalar ub = `ub'
    return scalar N = `N'
    if "`dynamic'" != "" {
        return scalar b_short = `bsr'
        return scalar se_short = `sesr'
        return scalar rho = `rho'
    }
    if "`iv'" != "" return scalar F_first = `ffirst'
    return local type "`code'"
    return local element "`element'"
    return local estimator "`est'"
end
