* test_samtools_more.do -- SAM tools of version 0.58.0 (docs/sam_tools.md,
* Sections 1, 2, 5, 8 and 9; docs/model_spec.md, Section 69): reliability
* weights in balancing, against the optimality conditions of the weighted
* measure and a generalised least-squares solution computed here; GAMS files
* written here by hand as lists of data, tables and assignments, and the
* round trip through cge_samexport; the comparison with a benchmark SAM,
* against measures computed here from its saved cells; synthetic SAMs of any
* size.

version 13.0

_cge_load
capture mata: mata drop _tsm_S0()
capture mata: mata drop _tsm_L()
mata:
real matrix _tsm_S0()
{
    struct cge_model scalar M
    M = _cge_load()
    return(M.S0)
}
string colvector _tsm_L()
{
    struct cge_model scalar M
    M = _cge_load()
    return(M.labels0)
}
end

* =====================================================================
* 1. Reliability weights in balancing
* =====================================================================
quietly cge_synthetic, clear unbalanced
quietly cge_sam, labels(account)
mata: S0 = _tsm_S0()
mata: L = _tsm_L()
quietly cge_balance, nodisplay
mata: Xr = _tsm_S0()
* RAS with equal weights, solved by Newton's method, is RAS
quietly cge_sam, labels(account)
quietly cge_balance, nodisplay reliability(*:*=1)
assert "`r(weights)'" == "reliability"
assert "`r(method)'" == "ras"
mata: st_numscalar("tsm_d", max(abs(Xr - _tsm_S0())) / max(abs(Xr)))
assert scalar(tsm_d) < 1e-8
* and cross entropy with equal weights is cross entropy
quietly cge_sam, labels(account)
quietly cge_balance, method(ce) nodisplay
assert "`r(weights)'" == ""
mata: Xc = _tsm_S0()
quietly cge_sam, labels(account)
quietly cge_balance, method(ce) nodisplay reliability(*:*=1)
mata: st_numscalar("tsm_d", max(abs(Xc - _tsm_S0())) / max(abs(Xc)))
assert scalar(tsm_d) < 1e-12

* The optimality conditions of weighted RAS: w ln(x / x0) is the sum of a
* row and a column effect, for every cell that may change; later items
* override earlier ones, and names may hold wildcards
quietly cge_sam, labels(account)
quietly cge_balance, nodisplay reliability(hhd:*=10 com_*:hhd=0.5 *:row=4)
mata:
X = _tsm_S0()
n = rows(L)
W = J(n, n, 1)
ih = selectindex(L :== "hhd")
ic = selectindex(strmatch(L, "com_*"))
W[ih, .] = J(1, n, 10)
W[ic, ih] = J(rows(ic), 1, 0.5)
W[., selectindex(L :== "row")] = J(n, 1, 4)
Z = J(0, 3, .)
for (i = 1; i <= n; i++) {
    for (j = 1; j <= n; j++) {
        if (S0[i, j] != 0) Z = Z \ (i, j, sign(S0[i, j]) * W[i, j] * ln(X[i, j] / S0[i, j]))
    }
}
st_matrix("tsm_Z", Z)
st_numscalar("tsm_bal", max(abs(rowsum(X) - colsum(X)')) / max(abs(X)))
end
assert scalar(tsm_bal) < 1e-10
preserve
quietly {
    clear
    svmat double tsm_Z
    regress tsm_Z3 i.tsm_Z1 i.tsm_Z2
    predict double e, residuals
    summarize e
}
assert max(abs(r(min)), abs(r(max))) < 1e-9
restore

* More reliable cells change less: with the row of hhd reliable, its
* column takes more of the balancing of hhd
mata: nz = selectindex(S0[ih, .] :!= 0)
mata: nc = selectindex(S0[., ih] :!= 0)
mata: st_numscalar("tsm_a1", mean(abs(ln(Xc[ih, nz] :/ S0[ih, nz]))'))
mata: st_numscalar("tsm_c1", mean(abs(ln(Xc[nc, ih] :/ S0[nc, ih]))))
quietly cge_sam, labels(account)
quietly cge_balance, method(ce) nodisplay reliability(hhd:*=20)
mata: X = _tsm_S0()
mata: st_numscalar("tsm_a2", mean(abs(ln(X[ih, nz] :/ S0[ih, nz]))'))
mata: st_numscalar("tsm_c2", mean(abs(ln(X[nc, ih] :/ S0[nc, ih]))))
display as text "mean absolute log change of the row of hhd: " as result scalar(tsm_a1) as text " without weights, " ///
    as result scalar(tsm_a2) as text " with weight 20; of its column " as result scalar(tsm_c1) as text " and " as result scalar(tsm_c2)
assert scalar(tsm_a2) < 0.5 * scalar(tsm_a1)
assert scalar(tsm_c2) > scalar(tsm_c1)

* Relative standard errors give the weights 1 / (se^2 |x0|): the same
* solution as those weights given cell by cell
quietly cge_sam, labels(account)
quietly cge_balance, method(ce) nodisplay errors(*:*=0.05 hhd:*=0.01 com_*:hhd=0.2)
assert "`r(weights)'" == "errors"
mata:
Xe = _tsm_S0()
sig = J(n, n, 0.05)
sig[ih, .] = J(1, n, 0.01)
sig[ic, ih] = J(rows(ic), 1, 0.2)
spec = ""
for (i = 1; i <= n; i++) {
    for (j = 1; j <= n; j++) {
        if (S0[i, j] != 0) spec = spec + " " + L[i] + ":" + L[j] + "=" + strtrim(strofreal(1 / (sig[i, j]^2 * abs(S0[i, j])), "%21.0g"))
    }
}
st_local("spec", spec)
end
quietly cge_sam, labels(account)
quietly cge_balance, method(ce) nodisplay reliability(`spec')
mata: st_numscalar("tsm_d", max(abs(Xe - _tsm_S0())) / max(abs(Xe)))
assert scalar(tsm_d) < 1e-9

* Near a balanced SAM the weighted measure is generalised least squares:
* x = x0 - V A' (A V A')^+ A x0, V the variances (se x0)^2, A the balances
quietly cge_synthetic, clear institutions
quietly cge_sam, labels(account)
mata:
B = _tsm_S0()
LB = _tsm_L()
n = rows(B)
P = B :* (1 :+ 1e-4 :* sin((1::n) * (1..n)))
_cge_sam_start(LB, P, 0, "Perturbed SAM")
end
quietly cge_balance, method(ce) nodisplay errors(*:*=0.05 hhd:*=0.01)
mata:
X = _tsm_S0()
idx = selectindex(vec(P :!= 0))
v = vec(P)
x0 = v[idx]
sig = J(n, n, 0.05)
sig[selectindex(LB :== "hhd"), .] = J(1, n, 0.01)
v = vec(sig)
s = v[idx]
m = rows(idx)
r = mod(idx :- 1, n) :+ 1
c = floor((idx :- 1) :/ n) :+ 1
A = J(n, m, 0)
for (k = 1; k <= m; k++) {
    A[r[k], k] = A[r[k], k] + 1
    A[c[k], k] = A[c[k], k] - 1
}
V = diag((s :* x0) :^ 2)
xg = x0 - V * A' * pinv(A * V * A') * (A * x0)
v = vec(X)
xc = v[idx]
st_numscalar("tsm_r", max(abs(xc - xg)) / max(abs(xc - x0)))
end
display as text "weighted cross entropy against least squares: " as result %9.2e scalar(tsm_r)
assert scalar(tsm_r) < 1e-3

* With weights, cross entropy meets the totals given
quietly cge_synthetic, clear unbalanced
quietly cge_sam, labels(account)
quietly cge_balance, method(ce) nodisplay totals(act_agr:97) reliability(hhd=5 *:row=0.2)
mata: X = _tsm_S0()
mata: rs = rowsum(X)
mata: st_numscalar("tsm_t", rs[selectindex(L :== "act_agr")])
assert reldif(scalar(tsm_t), 97) < 1e-9

* Errors
quietly cge_sam, labels(account)
capture cge_balance, reliability(hhd=1) errors(*:*=0.1)
assert _rc == 198
capture cge_balance, reliability(hhd=0)
assert _rc == 198
capture cge_balance, reliability(hhd)
assert _rc == 198
capture cge_balance, reliability(hhd:xyz*=2)
assert _rc == 111
capture cge_balance, errors(hhd:*=0.1)
assert _rc == 198

* =====================================================================
* 2. GAMS files
* =====================================================================
tempfile g
local list "`g'_list.inc"
local table "`g'_table.gms"
local assign "`g'_assign.gms"
local part "`g'_part.inc"
local bad "`g'_bad.inc"

capture file close tsm
* a list of data, with comments, sets, a range, an alias, a list in
* parentheses, eps, a number with an exponent and a quoted label
file open tsm using "`list'", write replace text
file write tsm "* a SAM as a list of data" _n
file write tsm "\$ontext" _n
file write tsm "Parameter SAM / x.y 1 /;" _n
file write tsm "\$offtext" _n
file write tsm "Set ac 'accounts' / a1*a3, 'r w' 'rest of world' /;" _n
file write tsm "Alias (ac, acp);" _n
file write tsm "Parameter other(ac) / a1 1 /" _n
file write tsm "    SAM(ac,acp) 'a test SAM'" _n
file write tsm "    / a1.(a2,a3)  5" _n
file write tsm "      a2.a1 10, a3.a1 eps" _n
file write tsm "      'r w'.a1 3.5e1" _n
file write tsm "      a1.'r w'  2 /;" _n
file write tsm "Display SAM;" _n
file close tsm
* a table with tabs and a continued block
file open tsm using "`table'", write replace text
file write tsm "Table SAM(*,*) 'a test SAM'" _n
file write tsm _tab "a1" _tab "a2" _n
file write tsm "a1" _tab _tab "5" _n
file write tsm "a2" _tab "10" _n
file write tsm "'r w'" _tab "35" _n
file write tsm "+" _tab "a3" _tab "'r w'" _n
file write tsm "a1" _tab "5" _tab "2" _n
file write tsm ";" _n
file close tsm
* assignments, some in an included file
file open tsm using "`part'", write replace text
file write tsm "SAM('a2','a1') = 10;" _n
file write tsm `"SAM("r w",'a1') = 35 ;"' _n
file write tsm "SAM('a1','r w')=2;" _n
file close tsm
file open tsm using "`assign'", write replace text
file write tsm "Parameter SAM(*,*) 'assigned';" _n
file write tsm "SAM('a1','a2') = 5;" _n
file write tsm `"\$include "`part'""' _n
file write tsm "SAM('a1','a3') = 5;" _n
file close tsm

foreach f in list table assign {
    quietly cge_sam using "``f''"
    assert "`r(source)'" == "gams"
    assert "`r(symbol)'" == "SAM"
    assert r(N_accounts) == 4
    mata: X = _tsm_S0()
    mata: L = _tsm_L()
    mata: st_local("labs", invtokens(sort(L, 1)'))
    assert "`labs'" == "a1 a2 a3 rw"
    mata: nm = ("a1", "a2", "a3", "rw")
    mata: p = J(4, 1, .)
    mata: for (k = 1; k <= 4; k++) p[k] = selectindex(L :== nm[k])
    mata: E = (0, 5, 5, 2 \ 10, 0, 0, 0 \ 0, 0, 0, 0 \ 35, 0, 0, 0)
    mata: st_numscalar("tsm_d", max(abs(X[p, p] - E)))
    assert scalar(tsm_d) == 0
}
* the order of the set in a list; of first appearance otherwise
quietly cge_sam using "`list'"
mata: st_local("labs", invtokens(_tsm_L()'))
assert "`labs'" == "a1 a2 a3 rw"
quietly cge_sam using "`table'"
mata: st_local("labs", invtokens(_tsm_L()'))
assert "`labs'" == "a1 a2 rw a3"

* Errors: a symbol not in the file, three indexes, a value under no column
* label, an assignment by sets, a list not closed, a range that is not one
capture cge_sam using "`list'", symbol(SAMX)
assert _rc == 111
capture cge_sam using "`list'", long(a b c)
assert _rc == 198
local k = 0
foreach txt in "Parameter X(*,*,*) / a.b.c 1 /;" "Table SAM(*,*)|      a1|a1  5|;" ///
    "Parameter SAM(*,*);|SAM(ac,acp) = 0;" "Parameter SAM(*,*) / a.b 1" "Set s / x*y /;|Parameter SAM(*,*) / a.b 1 /;" {
    local ++k
    file open tsm using "`bad'", write replace text
    local rest `"`txt'"'
    while `"`rest'"' != "" {
        gettoken line rest : rest, parse("|")
        if `"`line'"' != "|" file write tsm `"`line'"' _n
    }
    file close tsm
    local sym = cond(`k' == 1, "symbol(X)", "")
    capture cge_sam using "`bad'", `sym'
    assert _rc == 459
}

* The round trip through cge_samexport: the Malawi SAM as a list and as a
* table, read exactly
quietly cge_sam using cge_malawi_sam.csv, clear
mata: R = _tsm_S0()
mata: RL = _tsm_L()
tempfile rt
quietly cge_samexport using "`rt'.inc", replace
quietly cge_sam using "`rt'.inc"
mata: st_numscalar("tsm_d", max(abs(_tsm_S0() - R)) + (_tsm_L() != RL))
assert scalar(tsm_d) == 0
quietly cge_samexport using "`rt'.gms", replace table symbol(MWI)
quietly cge_sam using "`rt'.gms", symbol(MWI)
mata: st_numscalar("tsm_d", max(abs(_tsm_S0() - R)) + (_tsm_L() != RL))
assert scalar(tsm_d) == 0
capture cge_samexport using "`rt'.gms", table
assert _rc == 602
capture cge_samexport using "`rt'.csv", table replace
assert _rc == 198
capture cge_samexport using "`rt'.inc", long replace
assert _rc == 198
foreach f in "`list'" "`table'" "`assign'" "`part'" "`bad'" "`rt'.inc" "`rt'.gms" {
    capture erase "`f'"
}

* =====================================================================
* 3. The SAM against a benchmark SAM
* =====================================================================
* A SAM against itself
quietly cge_sam using cge_malawi_sam.csv, clear
local na = r(N_accounts)
quietly cge_sam using cge_malawi_sam.csv, compare
assert r(N_common) == `na' & r(N_only) == 0 & r(N_only_benchmark) == 0
assert r(mad) == 0 & r(maxabsdiff) == 0 & r(psi) == 0 & r(N_new) == 0 & r(N_gone) == 0
assert reldif(r(corr), 1) < 1e-12
assert "`r(basis)'" == "levels"

* The balanced SAM against the published one: every measure against its
* definition, from the cells saved
tempfile cmp bench
quietly cge_balance, nodisplay
cge_sam using cge_malawi_sam.csv, compare saving("`cmp'", replace) top(5)
foreach s in N_cells N_both N_new N_gone N_sign mad rmse maxabsdiff wape swad theil corr psi medpct {
    local r_`s' = r(`s')
}
matrix tsm_T = r(totals)
assert rowsof(tsm_T) == `na' & colsof(tsm_T) == 4
preserve
use "`cmp'", clear
assert _N == `r_N_cells'
quietly count if status == "both"
local nb = r(N)
quietly count if status == "opposite signs"
assert `nb' + r(N) == `r_N_both'
assert r(N) == `r_N_sign'
quietly count if status == "only in memory"
assert r(N) == `r_N_new'
quietly count if status == "only in benchmark"
assert r(N) == `r_N_gone'
quietly {
    gen double ad = abs(difference)
    summarize ad
    local mad = r(mean)
    local maxad = r(max)
    gen double d2 = difference^2
    summarize d2
    local rmse = sqrt(r(mean))
    local sd2 = r(sum)
    gen double ab = abs(benchmark)
    summarize ab
    local sab = r(sum)
    gen double b2 = benchmark^2
    summarize b2
    local sb2 = r(sum)
    gen double bd = ab * ad
    summarize bd
    local sbd = r(sum)
    summarize ad
    local sad = r(sum)
    correlate sam benchmark
    local corr = r(rho)
    gen double pa = abs(sam)
    summarize pa
    replace pa = pa / r(sum)
    gen double pb = ab / `sab'
    gen double sm = (pa + pb) / 2
    gen double ps = cond(pa > 0, pa * ln(pa / sm), 0) + cond(pb > 0, pb * ln(pb / sm), 0)
    summarize ps
    local psi = r(sum)
    gen double ap = abs(pct) if sam != 0 & benchmark != 0
    summarize ap, detail
    local med = r(p50)
}
assert reldif(`mad', `r_mad') < 1e-10
assert reldif(`maxad', `r_maxabsdiff') < 1e-10
assert reldif(`rmse', `r_rmse') < 1e-10
assert reldif(100 * `sad' / `sab', `r_wape') < 1e-10
assert reldif(`sbd' / `sb2', `r_swad') < 1e-10
assert reldif(sqrt(`sd2' / `sb2'), `r_theil') < 1e-10
assert reldif(`corr', `r_corr') < 1e-10
assert reldif(`psi', `r_psi') < 1e-8
assert reldif(`med', `r_medpct') < 1e-10
restore

* Accounts in one SAM only: the benchmark with an account renamed
preserve
quietly findfile cge_malawi_sam.csv
quietly import delimited using "`r(fn)'", varnames(1) case(preserve) stringcols(1 2) asdouble clear
quietly replace Code = "rowx" if Code == "row"
rename row rowx
quietly export delimited using "`bench'.csv", replace
restore
quietly cge_sam using "`bench'.csv", compare saving("`cmp'", replace)
assert r(N_common) == `na' - 1 & r(N_only) == 1 & r(N_only_benchmark) == 1
assert "`r(only)'" == "row" & "`r(only_benchmark)'" == "rowx"
mata: X = _tsm_S0()
mata: L = _tsm_L()
mata: k = selectindex(L :== "row")
mata: st_numscalar("tsm_n", sum(X[k, .] :!= 0) + sum(X[., k] :!= 0) - (X[k, k] != 0))
preserve
use "`cmp'", clear
quietly count if status == "account only in memory"
assert r(N) == scalar(tsm_n)
quietly count if status == "account only in benchmark" & (row == "rowx" | column == "rowx")
assert r(N) > 0
restore

* Column coefficients: each column of the saved cells sums to one
quietly cge_sam using cge_malawi_sam.csv, compare basis(columns) saving("`cmp'", replace)
assert "`r(basis)'" == "columns"
preserve
use "`cmp'", clear
quietly bysort column: egen double t1 = total(sam)
quietly bysort column: egen double t0 = total(benchmark)
quietly summarize t1
assert abs(r(min) - 1) < 1e-12 & abs(r(max) - 1) < 1e-12
quietly summarize t0
assert abs(r(min) - 1) < 1e-12 & abs(r(max) - 1) < 1e-12
restore

* The model and the data in memory are kept
quietly cge_synthetic, clear unbalanced
quietly export delimited using "`bench'.csv", replace
quietly cge_synthetic, clear
quietly cge_sam, labels(account)
quietly cge_map, activities(act_agr act_man act_ser) commodities(com_agr com_man com_ser) factors(lab cap) ///
    households(hhd) government(gov) savinv(sav) row(row) dirtax(tax_dir) saltax(tax_sal) imptax(tax_imp)
quietly cge_calibrate, sigmava(0.8) sigmaq(2) sigmat(2)
cge_shock tm, value(0)
quietly cge_solve, name(notariff)
quietly datasignature
local sig `r(datasignature)'
quietly cge_sam using "`bench'.csv", compare basis(shares)
assert r(N_common) == 15 & r(N_only) == 0 & r(N_only_benchmark) == 2
assert "`r(only_benchmark)'" == "npi ent"
quietly datasignature
assert "`r(datasignature)'" == "`sig'"
quietly cge_check, sim(notariff)
assert r(failures) == 0
* Errors
capture cge_sam, compare
assert _rc == 100
capture cge_sam using cge_malawi_sam.csv, compare basis(logs)
assert _rc == 198
capture cge_sam using cge_malawi_sam.csv, clear basis(shares)
assert _rc == 198
capture cge_sam using cge_malawi_sam.csv, compare saving("`cmp'")
assert _rc == 602
capture erase "`cmp'"
capture erase "`bench'.csv"

* =====================================================================
* 4. Synthetic SAMs of any size
* =====================================================================
cge_synthetic, clear sectors(12) households(3) seed(5)
assert r(N_accounts) == 36
assert "`r(layout)'" == "generated"
assert r(maxdiff) < 1e-10 * r(total)
assert "`r(households)'" == "hhd01 hhd02 hhd03"
assert word("`r(activities)'", 12) == "act12" & word("`r(commodities)'", 1) == "com01"
* the same numbers on every computer and version of Stata
display as text "total " as result %21.0g r(total)
assert reldif(r(total), 11064.101242468578) < 1e-10
local acts `r(activities)'
local coms `r(commodities)'
local hhs `r(households)'
tempfile s1 s2
quietly save "`s1'"
* the same seed gives the same SAM, another seed another
quietly cge_synthetic, clear sectors(12) households(3) seed(5)
quietly cf _all using "`s1'"
quietly cge_synthetic, clear sectors(12) households(3) seed(6)
capture cf _all using "`s1'"
assert _rc
* exports are at most half the output of their activity, so that domestic
* sales are positive
use "`s1'", clear
quietly cge_sam, labels(account)
mata: X = _tsm_S0()
mata: n = 12
mata: out = rowsum(X[|1, 1 \ n, rows(X)|])
mata: st_numscalar("tsm_x", max(X[|n + 1, rows(X) \ 2 * n, rows(X)|] :/ out))
assert scalar(tsm_x) <= 0.5 + 1e-9
* it calibrates, solves and passes the checks
quietly cge_map, activities(`acts') commodities(`coms') factors(lab_hi lab_lo cap) households(`hhs') ///
    government(gov) savinv(sav) row(row) dirtax(tax_dir) saltax(tax_sal) imptax(tax_imp)
quietly cge_calibrate, sigmava(0.8) sigmaq(2) sigmat(2)
cge_shock tm, value(0)
quietly cge_solve, name(notariff)
quietly cge_check, sim(notariff)
assert r(failures) == 0
* density(1): every activity uses every commodity
quietly cge_synthetic, clear sectors(6) density(1)
mata: X = st_data(., 2..13)
mata: st_numscalar("tsm_n", sum(X[|7, 1 \ 12, 6|] :> 0))
assert scalar(tsm_n) == 36
* noise(): an unbalanced SAM that cross entropy balances (RAS targets, the
* averages of row and column totals, may not be met: the total of a
* commodity neither imported nor much taxed is nearly that of its activity)
quietly cge_synthetic, clear sectors(8) households(2) noise(0.1)
assert r(maxdiff) > 1e-3
quietly cge_sam, labels(account)
quietly cge_balance, method(ce) nodisplay
assert r(maxdiff) < 1e-6
* saving(): a CSV file that cge_sam reads as the data
quietly cge_synthetic, sectors(12) households(3) seed(5) saving("`s2'.csv", replace)
quietly cge_sam using "`s2'.csv", direct
mata: X = _tsm_S0()
use "`s1'", clear
quietly cge_sam, labels(account)
mata: st_numscalar("tsm_d", max(abs(X - _tsm_S0())))
assert scalar(tsm_d) == 0
* Errors
capture cge_synthetic, clear sectors(4) health
assert _rc == 198
capture cge_synthetic, clear sectors(4) households(0)
assert _rc == 198
capture cge_synthetic, clear sectors(4) seed(0)
assert _rc == 198
capture cge_synthetic, clear sectors(4) density(0)
assert _rc == 198
capture cge_synthetic, clear saving("`s2'.csv", replace)
assert _rc == 198
capture cge_synthetic, sectors(4) saving("`s2'.csv")
assert _rc == 602
capture erase "`s2'.csv"
