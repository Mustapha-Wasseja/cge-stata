* test_elas_estimate.do -- estimating elasticities and their uncertainty in
* sensitivity analysis (version 0.55.0; docs/model_spec.md, Section 66): the
* estimates of cge_elasticities estimate against Stata's own estimators on
* the same log ratios (OLS, fixed effects, Newey-West, 2SLS, partial
* adjustment); standard errors of library entries stored as a matrix;
* quadrature and Latin hypercube draws of the elasticities with those
* relative standard errors; errors.

version 13.0

local stdmap activities(act_agr act_man act_ser) commodities(com_agr com_man com_ser) ///
    factors(lab cap) households(hhd) government(gov) savinv(sav) row(row)          ///
    dirtax(tax_dir) saltax(tax_sal) imptax(tax_imp)
local sigmas sigmava(0.8) sigmaq(2) sigmat(2)

* ---------------------------------------------------------------------
* 1. Simulated series: imports and domestic goods with an Armington
*    elasticity of 1.6, exports and domestic sales with a CET of 0.9
* ---------------------------------------------------------------------
clear
set seed 2026
set obs 120
generate t = _n
generate id = 1 + mod(_n - 1, 4)
generate z = rnormal()
generate pm = exp(0.3 * rnormal() + 0.2 * z)
generate pd = exp(0.3 * rnormal())
generate qd = exp(rnormal())
generate qm = qd * (pd / pm)^1.6 * exp(0.1 * rnormal() + 0.05 * id)
generate pe = exp(0.2 * rnormal())
generate qe = qd * (pe / pd)^0.9 * exp(0.1 * rnormal())
generate double lrq = ln(qm / qd)
generate double lrp = ln(pd / pm)

cge_elasticities estimate, type(armington) quantities(qm qd) prices(pm pd) element(com_man)
assert r(N) == 120 & "`r(type)'" == "q" & "`r(element)'" == "com_man"
local b = r(value)
local s = r(se)
assert abs(`b' - 1.6) < 0.1
quietly regress lrq lrp, vce(robust)
assert reldif(`b', _b[lrp]) < 1e-12
assert reldif(`s', _se[lrp]) < 1e-12
* CET: relative supply rises with the relative price
cge_elasticities estimate, type(cet) quantities(qe qd) prices(pe pd)
local b = r(value)
generate double lre = ln(qe / qd)
generate double lpe = ln(pe / pd)
quietly regress lre lpe, vce(robust)
assert reldif(`b', _b[lpe]) < 1e-12
* fixed effects of a panel, clustered by panel
cge_elasticities estimate, type(armington) quantities(qm qd) prices(pm pd) panel(id)
local b = r(value)
local s = r(se)
quietly areg lrq lrp, absorb(id) vce(cluster id)
assert reldif(`b', _b[lrp]) < 1e-12 & reldif(`s', _se[lrp]) < 1e-12
* Newey-West standard errors and partial adjustment, with tsset data
tsset t
cge_elasticities estimate, type(armington) quantities(qm qd) prices(pm pd) hac(2)
local s = r(se)
quietly newey lrq lrp, lag(2)
assert reldif(`s', _se[lrp]) < 1e-12
cge_elasticities estimate, type(armington) quantities(qm qd) prices(pm pd) dynamic
local lr = r(value)
local lrse = r(se)
local rho = r(rho)
quietly regress lrq lrp L.lrq, vce(robust)
assert reldif(`lr', _b[lrp] / (1 - _b[L.lrq])) < 1e-12
assert reldif(`rho', _b[L.lrq]) < 1e-12
quietly nlcom _b[lrp] / (1 - _b[L.lrq])
matrix V = r(V)
assert reldif(`lrse', sqrt(V[1, 1])) < 1e-10
* instruments
cge_elasticities estimate, type(armington) quantities(qm qd) prices(pm pd) iv(z)
local b = r(value)
assert r(F_first) > 10
quietly ivregress 2sls lrq (lrp = z), vce(robust)
assert reldif(`b', _b[lrp]) < 1e-12
* stored: one row per element, replaced when estimated again
capture matrix drop U
cge_elasticities estimate, type(armington) quantities(qm qd) prices(pm pd) element(com_man) store(U)
cge_elasticities estimate, type(cet) quantities(qe qd) prices(pe pd) store(U)
cge_elasticities estimate, type(armington) quantities(qm qd) prices(pm pd) element(com_man) panel(id) store(U)
local bp = r(value)
local sp = r(se)
* the row of com_man is replaced, and moves after the others
assert rowsof(U) == 2 & colsof(U) == 2
local rn : rownames U
local re : roweq U
assert "`re'" == "t q" & "`rn'" == "* com_man"
assert reldif(U[2, 1], `bp') < 1e-12 & reldif(U[2, 2], `sp') < 1e-12

* ---------------------------------------------------------------------
* 2. Standard errors of library entries, stored for the model's elements
* ---------------------------------------------------------------------
cge_synthetic, clear
quietly cge_sam, labels(account)
quietly cge_map, `stdmap'
capture matrix drop L
cge_elasticities sigmaq, country(TGO) values uncertainty(L)
cge_elasticities sigmat, country(TGO) values uncertainty(L)
assert rowsof(L) == 6
assert abs(L[1, 1] - 0.620) < 1e-12 & abs(L[1, 2] - 0.061) < 1e-12
assert abs(L[4, 2] - 0.257) < 1e-12

* ---------------------------------------------------------------------
* 3. Draws with those relative standard errors
* ---------------------------------------------------------------------
quietly cge_calibrate, `sigmas'
capture program drop _tee_tariff
program define _tee_tariff
    cge_shock tm, value(0)
end
* quadrature, one factor per type: the factors of sigmaq have standard
* deviation 0.061 / 0.620 and those of sigmat 0.257 / 0.542 exactly; sigmava
* keeps the uniform spread
cge_sensitivity, scenario(_tee_tariff) draws(1) design(quadrature) common uncertainty(L) clear
assert r(N_draws) == 6
foreach p in sigmaq sigmat sigmava {
    quietly summarize value if table == "elasticity" & measure == "`p'" & element == cond("`p'" == "sigmava", "act_man", "com_man") & draw == 0
    local c = r(mean)
    quietly generate double f_`p' = value / `c' if table == "elasticity" & measure == "`p'" & ///
        element == cond("`p'" == "sigmava", "act_man", "com_man") & draw > 0
    quietly summarize f_`p'
    local m_`p' = r(mean)
    quietly generate double d_`p' = (f_`p' - 1)^2
    quietly summarize d_`p'
    local s_`p' = sqrt(r(mean))
}
assert abs(`m_sigmaq' - 1) < 1e-12 & abs(`s_sigmaq' - 0.061 / 0.620) < 1e-12
assert abs(`s_sigmat' - 0.257 / 0.542) < 1e-12
assert abs(`s_sigmava' - 0.5 / sqrt(3)) < 1e-12
* Latin hypercube with the standard error of one element: normal for it
matrix O = (2, 0.5)
matrix rownames O = q:com_agr
matrix colnames O = value se
quietly cge_calibrate, `sigmas'
cge_sensitivity, scenario(_tee_tariff) draws(300) design(lhs) uncertainty(O) vary(q) seed(5) clear nodisplay
quietly summarize value if table == "elasticity" & measure == "sigmaq" & element == "com_agr" & draw > 0
assert abs(r(mean) / 2 - 1) < 0.02 & abs(r(sd) / 2 - 0.25) < 0.02

* ---------------------------------------------------------------------
* 4. Errors
* ---------------------------------------------------------------------
capture cge_sensitivity, scenario(_tee_tariff) draws(5) uncertainty(nosuchmatrix)
assert _rc == 111
matrix B = (2, 0.5)
matrix rownames B = q:nosuch
capture cge_sensitivity, scenario(_tee_tariff) draws(5) uncertainty(B)
assert _rc == 111
matrix B = (2, 0.5)
matrix rownames B = q:com_agr
capture cge_sensitivity, scenario(_tee_tariff) draws(5) vary(va) uncertainty(B)
assert _rc == 459
capture cge_elasticities sigmaq, country(TGO) uncertainty(L)
assert _rc == 198
clear
set obs 10
generate qa = _n
generate qb = 1
generate pa = 1
generate pb = 1
capture cge_elasticities estimate, type(other) quantities(qa qb) prices(pa pb)
assert _rc == 198
capture cge_elasticities estimate, type(armington) quantities(qa qb) prices(pa pb) dynamic
assert _rc == 459
replace qb = 0 in 1
capture cge_elasticities estimate, type(armington) quantities(qa qb) prices(pa pb)
assert _rc == 411
