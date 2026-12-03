*! cge_check.ado  v0.59.0  2026-12-03
*! cge-stata: run the model validation checks (model_spec.md, Section 8)
*!
*! Author: Mustapha Wasseja Mohammed
*! Requires: Stata 13+

program define cge_check, rclass
    version 13.0
    syntax [, SIM(name) HOMogeneity PERTurb(real 0) SEED(integer 12345) STEPs(integer 0) REVerse ///
        JACobian ROUNDtrip SYMmetry EPSilon(real 0.01) SOLVers UNITs(real 0) ALL]
    if "`all'" != "" {
        local homogeneity homogeneity
        local reverse reverse
        local jacobian jacobian
        local roundtrip roundtrip
        local symmetry symmetry
        local solvers solvers
        if `steps' == 0 local steps 4
        if `perturb' == 0 local perturb 0.05
        if `units' == 0 local units 1000
    }
    if `steps' == 1 | `steps' < 0 {
        display as error "steps() must be at least 2"
        exit 198
    }

    if `perturb' < 0 | `perturb' >= 1 {
        display as error "perturb() must be at least 0 and less than 1"
        exit 198
    }
    * symmetry, units and other solvers (from version 0.59.0)
    if `epsilon' <= 0 | `epsilon' > 0.5 {
        display as error "epsilon() must be above 0 and at most 0.5"
        exit 198
    }
    if `units' < 0 | `units' == 1 {
        display as error "units() must be a positive number other than 1"
        exit 198
    }
    local eps = cond("`symmetry'" != "", `epsilon', 0)
    _cge_load
    mata: _cge_check("`sim'", ("`homogeneity'" != ""), `perturb', `seed', `steps', ("`reverse'" != ""), ///
        ("`jacobian'" != ""), `eps', ("`solvers'" != ""))
    * the model with the SAM in other units, calibrated again quietly
    if `units' > 0 {
        local fails0 = r(failures)
        local uok 0
        mata: _cge_check_units_keep("`sim'", `units')
        if "`uok'" == "1" {
            capture quietly mata: _cge_check_units_cal(`units')
            local rc = _rc
            mata: st_numscalar("r(failures)", `fails0')
            mata: _cge_check_units_run("`sim'", `units', `rc')
        }
        else mata: st_numscalar("r(failures)", `fails0')
    }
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
    if `failures' > 0 display as error "`failures' check(s) failed"
    else display as text "All checks passed"
    return add
    if `failures' > 0 exit 9
end
