*! cge_check.ado  v0.56.0  2026-11-25
*! cge-stata: run the model validation checks (model_spec.md, Section 8)
*!
*! Author: Mustapha Wasseja Mohammed
*! Requires: Stata 13+

program define cge_check, rclass
    version 13.0
    syntax [, SIM(name) HOMogeneity PERTurb(real 0) SEED(integer 12345) STEPs(integer 0) REVerse ///
        JACobian ROUNDtrip ALL]
    if "`all'" != "" {
        local homogeneity homogeneity
        local reverse reverse
        local jacobian jacobian
        local roundtrip roundtrip
        if `steps' == 0 local steps 4
        if `perturb' == 0 local perturb 0.05
    }
    if `steps' == 1 | `steps' < 0 {
        display as error "steps() must be at least 2"
        exit 198
    }

    if `perturb' < 0 | `perturb' >= 1 {
        display as error "perturb() must be at least 0 and less than 1"
        exit 198
    }
    _cge_load
    mata: _cge_check("`sim'", ("`homogeneity'" != ""), `perturb', `seed', `steps', ("`reverse'" != ""), ///
        ("`jacobian'" != ""))
    * a round trip through a file (from version 0.56.0)
    if "`roundtrip'" != "" {
        tempfile rt
        local fails0 = r(failures)
        mata: _cge_check_rt_keep()
        quietly cge_save using "`rt'", replace
        quietly cge_use using "`rt'"
        mata: st_numscalar("r(failures)", `fails0')
        mata: _cge_check_rt()
    }
    local failures = r(failures)
    return add
    if `failures' > 0 exit 9
end
