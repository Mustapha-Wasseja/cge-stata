* test_conventions.do -- margins split by market and factor income paid abroad
* (version 0.52.0; docs/model_spec.md, Section 63), on IFPRI's 2019 SAM for
* Malawi shipped with the package. The splits are checked against SAMs split
* in this file, mapped with the margin accounts by market of version 0.3.2;
* payments abroad against their definition, the solution's own values.

version 13.0

local hhds hhdr1 hhdr2 hhdr3 hhdr4 hhdr5 hhdu1 hhdu2 hhdu3 hhdu4 hhdu5
local sigmas sigmava(0.8) sigmaq(2) sigmat(2)

capture program drop _conv_save
program define _conv_save
    * the report of the simulations named, saved to a file
    args sims file
    quietly cge_report, sims(`sims') tables(all) clear nodisplay
    quietly save `"`file'"', replace
end
capture program drop _conv_compare
program define _conv_compare, rclass
    * the largest difference between the report in memory and that in a file
    args file
    quietly cge_report, sims(`2') tables(all) clear nodisplay
    rename (base value pct) (b1 v1 p1)
    quietly merge 1:1 sim table measure element using `"`file'"'
    quietly count if _merge != 3
    return scalar unmatched = r(N)
    quietly gen double d = max(abs(v1 - value) / max(1, abs(value)), abs(b1 - base) / max(1, abs(base)))
    quietly summarize d
    return scalar maxdiff = r(max)
end

* The Malawi SAM with government and direct taxes merged, balanced
capture program drop _conv_sam
program define _conv_sam
    args groups
    quietly cge_sam using cge_malawi_sam.csv, clear
    quietly levelsof Code if substr(Code, 1, 1) == "a" & Code != "abeve", local(acts) clean
    quietly levelsof Code if substr(Code, 1, 1) == "c" & Code != "cbeve", local(coms) clean
    if "`groups'" == "" {
        quietly levelsof Code if substr(Code, 1, 1) == "a", local(acts) clean
        quietly levelsof Code if substr(Code, 1, 1) == "c", local(coms) clean
    }
    c_local acts `acts'
    c_local coms `coms'
    quietly cge_aggregate, groups(gov: gov dtax`groups') netdiagonal
    quietly cge_balance, nodisplay
end

* ---------------------------------------------------------------------
* 1. Margins split across domestic sales, imports and exports
* ---------------------------------------------------------------------
_conv_sam
local map activities(`acts') commodities(`coms') factors(flabn flabp flabs flnd fcap) ///
    households(`hhds' ent) government(gov) savinv(si) row(row) dirtax(gov) saltax(stax) imptax(mtax)
* With one margin account, beverages, whose exports exceed their output,
* draw their exports from composite supply
cge_map, `map' marginaccounts(trc)
cge_calibrate, `sigmas'
quietly cge_parameters, clear
quietly count if parameter == "qer" & element1 == "cbeve" & value > 0
assert r(N) == 1
* Split, the margins on exports bring them within output
_conv_sam
cge_map, `map' splitmargins(trc)
cge_calibrate, `sigmas'
assert r(max_residual) < 1e-9
quietly cge_parameters, clear
quietly count if parameter == "qer" & value > 0
assert r(N) == 0
mata: _cge_jaccheck()
assert r(maxdiff) < 1e-6
mata: _cge_jexall()
assert r(maxdiff) < 1e-6
cge_shock tm, value(0)
cge_solve, name(notariff) tolerance(1e-12)
cge_check, sim(notariff)
assert r(failures) == 0
tempfile split3
_conv_save notariff "`split3'"

* The same split made in this file: one rate per unit of value before
* margins, the rate over output plus imports including tariffs, exports at
* producer prices their f.o.b. value over one plus the rate
_conv_sam
quietly cge_samexport, clear
capture mata: mata drop _cv_pos()
mata:
real scalar _cv_pos(string colvector L, string scalar s)
{
    return(selectindex(L :== s))
}
L = st_sdata(., "account")
S = st_data(., L')
n = rows(L)
A = selectindex(substr(L, 1, 1) :== "a")
C = selectindex(substr(L, 1, 1) :== "c")
t = _cv_pos(L, "trc"); rw = _cv_pos(L, "row"); mt = _cv_pos(L, "mtax")
qx = colsum(S[A, C])'
fob = S[C, rw]
qmv = S[rw, C]' + S[mt, C]'
mg = S[t, C]'
r = mg :/ (qx + qmv)
qep = fob :/ (1 :+ r)
md = r :* (qx - qep)
mm = r :* qmv
me = fob - qep
assert(min(qx - qep) > 0)
tot = sum(mg)
T = (S, J(n, 3, 0)) \ J(3, n + 3, 0)
T[n + 1, C'] = md'
T[n + 2, C'] = mm'
T[n + 3, C'] = me'
T[t, C'] = J(1, rows(C), 0)
T[|1, n + 1 \ n, n + 1|] = S[., t] * sum(md) / tot
T[|1, n + 2 \ n, n + 2|] = S[., t] * sum(mm) / tot
T[|1, n + 3 \ n, n + 3|] = S[., t] * sum(me) / tot
T[., t] = J(n + 3, 1, 0)
L3 = L \ "trcd" \ "trcm" \ "trce"
keep = selectindex(L3 :!= "trc")
T = T[keep, keep]
L3 = L3[keep]
st_dropvar(.)
st_addobs(rows(L3) - st_nobs())
(void) st_addvar("str8", "account")
st_sstore(., "account", L3)
(void) st_addvar("double", L3')
st_store(., L3', T)
end
quietly cge_sam, labels(account)
cge_map, `map' domesticmargins(trcd) importmargins(trcm) exportmargins(trce)
cge_calibrate, `sigmas'
cge_shock tm, value(0)
cge_solve, name(notariff) tolerance(1e-12)
_conv_compare "`split3'" notariff
assert r(unmatched) == 0
assert r(maxdiff) < 1e-9

* ---------------------------------------------------------------------
* 2. Domestic sales and imports only, against a SAM split in this file
* ---------------------------------------------------------------------
_conv_sam ", afood: afood abeve, cfood: cfood cbeve"
local map2 activities(`acts') commodities(`coms') factors(flabn flabp flabs flnd fcap) ///
    households(`hhds' ent) government(gov) savinv(si) row(row) dirtax(gov) saltax(stax) imptax(mtax)
cge_map, `map2' splitmargins(trc) splitmarkets(domestic imports)
cge_calibrate, `sigmas'
cge_shock ad, elements(amaiz) scale(1.1)
cge_solve, name(maize) tolerance(1e-12)
tempfile split2
_conv_save maize "`split2'"
_conv_sam ", afood: afood abeve, cfood: cfood cbeve"
quietly cge_samexport, clear
mata:
L = st_sdata(., "account")
S = st_data(., L')
n = rows(L)
A = selectindex(substr(L, 1, 1) :== "a")
C = selectindex(substr(L, 1, 1) :== "c")
t = _cv_pos(L, "trc"); rw = _cv_pos(L, "row"); mt = _cv_pos(L, "mtax")
qd = colsum(S[A, C])' - S[C, rw]
qmv = S[rw, C]' + S[mt, C]'
mg = S[t, C]'
md = mg :* qd :/ (qd + qmv)
mm = mg - md
tot = sum(mg)
T = (S, J(n, 2, 0)) \ J(2, n + 2, 0)
T[n + 1, C'] = md'
T[n + 2, C'] = mm'
T[|1, n + 1 \ n, n + 1|] = S[., t] * sum(md) / tot
T[|1, n + 2 \ n, n + 2|] = S[., t] * sum(mm) / tot
L2 = L \ "trcd" \ "trcm"
keep = selectindex(L2 :!= "trc")
T = T[keep, keep]
L2 = L2[keep]
st_dropvar(.)
st_addobs(rows(L2) - st_nobs())
(void) st_addvar("str8", "account")
st_sstore(., "account", L2)
(void) st_addvar("double", L2')
st_store(., L2', T)
end
quietly cge_sam, labels(account)
cge_map, `map2' domesticmargins(trcd) importmargins(trcm)
cge_calibrate, `sigmas'
cge_shock ad, elements(amaiz) scale(1.1)
cge_solve, name(maize) tolerance(1e-12)
_conv_compare "`split2'" maize
assert r(unmatched) == 0
assert r(maxdiff) < 1e-9

* A template records the split, and mapping from it gives the same model
_conv_sam ", afood: afood abeve, cfood: cfood cbeve"
quietly cge_map, `map2' splitmargins(trc) splitmarkets(domestic imports)
tempfile tmpl
cge_template using "`tmpl'.csv", replace
preserve
quietly import delimited using "`tmpl'.csv", clear varnames(1) stringcols(_all)
quietly count if account == "trc" & role == "splitmargins"
assert r(N) == 1
quietly count if strpos(account, "_trc")
assert r(N) == 0
restore
cge_map using "`tmpl'.csv", splitmarkets(domestic imports)
cge_calibrate, `sigmas'
cge_shock ad, elements(amaiz) scale(1.1)
cge_solve, name(maize) tolerance(1e-12)
* (households in the order of the SAM, so the solver takes another path)
_conv_compare "`split2'" maize
display "template: largest difference " r(maxdiff)
assert r(maxdiff) < 1e-9

* ---------------------------------------------------------------------
* 3. Factor income paid abroad
* ---------------------------------------------------------------------
_conv_sam
* The default, factorabroad(share) and a weight of one are the same model
cge_map, `map' splitmargins(trc)
cge_calibrate, `sigmas'
cge_shock ad, elements(amaiz) scale(1.1)
cge_solve, name(maize) tolerance(1e-12)
tempfile share
_conv_save maize "`share'"
foreach spec in share 1 "fcap:share flabn:1" {
    quietly cge_calibrate, `sigmas' factorabroad(`spec')
    cge_shock ad, elements(amaiz) scale(1.1)
    quietly cge_solve, name(maize) tolerance(1e-12)
    _conv_compare "`share'" maize
    assert r(maxdiff) < 1e-12
}
* Capital's payments fixed in foreign currency, half of unskilled labour's
cge_calibrate, `sigmas' factorabroad(fcap:foreign flabn:0.5)
mata: _cge_jaccheck()
assert r(maxdiff) < 1e-6
mata: _cge_jexall()
assert r(maxdiff) < 1e-6
quietly cge_parameters, clear
quietly summarize value if parameter == "frow" & element1 == "fcap"
local Bcap = r(mean)
quietly summarize value if parameter == "frow" & element1 == "flabn"
local Hlab = r(mean)
quietly summarize value if parameter == "frow" & element1 == "flabs"
assert r(mean) == 0
cge_shock ad, elements(amaiz) scale(1.1)
cge_shock tm, value(0)
cge_solve, name(both) tolerance(1e-12)
mata: _cge_jaccheck(1)
assert r(maxdiff) < 1e-6
quietly cge_report, sims(both) variables(YIF YF EXR) clear nodisplay
quietly summarize value if measure == "EXR"
local exr = r(mean)
assert abs(`exr' - 1) > 1e-3
* capital: the payments abroad over the exchange rate are those of the base
quietly summarize value if measure == "YIF" & element == "row.fcap"
assert abs(r(mean) / `exr' - `Bcap') < 1e-9 * `Bcap'
quietly summarize base if measure == "YIF" & element == "row.fcap"
assert abs(r(mean) - `Bcap') < 1e-9 * `Bcap'
* unskilled labour: half fixed in foreign currency, half a share of income
quietly summarize base if measure == "YIF" & element == "row.flabn"
local B = r(mean)
assert abs(`Hlab' - 0.5 * `B') < 1e-12 * `B'
quietly summarize base if measure == "YF" & element == "flabn"
local Y0 = r(mean)
quietly summarize value if measure == "YF" & element == "flabn"
local Y1 = r(mean)
quietly summarize value if measure == "YIF" & element == "row.flabn"
local expect = 0.5 * `B' / (`Y0' - `Hlab') * (`Y1' - `Hlab' * `exr') + `Hlab' * `exr'
assert abs(r(mean) - `expect') < 1e-9 * `B'
* households keep their shares of the income left after payments abroad
quietly summarize base if measure == "YIF" & element == "hhdr1.flabn"
local h0 = r(mean)
quietly summarize value if measure == "YIF" & element == "hhdr1.flabn"
assert abs(r(mean) - `h0' / (`Y0' - `Hlab') * (`Y1' - `Hlab' * `exr')) < 1e-9 * `h0'
* frow is a shockable parameter in foreign currency
cge_shock frow, elements(fcap) scale(1.2)
cge_solve, name(repatriation) tolerance(1e-12)
cge_check, sim(repatriation)
assert r(failures) == 0

* ---------------------------------------------------------------------
* 4. Errors
* ---------------------------------------------------------------------
_conv_sam
capture cge_map, `map' marginaccounts(trc) splitmargins(trc)
assert _rc == 198
capture cge_map, `map' splitmargins(trc) splitmarkets(exports)
assert _rc == 198
capture cge_map, `map' splitmargins(trc) splitmarkets(retail)
assert _rc == 198
quietly cge_map, `map' splitmargins(trc)
capture cge_calibrate, `sigmas' factorabroad(fixed)
assert _rc == 198
capture cge_calibrate, `sigmas' factorabroad(fcap:1.5)
assert _rc == 198
capture cge_calibrate, `sigmas' factorabroad(land:foreign)
assert _rc == 198
