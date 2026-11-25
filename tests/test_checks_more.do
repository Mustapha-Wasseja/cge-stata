* test_checks_more.do -- checks of a simulation (version 0.56.0;
* docs/model_spec.md, Section 67): path independence, reversal, the exact
* Jacobian at the solution and a save-and-use round trip pass for the
* standard model, for one with nests, emissions and a carbon price, and with
* all(); they catch a stored solution that is not one; another closure skips
* the path checks; errors.

version 13.0

local stdmap activities(act_agr act_man act_ser) commodities(com_agr com_man com_ser) ///
    factors(lab cap) households(hhd) government(gov) savinv(sav) row(row)          ///
    dirtax(tax_dir) saltax(tax_sal) imptax(tax_imp)
local sigmas sigmava(0.8) sigmaq(2) sigmat(2)

* ---------------------------------------------------------------------
* 1. The standard model: tariff removal and a fall in world import prices
* ---------------------------------------------------------------------
cge_synthetic, clear
quietly cge_sam, labels(account)
quietly cge_map, `stdmap'
quietly cge_calibrate, `sigmas'
cge_shock tm, value(0)
cge_shock pwm, scale(0.8)
cge_solve, name(trade) tolerance(1e-12)
cge_check, sim(trade) steps(5) reverse jacobian roundtrip
assert r(failures) == 0

* ---------------------------------------------------------------------
* 2. Nests of value added, emissions and a carbon price, with all()
* ---------------------------------------------------------------------
cge_synthetic, clear nests
quietly cge_sam, labels(account)
quietly cge_map, activities(act_agr act_man act_ser act_ene) commodities(com_agr com_man com_ser com_ene) ///
    factors(lab_hi lab_lo cap) households(hhd) government(gov) savinv(sav) row(row) ///
    dirtax(tax_dir) saltax(tax_sal) imptax(tax_imp) factortax(tax_pay:lab_hi)
matrix N = (40 \ 5)
matrix rownames N = com_ene act_man
matrix colnames N = co2
quietly cge_calibrate, sigmava(0.5 1 1.5 0.8) sigmaq(2) sigmat(2) nests(labour: lab_hi lab_lo, ke: cap com_ene) ///
    sigmanest(labour:1.5 ke:0.4) emissions(N)
cge_shock cprice, value(0.5)
cge_solve, name(carbon) tolerance(1e-12)
cge_check, sim(carbon) all
assert r(failures) == 0

* ---------------------------------------------------------------------
* 3. A stored solution that is not a solution is caught
* ---------------------------------------------------------------------
capture mata: mata drop _tcm_spoil()
mata:
void _tcm_spoil()
{
    struct cge_model scalar M
    real scalar k
    M = _cge_load()
    k = _cge_vpos(M, _cge_vidx(M, "QA"))[1]
    M.simx[k, 1] = M.simx[k, 1] * 1.01
    _cge_store(M)
}
end
mata: _tcm_spoil()
capture noisily cge_check, sim(carbon) steps(3) roundtrip
assert _rc == 9
assert r(failures) >= 2

* ---------------------------------------------------------------------
* 4. Another closure: the path checks are skipped, the Jacobian checked
* ---------------------------------------------------------------------
cge_synthetic, clear
quietly cge_sam, labels(account)
quietly cge_map, `stdmap'
quietly cge_calibrate, `sigmas'
cge_shock tm, value(0)
cge_solve, name(notariff) tolerance(1e-12)
cge_closure, external(fixexr)
cge_check, sim(notariff) steps(3) reverse jacobian
assert r(failures) == 0

* ---------------------------------------------------------------------
* 5. Errors
* ---------------------------------------------------------------------
capture cge_check, steps(1)
assert _rc == 198
quietly cge_calibrate, `sigmas'
capture cge_check, reverse
assert _rc == 459
