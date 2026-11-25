* test_sens_design.do -- designs of sensitivity analysis (version 0.54.0;
* docs/model_spec.md, Section 65): Stroud's degree-3 quadrature against the
* exact mean and variance of a result linear in the factors; Latin hypercube
* draws, one in each stratum; normal draws against their moments; the
* importance of each factor against the coefficients of a linear result; a
* model from a SAM with quadrature and Latin hypercube; errors.

version 13.0

local stdmap activities(act_agr act_man act_ser) commodities(com_agr com_man com_ser) ///
    factors(lab cap) households(hhd) government(gov) savinv(sav) row(row)          ///
    dirtax(tax_dir) saltax(tax_sal) imptax(tax_imp)
local sigmas sigmava(0.8) sigmaq(2) sigmat(2)

* A standalone model whose result is 64 at the benchmark and 64 + 2 (a + 10 b)
* after the scenario: its change is linear in the factors
capture program drop _tsd_model
program define _tsd_model
    cge_model new
    cge_parameter a = 2
    cge_parameter b = 3
    cge_parameter s = 1
    cge_variable Z, value(1)
    cge_equation EZ: Z = 64 + 2 * (s - 1) * (a + 10 * b)
    quietly cge_solve, name(bench)
end
capture program drop _tsd_scen
program define _tsd_scen
    cge_shock s, value(2)
end

* ---------------------------------------------------------------------
* 1. Quadrature: 2k points, exact moments of a linear result
* ---------------------------------------------------------------------
foreach dist in uniform triangular normal {
    _tsd_model
    cge_sensitivity, scenario(_tsd_scen) draws(5) vary(a b) design(quadrature) distribution(`dist') ///
        spread(0.4) items(z = Z) clear
    assert r(N_draws) == 4 & r(N_converged) == 4
    if "`dist'" == "uniform" local sd = 0.4 / sqrt(3)
    if "`dist'" == "triangular" local sd = 0.4 / sqrt(6)
    if "`dist'" == "normal" local sd = 0.2
    quietly summarize value if table == "items" & measure == "z" & draw > 0
    assert abs(r(mean) - (64 + 2 * (2 + 30))) < 1e-9
    * variance with the equal weights of the rule
    quietly gen double dev2 = (value - 128)^2 if table == "items" & measure == "z" & draw > 0
    quietly summarize dev2
    assert abs(r(mean) - 4 * (4 + 900) * `sd'^2) < 1e-8
    drop dev2
}

* ---------------------------------------------------------------------
* 2. Latin hypercube: one draw in each of D strata of every factor; the same
*    seed gives the same draws
* ---------------------------------------------------------------------
_tsd_model
cge_sensitivity, scenario(_tsd_scen) draws(20) vary(a b) design(lhs) spread(0.5) seed(7) items(z = Z) clear
assert r(N_draws) == 20
foreach p in a b {
    quietly summarize value if table == "parameter" & measure == "`p'" & draw == 0
    local c = r(mean)
    quietly gen double str_`p' = floor(((value / `c' - 1) / 0.5 + 1) / 2 * 20) if table == "parameter" & measure == "`p'" & draw > 0
    quietly levelsof str_`p', local(lev)
    assert wordcount("`lev'") == 20
    quietly summarize str_`p'
    assert r(min) == 0 & r(max) == 19
}
quietly summarize value if table == "items" & draw > 0
local m1 = r(mean)
_tsd_model
cge_sensitivity, scenario(_tsd_scen) draws(20) vary(a b) design(lhs) spread(0.5) seed(7) items(z = Z) clear
quietly summarize value if table == "items" & draw > 0
assert reldif(r(mean), `m1') < 1e-12

* ---------------------------------------------------------------------
* 3. Normal draws: mean one and standard deviation spread / 2
* ---------------------------------------------------------------------
_tsd_model
cge_sensitivity, scenario(_tsd_scen) draws(400) vary(a) distribution(normal) spread(0.2) seed(11) items(z = Z) clear
quietly summarize value if table == "parameter" & measure == "a" & draw > 0
assert abs(r(mean) / 2 - 1) < 4 * 0.1 / sqrt(400)
assert abs(r(sd) / 2 - 0.1) < 0.015

* ---------------------------------------------------------------------
* 4. Importance: Z moves 10 times more with b than with a, so with equal
*    spreads b explains 300^2 / (2^2 * ... ) of the variance: shares in
*    proportion to (coefficient times value)^2, 4 and 900, and R2 one
* ---------------------------------------------------------------------
_tsd_model
cge_sensitivity, scenario(_tsd_scen) draws(5) vary(a b) design(quadrature) spread(0.3) items(z = Z) importance clear
quietly summarize value if table == "importance" & measure == "z" & factor == "b"
local sb = r(mean)
quietly summarize value if table == "importance" & measure == "z" & factor == "a"
local sa = r(mean)
assert abs(`sb' - 900 / 904) < 1e-9 & abs(`sa' - 4 / 904) < 1e-9
quietly summarize base if table == "importance" & measure == "z"
assert abs(r(mean) - 1) < 1e-9

* ---------------------------------------------------------------------
* 5. A model from a SAM: quadrature with one factor per type, and the
*    importance of each type; Latin hypercube draws agree with its mean
* ---------------------------------------------------------------------
capture program drop _tsd_tariff
program define _tsd_tariff
    cge_shock tm, value(0)
end
cge_synthetic, clear
quietly cge_sam, labels(account)
quietly cge_map, `stdmap'
quietly cge_calibrate, `sigmas'
cge_sensitivity, scenario(_tsd_tariff) draws(1) design(quadrature) common importance tables(macro) clear
assert r(N_draws) == 6 & r(N_converged) == 6
quietly summarize pct if table == "macro" & measure == "gdp_real" & draw > 0
local mq = r(mean)
quietly count if table == "importance" & measure == "gdp_real"
assert r(N) == 3
cge_sensitivity, scenario(_tsd_tariff) draws(60) design(lhs) common seed(3) clear nodisplay
quietly summarize pct if table == "macro" & measure == "gdp_real" & draw > 0
assert abs(`mq' - r(mean)) < 4 * r(sd) / sqrt(60) + 1e-6
* the model is restored
quietly cge_shock tm, value(0)
quietly cge_solve, name(after)

* ---------------------------------------------------------------------
* 6. Errors
* ---------------------------------------------------------------------
capture cge_sensitivity, scenario(_tsd_tariff) draws(5) design(sobol)
assert _rc == 198
capture cge_sensitivity, scenario(_tsd_tariff) draws(5) distribution(lognormal)
assert _rc == 198
