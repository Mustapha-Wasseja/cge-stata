* test_carbon.do -- emissions accounts, carbon pricing and a border levy on
* exports (version 0.53.0; docs/model_spec.md, Section 64), on IFPRI's 2019
* SAM for Malawi shipped with the package, with illustrative emissions, and
* on the SYNTHETIC SAM with nests of value added. Checked against the
* emissions given, against an activity tax that a carbon price on process
* emissions is equivalent to, against a levy whose credit cancels it, and by
* the accounting identities; the exact Jacobian against differences.

version 13.0

local hhds hhdr1 hhdr2 hhdr3 hhdr4 hhdr5 hhdu1 hhdu2 hhdu3 hhdu4 hhdu5
local sigmas sigmava(0.8) sigmaq(2) sigmat(2)

capture program drop _co2_sam
program define _co2_sam
    quietly cge_sam using cge_malawi_sam.csv, clear
    quietly levelsof Code if substr(Code, 1, 1) == "a", local(acts) clean
    quietly levelsof Code if substr(Code, 1, 1) == "c", local(coms) clean
    quietly cge_aggregate, groups(gov: gov dtax) netdiagonal
    quietly cge_balance, nodisplay
    quietly cge_map, activities(`acts') commodities(`coms') factors(flabn flabp flabs flnd fcap) ///
        households(hhdr1 hhdr2 hhdr3 hhdr4 hhdr5 hhdu1 hhdu2 hhdu3 hhdu4 hhdu5 ent) government(gov) ///
        savinv(si) row(row) dirtax(gov) saltax(stax) imptax(mtax) splitmargins(trc)
end
capture program drop _co2_save
program define _co2_save
    args sims file
    quietly cge_report, sims(`sims') tables(all) clear nodisplay
    quietly save `"`file'"', replace
end
capture program drop _co2_compare
program define _co2_compare, rclass
    * the largest relative difference between simulation `2' and a saved report,
    * over the tables they share
    args file
    quietly cge_report, sims(`2') tables(all) clear nodisplay
    rename (base value pct) (b1 v1 p1)
    quietly merge 1:1 sim table measure element using `"`file'"', keep(match)
    quietly gen double d = abs(v1 - value) / max(1, abs(value))
    quietly summarize d if table != "emissions" & !inlist(measure, "tax_carbon", "tax_activity")
    return scalar maxdiff = r(max)
end
capture program drop _co2_get
program define _co2_get, rclass
    * a value of the report of simulation `1': table, measure, element
    args sim table measure element
    preserve
    quietly cge_report, sims(`sim') tables(all) clear nodisplay
    quietly summarize value if table == "`table'" & measure == "`measure'" & element == "`element'"
    return scalar value = r(mean)
    quietly summarize base if table == "`table'" & measure == "`measure'" & element == "`element'"
    return scalar base = r(mean)
    restore
end

* Illustrative emissions in kilotonnes: fuels in chemicals and electricity,
* methane from cattle, nitrous oxide from maize and process CO2 from minerals
matrix E = (900, 0, 0 \ 300, 0, 0 \ 0, 60, 0 \ 0, 0, 4 \ 50, 0, 0)
matrix rownames E = cchem celec acatt amaiz anmet
matrix colnames E = co2 ch4 n2o

* ---------------------------------------------------------------------
* 1. Calibration: the base emissions are those given
* ---------------------------------------------------------------------
_co2_sam
cge_calibrate, `sigmas' emissions(E) gwp(ch4:28 n2o:265) bordershare(ctoba:0.3 csugr:0.5 ccott:0.4)
assert r(max_residual) < 1e-9
cge_shock cprice, value(0)
cge_solve, name(base) tolerance(1e-12)
foreach g in co2 ch4 n2o {
    _co2_get base emissions gas `g'
    local col = colnumb(E, "`g'")
    mata: st_numscalar("etot", colsum(st_matrix("E"))[`col'])
    assert abs(r(base) - scalar(etot)) < 1e-9 * scalar(etot)
}
_co2_get base emissions co2e ""
assert abs(r(base) - (1250 + 28 * 60 + 265 * 4)) < 1e-8
_co2_get base emissions co2e_process ""
assert abs(r(base) - (50 + 28 * 60 + 265 * 4)) < 1e-8
* the total embodied intensity is at least the direct one
quietly cge_parameters, clear
quietly summarize value if parameter == "beps" & element1 == "ctoba"
local direct = r(mean)
_co2_sam
quietly cge_calibrate, `sigmas' emissions(E) gwp(ch4:28 n2o:265) bordershare(ctoba:0.3) embodied(total)
quietly cge_parameters, clear
quietly summarize value if parameter == "beps" & element1 == "ctoba"
assert r(mean) > `direct' & `direct' > 0

* ---------------------------------------------------------------------
* 2. A carbon price: exact derivatives, identities and a smaller footprint
* ---------------------------------------------------------------------
_co2_sam
cge_calibrate, `sigmas' emissions(E) gwp(ch4:28 n2o:265) bordershare(ctoba:0.3 csugr:0.5 ccott:0.4)
cge_shock cprice, value(0.02)
cge_shock bprice, value(0.05)
cge_shock bcredit, value(1)
mata: _cge_jaccheck()
assert r(maxdiff) < 1e-6
mata: _cge_jexall()
assert r(maxdiff) < 1e-6
mata: _cge_jaccheck(1)
assert r(maxdiff) < 1e-6
cge_solve, name(carbon) tolerance(1e-12)
cge_check, sim(carbon)
assert r(failures) == 0
_co2_get carbon emissions co2e ""
assert r(value) < r(base)
local co2e = r(value)
_co2_get carbon emissions carbon_revenue ""
local rev = r(value)
_co2_get carbon emissions carbon_price ""
assert abs(`rev' - r(value) * `co2e') < 1e-9 * `rev'
_co2_get carbon government tax_carbon ""
assert abs(r(value) - `rev') < 1e-9 * `rev'
_co2_get carbon emissions border_levy ""
assert r(value) > 0
* exempting every user removes the carbon price and leaves the base
cge_shock ccover, value(0)
cge_shock ccoverf, value(0)
cge_shock bprice, value(0)
cge_solve, name(exempt) tolerance(1e-12)
_co2_get exempt emissions carbon_revenue ""
assert abs(r(value)) < 1e-12
_co2_get exempt macro gdp_real ""
assert abs(r(value) - r(base)) < 1e-9 * r(base)
* the recycling of revenue through direct taxes, with government savings fixed
cge_shock, reset
cge_closure, government(fixgsav direct)
cge_shock cprice, value(0.02)
cge_solve, name(recycled) tolerance(1e-12)
cge_check, sim(recycled)
assert r(failures) == 0
_co2_get recycled government savings ""
assert abs(r(value) - r(base)) < 1e-9 * abs(r(base))

* ---------------------------------------------------------------------
* 3. Process emissions priced are an activity tax at the solution's price
* ---------------------------------------------------------------------
matrix P = (50)
matrix rownames P = anmet
matrix colnames P = co2
_co2_sam
cge_calibrate, `sigmas' emissions(P)
cge_shock cprice, value(0.3)
cge_solve, name(process) tolerance(1e-12)
tempfile proc
_co2_save process "`proc'"
quietly cge_report, sims(process) variables(PA QA CPI) clear nodisplay
quietly summarize value if measure == "PA" & element == "anmet"
local pa = r(mean)
quietly summarize value if measure == "CPI"
local cpi = r(mean)
quietly cge_parameters, clear
quietly summarize value if parameter == "eca" & element1 == "anmet"
local eca = r(mean)
quietly summarize value if parameter == "ta" & element1 == "anmet"
local ta0 = r(mean)
_co2_sam
cge_calibrate, `sigmas'
cge_shock ta, elements(anmet) value(`=`ta0' + 0.3 * `cpi' * `eca' / `pa'')
cge_solve, name(process) tolerance(1e-12)
_co2_compare "`proc'" process
display "process emissions against an activity tax: " r(maxdiff)
assert r(maxdiff) < 1e-9

* ---------------------------------------------------------------------
* 4. A border levy whose credit cancels it changes nothing
* ---------------------------------------------------------------------
_co2_sam
cge_calibrate, `sigmas' emissions(E) gwp(ch4:28 n2o:265) bordershare(ctoba:0.3 csugr:0.5)
cge_shock cprice, value(0.02)
cge_solve, name(nolevy) tolerance(1e-12)
tempfile nolevy
_co2_save nolevy "`nolevy'"
* with the CPI the numeraire and an exchange rate of one in the base, a levy
* of the domestic price at the solution's exchange rate, fully credited
quietly cge_report, sims(nolevy) variables(EXR CPI) clear nodisplay
quietly summarize value if measure == "EXR"
local exr = r(mean)
quietly summarize value if measure == "CPI"
local cpi = r(mean)
_co2_sam
cge_calibrate, `sigmas' emissions(E) gwp(ch4:28 n2o:265) bordershare(ctoba:0.3 csugr:0.5)
cge_shock cprice, value(0.02)
cge_shock bcredit, value(1)
cge_shock bprice, value(`=0.02 * `cpi' / `exr'')
cge_solve, name(nolevy) tolerance(1e-12)
_co2_compare "`nolevy'" nolevy
assert r(maxdiff) < 1e-9
* without the credit the levy lowers the exports it applies to
cge_shock bcredit, value(0)
cge_solve, name(levy) tolerance(1e-12)
_co2_get levy commodities exports ctoba
local x1 = r(value)
_co2_get nolevy commodities exports ctoba
assert `x1' < r(value)

* ---------------------------------------------------------------------
* 5. Nests of value added: energy substitutes for capital
* ---------------------------------------------------------------------
cge_synthetic, clear nests
quietly cge_sam, labels(account)
cge_map, activities(act_agr act_man act_ser act_ene) commodities(com_agr com_man com_ser com_ene) ///
    factors(lab_hi lab_lo cap) households(hhd) government(gov) savinv(sav) row(row) ///
    dirtax(tax_dir) saltax(tax_sal) imptax(tax_imp) factortax(tax_pay:lab_hi)
matrix N = (40 \ 5)
matrix rownames N = com_ene act_man
matrix colnames N = co2
cge_calibrate, sigmava(0.5 1 1.5 0.8) sigmaq(2) sigmat(2) nests(labour: lab_hi lab_lo, ke: cap com_ene) ///
    sigmanest(labour:1.5 ke:0.4) emissions(N)
cge_shock cprice, value(0.5)
mata: _cge_jexall()
assert r(maxdiff) < 1e-6
cge_solve, name(nest) tolerance(1e-12)
cge_check, sim(nest)
assert r(failures) == 0
_co2_get nest emissions co2e_intermediate ""
assert r(value) < r(base)
* saved and loaded, the model solves to the same point
tempfile mdl
cge_save using "`mdl'", replace
tempfile nest
_co2_save nest "`nest'"
cge_use using "`mdl'"
cge_solve, name(nest) tolerance(1e-12)
_co2_compare "`nest'" nest
assert r(maxdiff) < 1e-12

* ---------------------------------------------------------------------
* 6. Errors
* ---------------------------------------------------------------------
_co2_sam
matrix B = (1)
matrix rownames B = nosuch
matrix colnames B = co2
capture cge_calibrate, `sigmas' emissions(B)
assert _rc == 198
capture cge_calibrate, `sigmas' emissions(E) bordershare(cnmet:0.5)
assert _rc == 459
capture cge_calibrate, `sigmas' emissions(E) gwp(ch4)
assert _rc == 198
capture cge_calibrate, `sigmas' gwp(ch4:28)
assert _rc == 198
capture cge_calibrate, `sigmas' emissions(E) embodied(indirect)
assert _rc == 198
quietly cge_calibrate, `sigmas'
capture cge_shock cprice, value(0.1)
assert _rc == 459
quietly cge_calibrate, `sigmas' emissions(E)
capture cge_shock ccover, value(2)
assert _rc == 198
