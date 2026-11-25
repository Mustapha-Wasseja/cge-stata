* test_document.do -- a document of the model, cge_report, document() (version
* 0.57.0; docs/model_spec.md, Section 68): in Markdown and HTML, for the
* Malawi SAM shipped with the package with split margins, emissions and two
* simulations; its accounts, settings, shocks and results against the model
* and cge_report; errors.

version 13.0

capture program drop _tdoc_num
program define _tdoc_num
    * the number `2' as the document writes it, in local `1' of the caller
    args name v
    if `v' == 0 local s 0
    else if abs(`v') >= 1e6 | abs(`v') < 1e-3 {
        local s = strtrim(string(`v', "%12.4g"))
        if substr("`s'", 1, 1) == "." local s = "0`s'"
        if substr("`s'", 1, 2) == "-." local s = "-0" + substr("`s'", 2, .)
    }
    else local s = strtrim(string(`v', "%14.4f"))
    c_local `name' `s'
end
capture program drop _tdoc_has
program define _tdoc_has
    * asserts that file `1' contains the text `2'
    args file text
    mata: st_numscalar("tdoc_n", sum(strpos(cat(st_local("file")), st_local("text")) :> 0))
    if scalar(tdoc_n) == 0 {
        display as error `"`file' does not contain: `text'"'
        exit 9
    }
end

quietly cge_sam using cge_malawi_sam.csv, clear
quietly levelsof Code if substr(Code, 1, 1) == "a", local(acts) clean
quietly levelsof Code if substr(Code, 1, 1) == "c", local(coms) clean
quietly cge_aggregate, groups(gov: gov dtax) netdiagonal
quietly cge_balance, nodisplay
quietly cge_map, activities(`acts') commodities(`coms') factors(flabn flabp flabs flnd fcap) ///
    households(hhdr1 hhdr2 hhdr3 hhdr4 hhdr5 hhdu1 hhdu2 hhdu3 hhdu4 hhdu5 ent) government(gov) ///
    savinv(si) row(row) dirtax(gov) saltax(stax) imptax(mtax) splitmargins(trc)
matrix E = (900, 0 \ 300, 0 \ 0, 60)
matrix rownames E = cchem celec acatt
matrix colnames E = co2 ch4
quietly cge_calibrate, sigmava(0.8) sigmaq(2) sigmat(2) emissions(E) gwp(ch4:28) factorabroad(fcap:foreign)
cge_shock cprice, value(0.02)
cge_shock ccover, elements(acatt) value(0)
cge_solve, name(carbon)
cge_shock, reset
cge_shock tm, value(0)
cge_solve, name(notariff)

tempfile f
local md "`f'.md"
local html "`f'.html"
* the files of an earlier run with the same temporary name
capture erase "`md'"
capture erase "`html'"
cge_report, sims(carbon notariff) document(`md')
assert "`r(document)'" == "`md'"
confirm file "`md'"
_tdoc_has "`md'" "# Model documentation"
_tdoc_has "`md'" "## Roles of the accounts"
_tdoc_has "`md'" "_trc_dom, _trc_imp, _trc_exp"
_tdoc_has "`md'" "Emissions accounts: gases co2, ch4"
_tdoc_has "`md'" "factorabroad(fcap:foreign)"
_tdoc_has "`md'" "| cprice |  | 0 | 0.0200 |"
_tdoc_has "`md'" "| ccover | acatt | 1.0000 | 0 |"
_tdoc_has "`md'" "Simulation notariff: closure flexexr flexgsav savings cpi"
* the results are those of cge_report
quietly cge_report, sims(carbon notariff) clear nodisplay
quietly summarize pct if sim == "notariff" & table == "macro" & measure == "gdp_real"
_tdoc_num g r(mean)
quietly summarize pct if sim == "carbon" & table == "macro" & measure == "gdp_real"
_tdoc_num c r(mean)
quietly summarize base if sim == "carbon" & table == "macro" & measure == "gdp_real"
_tdoc_num b r(mean)
_tdoc_has "`md'" "| gdp_real |  | `b' | `c' | `g' |"
* HTML
cge_report, sims(carbon) document(`html')
_tdoc_has "`html'" "<h2>Results</h2>"
_tdoc_has "`html'" "<table>"
_tdoc_has "`html'" "<td>cprice</td>"
* errors
capture cge_report, document(`md')
assert _rc == 602
cge_report, document(`md', replace)
capture cge_report, document(`f'.docx)
assert _rc == 198
capture cge_report, document(`md', overwrite)
assert _rc == 198
capture erase "`md'"
capture erase "`html'"
