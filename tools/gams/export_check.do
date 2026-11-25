* export_check.do -- cases for the check of cge_gams (version 0.4.3; see
* run_export_check.py, which runs this file twice):
*   do export_check.do export DIR    solve each case in Stata and export it to DIR/<case>
*   do export_check.do compare DIR   solve each case again and compare it with the
*                                    GAMS results in DIR/<case>; writes DIR/export_check.csv
* The synthetic SAMs describe no country; the elasticities are illustrative.

version 13.0
args phase dir
if !inlist("`phase'", "export", "compare") | `"`dir'"' == "" {
    display as error "usage: do export_check.do export|compare DIR"
    exit 198
}
clear all
set more off

local stdmap activities(act_agr act_man act_ser) commodities(com_agr com_man com_ser) ///
    factors(lab cap) households(hhd) government(gov) savinv(sav) row(row)          ///
    dirtax(tax_dir) saltax(tax_sal) imptax(tax_imp)
local instmap activities(act_agr act_man act_ser) commodities(com_agr com_man com_ser) ///
    factors(lab cap) households(hhd npi) enterprises(ent) government(gov)             ///
    savinv(sav) row(row) dirtax(tax_dir) saltax(tax_sal) imptax(tax_imp)
local hltmap activities(act_agr act_man act_ser act_hlt) commodities(com_agr com_man com_ser com_hlt) ///
    factors(lab cap) households(hhd) government(gov) savinv(sav) row(row)                          ///
    dirtax(tax_dir) saltax(tax_sal) imptax(tax_imp) insurance(shi)
local trademap activities(act_agr act_man act_ser) commodities(com_agr com_man com_ser com_cash) ///
    factors(lab cap) households(hhd) government(gov) savinv(sav) row(row)                     ///
    dirtax(tax_dir) saltax(tax_sal) imptax(tax_imp)
local sutmap activities(act_agr act_man act_ser) commodities(com_agr com_man com_ser com_fuel) ///
    factors(lab cap) households(hhd) government(gov) savinv(si) row(row)                      ///
    dirtax(tax_dir) saltax(tax_sal) imptax(tax_imp) marginaccounts(trd trp) stocks(dstk)
local sigmas sigmava(0.8) sigmaq(2) sigmat(2)

* Each case: data, mapping, calibration, closure and shocks; one simulation
local cases std closures unemployed mixed inst_les margins territorial sut health vat debt ///
    trade home wagecurve minwage outcomes fquant quota capacity peglimit nodeficit wagefloor swaps ftax ///
    nests nestvat outces user usersets conditions inequalities pairs replace cgenest functions bounds boundscon boxpair ///
    addterm condsolve ifpri carbon carbonnest
local ncase : word count `cases'

tempname post
if "`phase'" == "compare" {
    postfile `post' str20 case str20 sim double(base_maxdiff maxdiff modelstat base_modelstat walras N) ///
        using `"`dir'/export_check.dta"', replace
}
foreach case of local cases {
    display as text _n "{hline 60}" _n "Case " as result "`case'"
    if "`case'" == "std" {
        quietly cge_synthetic, clear
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap'
        quietly cge_calibrate, `sigmas'
        cge_shock tm, value(0)
    }
    else if "`case'" == "closures" {
        quietly cge_synthetic, clear
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap'
        quietly cge_calibrate, `sigmas'
        quietly cge_closure, external(fixexr) government(fixgsav sales) savinv(investment) numeraire(dpi) ///
            factors(cap:specific)
        cge_shock pwm, scale(1.1)
        cge_shock QFS, elements(lab) scale(1.05)
    }
    else if "`case'" == "unemployed" {
        quietly cge_synthetic, clear
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap'
        quietly cge_calibrate, `sigmas'
        quietly cge_closure, government(fixgsav import) factors(lab:unemployed)
        cge_shock FSAV, scale(0.8)
        cge_shock W, elements(lab) scale(0.98)
    }
    else if "`case'" == "mixed" {
        quietly cge_synthetic, clear
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap'
        quietly cge_calibrate, sigmava(0.5 1 1.5) sigmaq(0.6 3 1.2) sigmat(0.7 4 1) sigmaa(0.5 1 0)
        cge_shock ad, elements(act_agr) scale(1.05)
        cge_shock ta, elements(act_man) value(0.02)
    }
    else if "`case'" == "inst_les" {
        quietly cge_synthetic, clear institutions
        quietly cge_sam, labels(account)
        quietly cge_map, `instmap'
        quietly cge_calibrate, `sigmas' incelas(0.6 1 1.4) frisch(-2 -3)
        quietly cge_closure, government(fixgsav)
        cge_shock trdr, scale(0.5)
        cge_shock tm, value(0)
    }
    else if "`case'" == "margins" {
        quietly cge_synthetic, clear margins
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap' margins(act_ser)
        quietly cge_calibrate, `sigmas'
        cge_shock tm, value(0)
    }
    else if "`case'" == "territorial" {
        quietly cge_synthetic, clear territorial
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap' territorial(com_tc act_tc)
        quietly cge_calibrate, `sigmas'
        cge_shock pwm, scale(1.1)
    }
    else if "`case'" == "sut" {
        quietly cge_synthetic, clear sut
        quietly cge_sam, labels(account)
        quietly cge_map, `sutmap'
        quietly cge_calibrate, `sigmas'
        cge_shock pwe, elements(com_agr) scale(1.1)
        cge_shock qinv, scale(1.1)
    }
    else if "`case'" == "ifpri" {
        * IFPRI's 2019 SAM for Malawi, shipped with the package: margins split
        * by market and factor income paid abroad (version 0.52.0)
        quietly cge_sam using cge_malawi_sam.csv, clear
        quietly levelsof Code if substr(Code, 1, 1) == "a", local(acts) clean
        quietly levelsof Code if substr(Code, 1, 1) == "c", local(coms) clean
        quietly cge_aggregate, groups(gov: gov dtax) netdiagonal
        quietly cge_balance, nodisplay
        quietly cge_map, activities(`acts') commodities(`coms') factors(flabn flabp flabs flnd fcap) ///
            households(hhdr1 hhdr2 hhdr3 hhdr4 hhdr5 hhdu1 hhdu2 hhdu3 hhdu4 hhdu5 ent) government(gov) ///
            savinv(si) row(row) dirtax(gov) saltax(stax) imptax(mtax) splitmargins(trc)
        quietly cge_calibrate, `sigmas' factorabroad(fcap:foreign flabn:0.5)
        cge_shock ad, elements(amaiz) scale(1.1)
        cge_shock tm, value(0)
    }
    else if "`case'" == "carbon" {
        * emissions, a carbon price with exemptions and a credited border levy
        * on IFPRI's 2019 SAM for Malawi (version 0.53.0); illustrative emissions
        quietly cge_sam using cge_malawi_sam.csv, clear
        quietly levelsof Code if substr(Code, 1, 1) == "a", local(acts) clean
        quietly levelsof Code if substr(Code, 1, 1) == "c", local(coms) clean
        quietly cge_aggregate, groups(gov: gov dtax) netdiagonal
        quietly cge_balance, nodisplay
        quietly cge_map, activities(`acts') commodities(`coms') factors(flabn flabp flabs flnd fcap) ///
            households(hhdr1 hhdr2 hhdr3 hhdr4 hhdr5 hhdu1 hhdu2 hhdu3 hhdu4 hhdu5 ent) government(gov) ///
            savinv(si) row(row) dirtax(gov) saltax(stax) imptax(mtax) splitmargins(trc)
        matrix E = (900, 0, 0 \ 300, 0, 0 \ 0, 60, 0 \ 0, 0, 4 \ 50, 0, 0)
        matrix rownames E = cchem celec acatt amaiz anmet
        matrix colnames E = co2 ch4 n2o
        quietly cge_calibrate, `sigmas' emissions(E) gwp(ch4:28 n2o:265) ///
            bordershare(ctoba:0.3 csugr:0.5 ccott:0.4) embodied(total) factorabroad(fcap:foreign)
        quietly cge_closure, government(fixgsav direct)
        cge_shock cprice, value(0.02)
        cge_shock ccover, elements(acatt amaiz) value(0)
        cge_shock bprice, value(0.05)
        cge_shock bcredit, value(1)
    }
    else if "`case'" == "carbonnest" {
        * a carbon price on energy in a nest of capital and energy (version 0.53.0)
        quietly cge_synthetic, clear nests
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
    }
    else if "`case'" == "health" {
        quietly cge_synthetic, clear health
        quietly cge_sam, labels(account)
        quietly cge_map, `hltmap'
        quietly cge_calibrate, `sigmas' healthcom(com_hlt) healthfac(lab) healthelas(0.3)
        cge_shock qg, elements(com_hlt) scale(1.2)
        cge_shock tshi, elements(lab) scale(1.5)
    }
    else if "`case'" == "vat" {
        quietly cge_synthetic, clear vat
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap' vattax(tax_vat)
        quietly cge_calibrate, `sigmas' vatcredit(act_agr:0 act_ser:0.5)
        quietly cge_closure, government(fixgsav vat)
        cge_shock tm, value(0)
        cge_shock kappa, elements(act_agr) value(1)
    }
    else if "`case'" == "debt" {
        quietly cge_synthetic, clear institutions
        quietly cge_sam, labels(account)
        quietly cge_map, `instmap'
        quietly cge_calibrate, `sigmas' debt(domestic:100 foreign:40) interest(domestic:0.05 foreign:0.03)
        cge_shock rf, scale(2)
        cge_shock rd, scale(1.5)
    }
    else if "`case'" == "trade" {
        quietly cge_synthetic, clear trade
        quietly cge_sam, labels(account)
        quietly cge_map, `trademap' domesticmargins(mtrd) importmargins(mtrm) exportmargins(mtre)
        quietly cge_calibrate, `sigmas' exportonly(com_cash) exportdemand(com_man:4 com_cash:2)
        cge_shock pwe, elements(com_cash) scale(0.8)
        cge_shock pwe, elements(com_man) scale(1.1)
    }
    else if "`case'" == "home" {
        quietly cge_synthetic, clear home
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap'
        quietly cge_calibrate, `sigmas' incelas(0.6 1 1.4) frisch(-2)
        cge_shock tq, elements(com_agr) scale(2)
    }
    else if "`case'" == "wagecurve" {
        quietly cge_synthetic, clear
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap'
        quietly cge_calibrate, `sigmas' unemployment(lab:0.15) wagecurve(lab:0.1)
        quietly cge_closure, factors(lab:wagecurve)
        cge_shock pwm, scale(1.1)
        cge_shock qlf, elements(lab) scale(1.02)
    }
    else if "`case'" == "minwage" {
        quietly cge_synthetic, clear
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap'
        quietly cge_calibrate, `sigmas' minwage(lab:0.95)
        quietly cge_closure, factors(lab:minwage)
        cge_shock pwm, scale(1.5)
    }
    else if "`case'" == "outcomes" {
        quietly cge_synthetic, clear health
        quietly cge_sam, labels(account)
        quietly cge_map, `hltmap'
        quietly cge_calibrate, `sigmas' healthcom(com_hlt) sickdays(lab:0.05) sickelas(lab:-0.4) ///
            mortality(0.01) mortelas(-0.3)
        cge_shock sick, elements(lab) scale(2)
        cge_shock qg, elements(com_hlt) scale(1.2)
    }
    else if "`case'" == "fquant" {
        matrix fq = (80, 20, 30 \ 37, 40, 50)
        quietly cge_synthetic, clear
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap'
        quietly cge_calibrate, `sigmas' fquantities(fq)
        cge_shock tm, value(0)
    }
    * Constraints (version 0.4.4), solved in GAMS as mixed complementarity problems
    else if "`case'" == "quota" {
        quietly cge_synthetic, clear
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap'
        quietly cge_calibrate, `sigmas'
        cge_shock tm, value(0)
        cge_constraint QM, elements(com_man) upper(1.02) scale rents(hhd)
    }
    else if "`case'" == "capacity" {
        quietly cge_synthetic, clear health
        quietly cge_sam, labels(account)
        quietly cge_map, `hltmap'
        quietly cge_calibrate, `sigmas'
        cge_shock qg, elements(com_hlt) scale(1.2)
        cge_constraint QA, elements(act_hlt) upper(1.03) scale rents(cap)
    }
    else if "`case'" == "peglimit" {
        quietly cge_synthetic, clear
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap'
        quietly cge_calibrate, `sigmas'
        quietly cge_closure, external(fixexr)
        cge_shock pwe, scale(0.8)
        cge_constraint FSAV, upper(2) scale adjust(EXR) up
    }
    else if "`case'" == "nodeficit" {
        quietly cge_synthetic, clear institutions
        quietly cge_sam, labels(account)
        quietly cge_map, `instmap'
        quietly cge_calibrate, `sigmas'
        cge_shock tm, value(0)
        cge_constraint QM, elements(com_man) upper(1.02) scale rents(row)
        cge_constraint GSAV, lower(0) adjust(GADJ) down
    }
    else if "`case'" == "wagefloor" {
        quietly cge_synthetic, clear
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap'
        quietly cge_calibrate, `sigmas'
        cge_shock pwm, scale(1.1)
        cge_constraint W, elements(lab) lower(1) scale adjust(QFS) down
    }
    * Closure swaps (version 0.4.5)
    else if "`case'" == "swaps" {
        quietly cge_synthetic, clear institutions
        quietly cge_sam, labels(account)
        quietly cge_map, `instmap'
        quietly cge_calibrate, `sigmas'
        quietly cge_closure, swap(GSAV GADJ W(lab) QFS(lab))
        cge_shock tm, value(0)
        cge_shock GSAV, scale(1.5)
    }
    * Taxes on factor use and income (version 0.5.0)
    else if "`case'" == "ftax" {
        quietly cge_synthetic, clear factortax
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap' factortax(tax_pay:lab) factorincometax(tax_fy)
        quietly cge_calibrate, sigmava(0.5 1 1.5) sigmaq(0.6 3 1.2) sigmat(0.7 4 1)
        cge_shock tf, elements(lab) scale(0.5)
        cge_shock tf, elements(cap) value(0.05)
        cge_shock tfy, elements(cap) scale(2)
    }
    * Nests of value added (version 0.5.1): Cobb-Douglas value added in one
    * activity and a Cobb-Douglas labour nest; dearer energy and a payroll tax cut
    else if "`case'" == "nests" {
        quietly cge_synthetic, clear nests
        quietly cge_sam, labels(account)
        quietly cge_map, activities(act_agr act_man act_ser act_ene) commodities(com_agr com_man com_ser com_ene) ///
            factors(lab_hi lab_lo cap) households(hhd) government(gov) savinv(sav) row(row) dirtax(tax_dir)    ///
            saltax(tax_sal) imptax(tax_imp) factortax(tax_pay:lab_hi)
        quietly cge_calibrate, sigmava(0.5 1 1.5 0.8) sigmaq(2) sigmat(2) nests(labour: lab_hi lab_lo, ke: cap com_ene) ///
            sigmanest(labour:1 ke:0.25)
        cge_shock pwm, elements(com_ene) scale(1.5)
        cge_shock tf, elements(lab_hi) scale(0.5)
    }
    * Output of manufactures from two activities, combined by a CES function
    * (version 0.5.2), with mixed elasticities
    else if "`case'" == "outces" {
        quietly cge_synthetic, clear multiproduct
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap'
        quietly cge_calibrate, sigmava(0.5 1 1.5) sigmaq(0.6 3 1.2) sigmat(0.7 4 1) sigmaac(com_man:2)
        cge_shock ad, elements(act_agr) scale(1.05)
        cge_shock pwm, scale(1.1)
    }
    * User variables and equations (version 0.6.1): real government savings
    * and nominal government consumption fixed through them
    else if "`case'" == "user" {
        quietly cge_synthetic, clear
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap'
        quietly cge_calibrate, `sigmas'
        cge_variable RGSAV = GSAV / CPI
        cge_variable GEXP = sum(c, PQ(c) * QG(c)), nominal
        cge_variable PREL(c) = PQ(c) * (1 + tv(c)) / CPI
        cge_variable LAM, value(1)
        cge_equation lam: QINV(com_man) = LAM * base(QINV(com_man)) * exp(0 * ln(CPI))
        quietly cge_closure, swap(RGSAV TINSADJ GEXP GADJ)
        cge_shock pwm, scale(1.1)
        cge_shock tm, value(0)
    }
    * User sets and parameters (version 0.7.1): a target for government
    * health purchases set by a user parameter, shocked, and a price index
    * with weights of the user's own over a user set
    else if "`case'" == "usersets" {
        quietly cge_synthetic, clear health
        quietly cge_sam, labels(account)
        quietly cge_map, `hltmap'
        quietly cge_calibrate, `sigmas'
        cge_set goods = c, except(com_ser com_hlt)
        cge_parameter hgoal = 1.1
        cge_parameter wg(goods), values(com_agr:2) default(1)
        cge_parameter sh(c,h), values(com_hlt.hhd:0.5) default(0.1)
        cge_variable PIDX = sum(goods, wg(goods) * PQ(goods)) + sh(com_hlt, hhd) * PQ(com_hlt)
        cge_variable LAM, value(1)
        cge_equation lam: QG(com_hlt) = LAM * hgoal * base(QG(com_hlt))
        quietly cge_closure, swap(LAM GADJ)
        cge_shock hgoal, value(1.2)
        cge_shock wg, elements(com_man) scale(2)
        cge_shock tm, value(0)
    }
    * conditions (version 0.7.2): conditional sums and terms, variables and
    * equations over conditional domains, and a target for government
    * purchases of goods only
    else if "`case'" == "conditions" {
        quietly cge_synthetic, clear health
        quietly cge_sam, labels(account)
        quietly cge_map, `hltmap'
        quietly cge_calibrate, `sigmas'
        cge_set goods = c, except(com_ser com_hlt)
        cge_variable MT = sum(c$(tm(c) > 0), PM(c) * QM(c)), nominal
        cge_variable GH = sum(c, (PQ(c) * QG(c))$(goods(c) | ord(c) == 4))
        cge_variable TMV(c)$(tm(c) > 0) = tm(c) * PM(c) * QM(c)
        cge_variable TOUT = TMV(com_ser) + 1
        cge_variable LAMC(c)$(goods(c)), value(1)
        cge_equation lc(c)$(goods(c)): QM(c) = LAMC(c) * base(QM(c))
        cge_variable LAM, value(1)
        cge_equation lam: sum(c$(goods(c)), QG(c)) = LAM * sum(c$(goods(c) & !sameas(c, com_hlt)), base(QG(c)))
        quietly cge_closure, swap(LAM GADJ)
        cge_shock LAM, value(1.1)
        cge_shock tm, value(0)
    }
    * inequalities paired with variables (version 0.9.0): an import quota with
    * its premium, a floor on government purchases with GADJ, a floor on a
    * relative price with an exogenous user variable, and an upper bound on a
    * defined user variable; every bound holds in the base
    else if "`case'" == "inequalities" {
        quietly cge_synthetic, clear
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap'
        quietly cge_calibrate, `sigmas'
        cge_equation quota: QM(com_man) =l= 1.02 * base(QM(com_man)), perp(RM(com_man))
        cge_equation gmin: QG(com_ser) >= 0.95 * base(QG(com_ser)), perp(GADJ)
        cge_variable FLOOR, lower(0)
        cge_variable PRF = PQ(com_agr) / CPI + FLOOR
        cge_equation pf: PRF >= 0.9999, perp(FLOOR)
        cge_variable PRU = PQ(com_agr) / CPI, upper(1.0001)
        cge_shock tm, value(0)
        cge_shock qg, elements(com_ser) scale(0.9)
    }
    * variables added to built-in equations (version 0.40.0): a tax on the
    * absorption of manufactures paid to the government (I8, with exact
    * derivatives of its own), more absorption of services (S2), a wedge in
    * the import price of manufactures (P1, a definition kept in the system),
    * purchases by the government over an index (I7), and a term of
    * government spending that is not zero at the base (I9)
    else if "`case'" == "addterm" {
        quietly cge_synthetic, clear
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap'
        quietly cge_calibrate, `sigmas'
        cge_parameter ttx = 0
        cge_variable TX = ttx * PQ(com_man) * QQ(com_man), add(I8)
        cge_variable WS, value(0) fixed add(S2(com_ser))
        cge_variable WP, value(0) fixed add(P1(com_man))
        cge_variable WG(c), value(0) fixed add(I7)
        cge_variable WT = 0.01 * QA(act_agr), add(I9)
        cge_shock ttx, value(0.05)
        cge_shock WS, value(2)
        cge_shock WP, value(0.03)
        cge_shock WG, elements(com_agr) value(1)
        cge_shock tm, value(0)
    }
    * box pairs (version 0.34.0): a tariff-rate quota, rents on imports of
    * manufactures between zero and a cap that binds, and a target on
    * government purchases met by GADJ within bounds, above the upper one
    else if "`case'" == "boxpair" {
        quietly cge_synthetic, clear
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap'
        quietly cge_calibrate, `sigmas'
        cge_equation trq: 0.98 * base(QM(com_man)) = QM(com_man), perp(RM(com_man)) lower(0) upper(0.05)
        cge_equation gt: QG(com_ser) = 1.08 * base(QG(com_ser)), perp(GADJ) lower(0.97) upper(1.05)
        cge_shock tm, value(0)
    }
    * two indexes and sets of pairs (version 0.9.1): variables and equations
    * over (c,h), a sum over two indexes with a condition, sums and a domain
    * over a set of pairs of activities and commodities, a target over the
    * pairs met by GADJ, an exogenous variable over (c,h) that is shocked,
    * and a floor element by element with its own adjuster
    else if "`case'" == "pairs" {
        quietly cge_synthetic, clear institutions
        quietly cge_sam, labels(account)
        quietly cge_map, `instmap'
        quietly cge_calibrate, `sigmas'
        cge_set map(a,c) = act_agr.com_agr act_ser.com_ser
        cge_variable XH(c,h) = PQ(c) * QH(c, h), nominal
        cge_variable XS = sum((c,h)$(base(QH(c, h)) > 0), XH(c,h)), nominal
        cge_variable VM = sum(map(a,c), PA(a) * QA(a) - PQ(c) * QG(c))
        cge_variable Y(a,c)$(map(a,c)) = PA(a) / PQ(c)
        cge_variable LH(c,h)$(base(QH(c, h)) > 0), value(1)
        cge_equation lh(c,h)$(base(QH(c, h)) > 0): QH(c, h) = LH(c,h) * base(QH(c, h))
        cge_variable FX(c,h), value(1) fixed
        cge_variable FL(c,h), lower(0)
        cge_variable PH2(c,h) = PQ(c) * FX(c,h) + FL(c,h)
        cge_equation fl(c,h): PH2(c,h) >= 0.9999, perp(FL(c,h))
        cge_variable LAM, value(1)
        cge_equation lam: sum(map(a,c), QG(c)) = LAM * sum(map(a,c), base(QG(c)))
        quietly cge_closure, swap(LAM GADJ)
        cge_shock LAM, value(1.1)
        cge_shock FX, elements(com_man.hhd) value(1.05)
        cge_shock tm, value(0)
    }
    * built-in equations replaced (version 0.9.3): government purchases of
    * services fixed above the base, exports of agricultural goods at the base,
    * and the intermediate demand of manufacturing, written by the user
    else if "`case'" == "replace" {
        quietly cge_synthetic, clear
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap'
        quietly cge_calibrate, `sigmas'
        cge_equation gs: QG(com_ser) = 1.1 * base(QG(com_ser)), replace(I7(com_ser))
        cge_equation qe: QE(com_agr) = base(QE(com_agr)), replace(T2(com_agr))
        cge_equation q5(c,a)$(sameas(a, act_man) & base(QINT(c, a)) > 0): QINT(c, a) = base(QINT(c, a)) / base(QINTA(a)) * QINTA(a), replace(Q5)
        cge_shock tm, value(0)
    }
    * A block declared with cge_nest (version 0.11.0): two kinds of labour in a
    * nest of 1.5 below a top of 0.8 with capital, a payroll tax, and its cut
    else if "`case'" == "cgenest" {
        quietly cge_synthetic, clear nests
        quietly cge_sam, labels(account)
        quietly cge_map, activities(act_agr act_man act_ser act_ene) commodities(com_agr com_man com_ser com_ene) ///
            factors(lab_hi lab_lo cap) households(hhd) government(gov) savinv(sav) row(row)             ///
            dirtax(tax_dir) saltax(tax_sal) imptax(tax_imp) factortax(tax_pay:lab_hi)
        quietly cge_calibrate, `sigmas'
        quietly cge_nest begin va(a), output(QVA(a)) price(PVA(a)) s(0.8) efficiency(ad(a) / base(ad(a))) replace(Q3)
        quietly cge_nest nest labour, s(1.5)
        foreach f in lab_hi lab_lo cap {
            quietly cge_nest input QF(`f', a), price(W(`f') * WFDIST(`f', a) * (1 + tf(`f', a))) units(af(`f')) ///
                `=cond("`f'" == "cap", "", "in(labour)")' replace(Q4(`f', a))
        }
        quietly cge_nest end
        cge_shock tf, elements(lab_hi) scale(0.5)
        cge_shock tm, value(0)
    }
    * A nest of capital and manufactures, with VAT not every activity recovers
    else if "`case'" == "nestvat" {
        quietly cge_synthetic, clear vat
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap' vattax(tax_vat)
        quietly cge_calibrate, `sigmas' vatcredit(act_agr:0 act_ser:0.5) nests(km: cap com_man) sigmanest(0.5)
        quietly cge_closure, factors(cap:specific)
        cge_shock tv, scale(1.2)
    }
    * functions and macros of the user language (version 0.9.7), in user
    * variables and in an equation that determines a free variable
    else if "`case'" == "functions" {
        quietly cge_synthetic, clear institutions
        quietly cge_sam, labels(account)
        quietly cge_map, `instmap'
        quietly cge_calibrate, `sigmas'
        cge_set goods = c, except(com_ser)
        cge_set map(a,c) = act_agr.com_agr act_man.com_man
        cge_macro ces(x, y, d, r) = (d * x^(-r) + (1 - d) * y^(-r))^(-1 / r)
        cge_macro rel(v) = v / CPI
        cge_variable F1 = max(QA(act_agr), QA(act_man), 120) + min(QA(act_agr), QA(act_man)) + abs(QA(act_agr) - 120)
        cge_variable F2 = sqr(PQ(com_man)) + log10(QA(act_ser)) + ifthen(tm(com_man) > 0.05 & tm(com_agr) > 0, QM(com_man), 1)
        cge_variable F3 = prod(c, PQ(c)) + smax(c, QE(c)) + smin(c$(goods(c)), QA(act_man) / QE(c)) + card(c) + card(map)
        cge_variable F4 = smax(map(a,c), QA(a) + QE(c)) * prod((c,h)$(base(QH(c, h)) > 0), QH(c, h) / base(QH(c, h)))
        cge_variable CQ(goods) = ces(QD(goods), QM(goods), 0.5, 0.5)
        cge_variable RP(c) = rel(PQ(c))
        cge_variable LAM, value(1)
        cge_equation lam: LAM * max(base(QG(com_ser)), QG(com_agr)) = QG(com_ser)
        cge_shock tm, value(0)
    }
    * attributes of variables (version 0.9.8): bounds that do not bind, scales
    * and starting levels, of model and user variables
    else if "`case'" == "bounds" {
        quietly cge_synthetic, clear institutions
        quietly cge_sam, labels(account)
        quietly cge_map, `instmap'
        quietly cge_calibrate, `sigmas'
        cge_variable RP(c) = PQ(c) / CPI
        cge_bound QM, lower(0.5) upper(2) relative
        cge_bound PQ(com_man), lower(0.5)
        cge_bound QF, elements(lab.act_agr cap.act_man) lower(1)
        cge_bound RP, lower(0.8) upper(1.25)
        cge_bound QA, scale(1000)
        cge_bound YI(hhd), scale(5)
        cge_bound EXR, level(1.2)
        cge_bound QE, level(1.1) relative
        cge_shock tm, value(0)
    }
    * with constraints, solved as a mixed complementarity problem: the scales
    * and starting levels, a quota that binds and a limit that does not, whose
    * room and marginal GAMS reports
    else if "`case'" == "boundscon" {
        quietly cge_synthetic, clear
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap'
        quietly cge_calibrate, `sigmas'
        cge_bound QM, lower(0.5) upper(2) relative
        cge_bound QA, scale(1000)
        cge_bound EXR, level(1.2)
        cge_constraint QM, elements(com_man) upper(1.02) scale
        cge_constraint QE, elements(com_agr) upper(2) scale
        cge_shock tm, value(0)
    }
    * conditions at the solve (version 0.43.0): a tax on the absorption of the
    * goods where on(c), added to government revenue; the scenario takes
    * com_agr out and brings com_man in, and GAMS solves the structure of the
    * scenario
    else if "`case'" == "condsolve" {
        quietly cge_synthetic, clear health
        quietly cge_sam, labels(account)
        quietly cge_map, `hltmap'
        quietly cge_calibrate, `sigmas'
        cge_options, conditions(solve)
        cge_parameter on(c), values(com_agr:1 com_man:0 com_ser:0 com_hlt:0)
        cge_variable TXC(c)$(on(c)) = 0.05 * PQ(c) * QQ(c)
        cge_variable TXS = sum(c$(on(c)), TXC(c)), add(I8)
        cge_shock on, elements(com_man) value(1)
        cge_shock on, elements(com_agr) value(0)
    }
    quietly cge_solve, name(`case') tolerance(1e-12)
    assert r(converged) == 1
    if "`phase'" == "export" {
        cge_gams using `"`dir'/`case'"', sim(`case') replace
    }
    else {
        * cases that GAMS did not solve (constraints with a solver that is not an MCP solver)
        capture confirm file `"`dir'/`case'/cge_`case'.csv"'
        if _rc continue
        cge_gams using `"`dir'/`case'"', sim(`case') compare noexport
        post `post' ("`case'") ("`case'") (r(base_maxdiff)) (r(maxdiff)) (r(modelstat)) (r(base_modelstat)) ///
            (r(walras)) (r(N_compared))
    }
}
* Dynamic runs (version 0.5.3): every period exported, and solved by GAMS in
* order, each from the solution of the period before
local dyncommon capital(cap) depreciation(0.05) rental(0.15) growth(lab:0.02) population(0.02) ///
    govgrowth(0.03) foreigngrowth(0.01)
capture program drop _donor_exit _debt_relief
program define _donor_exit
    args t
    if `t' >= 2 cge_shock trshir, value(0)
end
program define _debt_relief
    args t
    if `t' == 2 cge_shock fdebt, scale(0.5)
end
capture program drop _tariff_cut
program define _tariff_cut
    args t
    if `t' == 2 cge_shock tm, value(0)
end
foreach case in dyninst dynhealth dyndebt dynlag dynfore {
    display as text _n "{hline 60}" _n "Case " as result "`case'"
    if "`case'" == "dyninst" {
        * LES demand, whose subsistence quantities grow with population
        quietly cge_synthetic, clear institutions
        quietly cge_sam, labels(account)
        quietly cge_map, `instmap'
        quietly cge_calibrate, `sigmas' incelas(0.6 1 1.4) frisch(-2 -3)
        quietly cge_dynamic, name(dyninst) periods(0/3) capital(cap) depreciation(0.06) rental(0.12) ///
            growth(lab:0.025) population(0.025) govgrowth(0.03) foreigngrowth(0.02) tfp(0.02 0.01 0)
    }
    else if "`case'" == "dynhealth" {
        * the health link, capital specific to each activity, efficiency
        * calibrated to a growth target, and a donor exit from the insurance fund
        quietly cge_synthetic, clear health
        quietly cge_sam, labels(account)
        quietly cge_map, `hltmap'
        quietly cge_calibrate, `sigmas' healthcom(com_hlt) healthfac(lab) healthelas(0.3)
        quietly cge_closure, factors(cap:specific)
        quietly cge_dynamic, name(health) periods(0/3) `dyncommon' gdpgrowth(0.03)
        quietly cge_dynamic, name(dynhealth) periods(0/3) `dyncommon' baseline(health) shocks(_donor_exit)
    }
    else if "`case'" == "dyndebt" {
        * public debt, which grows with each period's deficit, and debt relief
        * in period 2
        quietly cge_synthetic, clear institutions
        quietly cge_sam, labels(account)
        quietly cge_map, `instmap'
        quietly cge_calibrate, `sigmas' debt(domestic:100 foreign:40) interest(domestic:0.05 foreign:0.03)
        quietly cge_closure, factors(cap:specific)
        quietly cge_dynamic, name(dyndebt) periods(0/3) `dyncommon' tfp(0.01) shocks(_debt_relief)
    }
    else if "`case'" == "dynlag" {
        * lags in user equations (version 0.9.2): government purchases that
        * adjust halfway to revenue each period, and changes in output from one
        * and two periods before
        quietly cge_synthetic, clear
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap'
        quietly cge_calibrate, `sigmas'
        cge_variable GL, value(1)
        cge_equation gl: GL = 0.5 * lag(GL) + 0.5 * YG / base(YG)
        cge_variable LAMG, value(1)
        cge_equation lamg: GADJ = LAMG * GL
        quietly cge_closure, swap(LAMG GADJ)
        cge_variable DQA(a) = QA(a) - lag(QA(a))
        cge_variable D2 = QA(act_man) - lag(QA(act_man), 2)
        quietly cge_dynamic, name(dynlag) periods(0/4) capital(cap) depreciation(0.05) rental(0.15) ///
            growth(lab:0.02) tfp(0.01) shocks(_tariff_cut)
    }
    else if "`case'" == "dynfore" {
        * perfect foresight (version 0.10.2): investment-driven savings with
        * investment that follows Tobin's q, which looks a period ahead, and a
        * tariff cut in period 2 known from the start; the period in a user
        * variable; leads beyond the last period continue its growth. GAMS
        * solves each period with the values of the periods around it that
        * the run found.
        quietly cge_synthetic, clear
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap'
        quietly cge_calibrate, `sigmas'
        quietly cge_closure, savinv(investment)
        cge_variable RK = W(cap) / CPI
        cge_variable Q, value(10)
        cge_equation qeq: Q = (lead(RK) + 0.95 * lead(Q)) / 1.05
        cge_variable IRULE = IADJ / (Q / base(Q))^2
        quietly cge_closure, swap(IRULE IADJ)
        cge_variable TP = tperiod + 10 * tfirst + 100 * tlast
        quietly cge_dynamic, name(dynfore) periods(0/4) capital(cap) depreciation(0.05) rental(0.10) ///
            growth(lab:0.02) shocks(_tariff_cut) foresight terminal(growth)
    }
    if "`phase'" == "export" {
        cge_gams using `"`dir'/`case'"', dynamic(`case') replace
    }
    else {
        capture confirm file `"`dir'/`case'/cge_`case'3.csv"'
        if _rc continue
        cge_gams using `"`dir'/`case'"', dynamic(`case') compare noexport
        post `post' ("`case'") ("`case'") (r(base_maxdiff)) (r(maxdiff)) (r(modelstat)) (r(base_modelstat)) ///
            (r(walras)) (r(N_compared))
    }
}
program drop _donor_exit _debt_relief _tariff_cut

* Standalone models (version 0.13.0), written whole in the user language:
* the standard model of examples/standard_model.do with the tariffs removed,
* and an exchange economy with investment-driven savings swapped in by a
* swap and a larger endowment
quietly findfile cge_model.ado
local exfile = subinstr(subinstr(`"`r(fn)'"', "\", "/", .), "ado/cge_model.ado", "examples/standard_model.do", .)
* Complementarity problems (version 0.14.0), solved by the semismooth Newton
* method and by PATH as MCP: MCPLIB josephy, an economy in the form of MPSGE
* with a technology that is not used, and many constraints of the standard
* model at once
foreach case in standalone exchange mcpjosephy mcptech manycons sacond mpsge mpsnest mpsaux mpsinest {
    display as text _n "{hline 60}" _n "Case " as result "`case'"
    if "`case'" == "mcpjosephy" {
        quietly cge_model new
        quietly cge_set i = x1 x2 x3 x4
        quietly cge_variable X(i), lower(0)
        quietly cge_equation F1: 3 * X(x1)^2 + 2 * X(x1) * X(x2) + 2 * X(x2)^2 + X(x3) + 3 * X(x4) - 6 >= 0, perp(X(x1))
        quietly cge_equation F2: 2 * X(x1)^2 + X(x1) + X(x2)^2 + 3 * X(x3) + 2 * X(x4) - 2 >= 0, perp(X(x2))
        quietly cge_equation F3: 3 * X(x1)^2 + X(x1) * X(x2) + 2 * X(x2)^2 + 2 * X(x3) + 3 * X(x4) - 1 >= 0, perp(X(x3))
        quietly cge_equation F4: X(x1)^2 + 3 * X(x2)^2 + 2 * X(x3) + 3 * X(x4) - 3 >= 0, perp(X(x4))
    }
    else if "`case'" == "mcptech" {
        quietly cge_model new
        quietly cge_set j = t1 t2
        quietly cge_parameter a(j), values(t1:1 t2:2)
        quietly cge_parameter b(j), values(t1:2 t2:1)
        quietly cge_parameter L = 10
        quietly cge_parameter K = 30
        quietly cge_variable Z(j), lower(0)
        quietly cge_variable W, lower(0)
        quietly cge_variable R, lower(0)
        quietly cge_equation PROFIT(j): a(j) * W + b(j) * R - 1 >= 0, perp(Z(j))
        quietly cge_equation LAB: L - sum(j, a(j) * Z(j)) >= 0, perp(W)
        quietly cge_equation CAP: K - sum(j, b(j) * Z(j)) >= 0, perp(R)
    }
    else if "`case'" == "manycons" {
        quietly cge_synthetic, clear
        quietly cge_sam, labels(account)
        quietly cge_map, `stdmap'
        quietly cge_calibrate, `sigmas'
        foreach a in act_agr act_man act_ser {
            quietly cge_constraint QA, elements(`a') upper(1) scale adjust(RA `a') up
        }
        quietly cge_constraint QM, elements(com_agr) upper(0.98) scale adjust(RM com_agr) up
        quietly cge_constraint QM, elements(com_man) upper(0.98) scale adjust(RM com_man) up
        quietly cge_shock qinv, scale(1.5)
    }
    * conditions at the solve (version 0.43.0): a subsidy, its price
    * effect and its total where sub(i) > 0; the scenario brings a in and
    * takes b out
    else if "`case'" == "sacond" {
        quietly cge_model new
        quietly cge_options, conditions(solve)
        quietly cge_set i = a b
        quietly cge_parameter sub(i), values(a:0 b:0.1)
        quietly cge_parameter d0(i), values(a:5 b:8)
        quietly cge_variable P(i), value(1)
        quietly cge_variable Q(i), value(d0(i))
        quietly cge_variable S(i)$(sub(i) > 0), value(sub(i) * d0(i))
        quietly cge_equation price(i): P(i) = 1 - 0.1$(sub(i) > 0)
        quietly cge_equation dem(i): Q(i) = d0(i) / P(i)
        quietly cge_equation sdef(i)$(sub(i) > 0): S(i) = sub(i) * Q(i)
        quietly cge_variable G = sum(i$(sub(i) > 0), S(i))
        quietly cge_shock sub, elements(a) value(0.2)
        quietly cge_shock sub, elements(b) value(0)
    }
    * models in the form of MPSGE (version 0.44.0), as box pairs: three
    * sectors over sets with a tax on labour raised; joint products, two
    * levels of nests and nested demand, with a free good and a technology
    * that does not pay
    else if "`case'" == "mpsge" {
        quietly cge_model new
        quietly cge_set s = agr man ser
        quietly cge_set g = s
        quietly cge_set f = lab cap
        quietly cge_set h = rich poor
        quietly cge_parameter id0(g,s), values(agr.agr:10 agr.man:20 agr.ser:5 man.agr:15 man.man:30 man.ser:20 ser.agr:5 ser.man:15 ser.ser:25)
        quietly cge_parameter fd0(f,s), values(lab.agr:30 lab.man:25 lab.ser:40 cap.agr:20 cap.man:30 cap.ser:35)
        quietly cge_parameter tf0(f,s), values(lab.man:0.2)
        quietly cge_parameter tf(f,s), values(lab.man:0.2)
        quietly cge_parameter y0(s), values(agr:80 man:156.25 ser:125)
        quietly cge_parameter ty0(s), values(man:0.2)
        quietly cge_parameter ty(s), values(man:0.2)
        quietly cge_parameter esub(s), values(agr:0.5 man:1 ser:1.5)
        quietly cge_parameter sh(h), values(rich:1.5 poor:0.8)
        quietly cge_parameter g0(g), values(agr:5 man:11.25 ser:20)
        quietly cge_parameter c0(g,h), values(agr.rich:15 agr.poor:25 man.rich:50 man.poor:30 ser.rich:40 ser.poor:20)
        quietly cge_parameter e0(f,h), values(lab.rich:45 lab.poor:50 cap.rich:60 cap.poor:25)
        quietly cge_mpsge sectors: Y(s)
        quietly cge_mpsge commodities: P(s) PF(f)
        quietly cge_mpsge consumers: HH(h) GOV
        quietly cge_mpsge prod:Y(s) s:0 va:esub(s)
        quietly cge_mpsge    o:P(s)  q:y0(s) p:(1-ty0(s)) a:GOV t:ty(s)
        quietly cge_mpsge    i:P(g)$(id0(g,s)) q:id0(g,s)
        quietly cge_mpsge    i:PF(f) q:fd0(f,s) p:(1+tf0(f,s)) va: a:GOV t:tf(f,s)
        quietly cge_mpsge demand:HH(h) s:sh(h)  d:P(g) q:c0(g,h)  e:PF(f) q:e0(f,h)
        quietly cge_mpsge demand:GOV s:0  d:P(g) q:g0(g)
        quietly cge_mpsge end, numeraire(PF(lab))
        quietly cge_shock tf, elements(lab.man) value(0.5)
    }
    else if "`case'" == "mpsnest" {
        quietly cge_model new
        quietly cge_parameter te0 = 0.1
        quietly cge_parameter te = 0.1
        quietly cge_parameter tl0 = 0.2
        quietly cge_parameter tl = 0.2
        quietly cge_parameter zq = 6
        quietly cge_parameter nend = 20
        quietly cge_mpsge sectors: X Y Z
        quietly cge_mpsge commodities: PD PE PY PL PK PN
        quietly cge_mpsge consumers: HH GOV
        quietly cge_mpsge prod:X s:0 t:2 va:1.2 kn(va):0.6  o:PD q:64  o:PE q:40 p:(1-te0) a:GOV t:te
        quietly cge_mpsge    i:PN q:20  i:PL q:25 p:(1+tl0) va: a:GOV t:tl  i:PK q:30 kn:  i:PY q:20 kn:
        quietly cge_mpsge prod:Y s:0.8  o:PY q:50  i:PL q:30  i:PK q:20
        quietly cge_mpsge prod:Z s:1  o:PY q:10  i:PL q:zq  i:PK q:zq
        quietly cge_mpsge demand:HH s:0.7 tr:1.5  d:PD q:64 tr:  d:PE q:36 tr:  d:PY q:25  e:PL q:55  e:PK q:50  e:PN q:nend
        quietly cge_mpsge demand:GOV  d:PE q:4  d:PY q:5
        quietly cge_mpsge end, numeraire(PL)
        quietly cge_bound Z, level(0)
        quietly cge_shock te, value(0.3)
    }
    * auxiliary variables and constraints (version 0.45.0): an equal-yield
    * tax and a floor on the real wage that binds
    else if "`case'" == "mpsaux" {
        quietly cge_model new
        quietly cge_parameter kend = 90
        quietly cge_parameter grev = 10
        quietly cge_mpsge sectors: X Y W
        quietly cge_mpsge commodities: PX PY PL PK PW
        quietly cge_mpsge consumers: CONS GOVT
        quietly cge_mpsge auxiliary: TAU U
        quietly cge_mpsge prod:X s:0.5  o:PX q:100 p:0.9 a:GOVT n:TAU  i:PL q:40  i:PK q:50
        quietly cge_mpsge prod:Y s:1.5  o:PY q:100  i:PL q:60  i:PK q:40
        quietly cge_mpsge prod:W s:1  o:PW q:200  i:PX q:100  i:PY q:100
        quietly cge_mpsge demand:CONS  d:PW q:190  e:PL q:100  e:PL q:(-100) r:U  e:PK q:kend
        quietly cge_mpsge demand:GOVT  d:PW q:10
        quietly cge_mpsge constraint:TAU GOVT =e= grev * PW
        quietly cge_mpsge constraint:U PL =g= PW
        quietly cge_mpsge report: v:XL i:PL prod:X  v:WC w:CONS
        quietly cge_mpsge end, numeraire(PL) start(TAU:0.1)
        quietly cge_shock kend, value(70)
    }
    * nests indexed by a set (version 0.46.0): Armington nests of each
    * good within a nest m, a tariff removed
    else if "`case'" == "mpsinest" {
        quietly cge_model new
        quietly cge_set g = a b
        quietly cge_parameter dd0(g), values(a:50 b:40)
        quietly cge_parameter mm0(g), values(a:30 b:20)
        quietly cge_parameter ld0(g), values(a:30 b:25)
        quietly cge_parameter kd0(g), values(a:20 b:15)
        quietly cge_parameter sig(g), values(a:4 b:1.5)
        quietly cge_parameter tm0(g), values(a:0.1 b:0)
        quietly cge_parameter tm(g), values(a:0.1 b:0)
        quietly cge_mpsge sectors: C Y(g) M(g)
        quietly cge_mpsge commodities: PC PD(g) PM(g) PL PK PFX
        quietly cge_mpsge consumers: RA GOV
        quietly cge_mpsge prod:C s:0.5 m:1.5 g.tl(m):sig(g) va:1
        quietly cge_mpsge    o:PC q:(200 + sum(g, tm0(g) * mm0(g)))
        quietly cge_mpsge    i:PD(g) q:dd0(g) g.tl:
        quietly cge_mpsge    i:PM(g) q:mm0(g) p:(1+tm0(g)) g.tl: a:GOV t:tm(g)
        quietly cge_mpsge    i:PL q:40 va:  i:PK q:20 va:
        quietly cge_mpsge prod:Y(g) s:1  o:PD(g) q:dd0(g)  i:PL q:ld0(g)  i:PK q:kd0(g)
        quietly cge_mpsge prod:M(g)  o:PM(g) q:mm0(g)  i:PFX q:mm0(g)
        quietly cge_mpsge demand:RA  d:PC q:200  e:PL q:95  e:PK q:55  e:PFX q:50
        quietly cge_mpsge demand:GOV  d:PC q:(sum(g, tm0(g) * mm0(g)))
        quietly cge_mpsge end, numeraire(PL)
        quietly cge_shock tm, value(0)
    }
    else if "`case'" == "standalone" {
        preserve
        quietly do `"`exfile'"'
        restore
        quietly cge_shock, reset
        quietly cge_shock tm, value(0)
        quietly cge_shock QFS, elements(lab) scale(1.05)
    }
    else {
        quietly cge_model new
        quietly cge_set g = g1 g2 g3
        quietly cge_set h = h1 h2
        quietly cge_parameter alpha(h,g), values(h1.g1:0.2 h1.g2:0.5 h1.g3:0.3 h2.g1:0.6 h2.g2:0.1 h2.g3:0.3)
        quietly cge_parameter e(h,g), values(h1.g1:10 h1.g2:2 h1.g3:4 h2.g1:3 h2.g2:8 h2.g3:5)
        quietly cge_variable P(g), value(1)
        quietly cge_variable Y(h) = sum(g, P(g) * e(h,g))
        quietly cge_variable X(h,g) = alpha(h,g) * Y(h) / P(g)
        quietly cge_variable PNUM, value(1) fixed
        quietly cge_variable WALRAS, value(0)
        quietly cge_equation NUM: P(g1) = PNUM
        quietly cge_equation MKT(g): sum(h, X(h,g)) = sum(h, e(h,g)) + WALRAS
        quietly cge_shock e, elements(h1.g1) value(15)
        quietly cge_shock PNUM, value(2)
    }
    quietly cge_solve, name(`case') tolerance(1e-12)
    assert r(converged) == 1
    if "`phase'" == "export" {
        cge_gams using `"`dir'/`case'"', sim(`case') replace
    }
    else {
        capture confirm file `"`dir'/`case'/cge_`case'.csv"'
        if _rc continue
        cge_gams using `"`dir'/`case'"', sim(`case') compare noexport
        post `post' ("`case'") ("`case'") (r(base_maxdiff)) (r(maxdiff)) (r(modelstat)) (r(base_modelstat)) ///
            (r(walras)) (r(N_compared))
    }
}

* Nonlinear programmes of standalone models (version 0.15.0), solved by the
* interior-point method and by an NLP solver (IPOPT by default): Hock and
* Schittkowski's problem 71, balancing a matrix by cross entropy, and a
* frontier whose start lies outside a binding bound
foreach case in nlphs071 nlpentropy nlpfrontier {
    display as text _n "{hline 60}" _n "Case " as result "`case'"
    quietly cge_model new
    if "`case'" == "nlphs071" {
        quietly cge_set i = x1 x2 x3 x4
        quietly cge_parameter x0(i), values(x1:1 x2:5 x3:5 x4:1)
        quietly cge_variable X(i), value(x0(i))
        quietly cge_variable S, value(0)
        quietly cge_equation G1: X(x1) * X(x2) * X(x3) * X(x4) - S = 25
        quietly cge_equation G2: sum(i, X(i)^2) = 40
        quietly cge_bound X, lower(1) upper(5)
        quietly cge_bound S, lower(0)
        local obj minimize(X(x1) * X(x4) * (X(x1) + X(x2) + X(x3)) + X(x3))
    }
    else if "`case'" == "nlpentropy" {
        quietly cge_set r = r1 r2 r3
        quietly cge_set c = c1 c2 c3 c4
        quietly cge_parameter a(r,c), values(r1.c1:10 r1.c2:5 r1.c3:2 r1.c4:8 r2.c1:3 r2.c2:12 r2.c3:6 r2.c4:1 ///
            r3.c1:4 r3.c2:2 r3.c3:9 r3.c4:7)
        quietly cge_parameter u(r), values(r1:30 r2:20 r3:19)
        quietly cge_parameter v(c), values(c1:20 c2:21 c3:16 c4:12)
        quietly cge_variable X(r,c), value(a(r,c))
        quietly cge_equation ROW(r): sum(c, X(r,c)) = u(r)
        quietly cge_equation COL(c)$(ord(c) < card(c)): sum(r, X(r,c)) = v(c)
        quietly cge_bound X, lower(0)
        local obj minimize(sum((r,c), X(r,c) * ln(X(r,c) / a(r,c))))
    }
    else {
        quietly cge_set g = g1 g2 g3
        quietly cge_parameter alpha(g) = ord(g) / 6
        quietly cge_parameter R2 = 100
        quietly cge_variable X(g), value(5)
        quietly cge_equation FR: sum(g, X(g)^2) = R2
        quietly cge_bound X, lower(0)
        quietly cge_bound X(g1), upper(3)
        * a scenario: a larger frontier
        quietly cge_shock R2, value(121)
        local obj maximize(sum(g, alpha(g) * ln(X(g))))
    }
    quietly cge_solve, name(`case') tolerance(1e-12) `obj'
    assert r(converged) == 1
    if "`phase'" == "export" {
        cge_gams using `"`dir'/`case'"', sim(`case') replace
    }
    else {
        capture confirm file `"`dir'/`case'/cge_`case'.csv"'
        if _rc continue
        cge_gams using `"`dir'/`case'"', sim(`case') compare noexport
        post `post' ("`case'") ("`case'") (r(base_maxdiff)) (r(maxdiff)) (r(modelstat)) (r(base_modelstat)) ///
            (r(walras)) (r(N_compared))
    }
}

* Mixed-integer programmes (version 0.18.0), solved by branch and bound and
* by SCIP as MINLP: a knapsack of binary choices, with a unique optimum, and
* integer least squares
foreach case in miknap miils {
    display as text _n "{hline 60}" _n "Case " as result "`case'"
    quietly cge_model new
    if "`case'" == "miknap" {
        quietly cge_set i = i1 i2 i3 i4 i5 i6 i7 i8
        quietly cge_parameter v(i), values(i1:15 i2:12 i3:11 i4:5 i5:13 i6:9 i7:10 i8:6)
        quietly cge_parameter w(i), values(i1:8 i2:5 i3:6 i4:3 i5:7 i6:4 i7:6 i8:2)
        quietly cge_variable X(i), value(0.5)
        quietly cge_variable S, value(1)
        quietly cge_equation CAP: sum(i, w(i) * X(i)) + S = 20
        quietly cge_bound X, binary
        quietly cge_bound S, lower(0)
        local obj maximize(sum(i, v(i) * X(i)))
    }
    else {
        quietly cge_variable X, value(1)
        quietly cge_variable Y, value(1)
        quietly cge_variable S, value(1.5)
        quietly cge_equation CAP: X + Y + S = 3.5
        quietly cge_bound X, lower(0) upper(10)
        quietly cge_bound Y, lower(0) upper(10)
        quietly cge_bound X, integer
        quietly cge_bound Y, integer
        quietly cge_bound S, lower(0)
        local obj minimize((X - 2.4)^2 + (Y - 1.6)^2)
    }
    quietly cge_solve, name(`case') `obj'
    assert r(converged) == 1
    if "`phase'" == "export" {
        cge_gams using `"`dir'/`case'"', sim(`case') replace
    }
    else {
        capture confirm file `"`dir'/`case'/cge_`case'.csv"'
        if _rc continue
        cge_gams using `"`dir'/`case'"', sim(`case') compare noexport
        post `post' ("`case'") ("`case'") (r(base_maxdiff)) (r(maxdiff)) (r(modelstat)) (r(base_modelstat)) ///
            (r(walras)) (r(N_compared))
    }
}

* A named model (version 0.17.0): two markets of a standalone model solved on
* their own after a shock, with the value of their sales outside the model at
* its level; GAMS solves model cgesub with the variable outside it fixed
display as text _n "{hline 60}" _n "Case " as result "namedmodel"
quietly cge_model new
quietly cge_set g = g1 g2
quietly cge_parameter a(g), values(g1:10 g2:20)
quietly cge_variable P(g), value(1)
quietly cge_variable Q(g), value(1)
quietly cge_equation DEM(g): Q(g) = a(g) / sqrt(P(g))
quietly cge_equation SUP(g): Q(g) = 2 * P(g)^2
quietly cge_variable TOT = sum(g, P(g) * Q(g))
quietly cge_model define markets = DEM SUP
quietly cge_shock a, elements(g1) value(40)
quietly cge_solve, name(namedmodel) model(markets) tolerance(1e-12)
assert r(converged) == 1
if "`phase'" == "export" {
    cge_gams using `"`dir'/namedmodel"', sim(namedmodel) replace
}
else {
    capture confirm file `"`dir'/namedmodel/cge_namedmodel.csv"'
    if !_rc {
        cge_gams using `"`dir'/namedmodel"', sim(namedmodel) compare noexport
        post `post' ("namedmodel") ("namedmodel") (r(base_maxdiff)) (r(maxdiff)) (r(modelstat)) (r(base_modelstat)) ///
            (r(walras)) (r(N_compared))
    }
}

* Labels that are the names of indexes (version 0.23.0): labels g1 to g3 of
* a set whose aliases are g2 and g3, in sums over g2 and g3 within equations
* over g and a parameter's definition; the GAMS program quotes the labels
display as text _n "{hline 60}" _n "Case " as result "labalias"
quietly cge_model new
quietly cge_set g = g1 g2 g3
quietly cge_parameter a(g,g2) = ord(g)^2 * ord(g2)
quietly cge_parameter b(g,g2) = ord(g) * ord(g2)^2
quietly cge_parameter c(g) = sum(g2, a(g,g2))
quietly cge_parameter d(g), values(g1:1 g2:2 g3:3)
quietly cge_variable X(g), value(1)
quietly cge_variable Y(g), value(1)
quietly cge_equation EX(g): X(g) = sum(g2, a(g,g2) * d(g2)) / (1 + X(g)) + c(g)
quietly cge_equation EY(g): Y(g) = sum(g2, sum(g3, b(g2,g3) * X(g3))) / d(g)
quietly cge_shock d, elements(g2) value(5)
quietly cge_solve, name(labalias) tolerance(1e-12)
assert r(converged) == 1
if "`phase'" == "export" {
    cge_gams using `"`dir'/labalias"', sim(labalias) replace
}
else {
    capture confirm file `"`dir'/labalias/cge_labalias.csv"'
    if !_rc {
        cge_gams using `"`dir'/labalias"', sim(labalias) compare noexport
        post `post' ("labalias") ("labalias") (r(base_maxdiff)) (r(maxdiff)) (r(modelstat)) (r(base_modelstat)) ///
            (r(walras)) (r(N_compared))
    }
}

* Three and four indexes (version 0.25.0): a standalone model with a
* variable, an equation and parameters over three and four indexes and a sum
* over a set of triples; GAMS declares them over (AC, AC, AC)
display as text _n "{hline 60}" _n "Case " as result "multiindex"
quietly cge_model new
quietly cge_set i = p1 p2
quietly cge_set j = q1 q2 q3
quietly cge_set k = r1 r2
quietly cge_parameter a(i,j,k) = 100 * ord(i) + 10 * ord(j) + ord(k)
quietly cge_set m(i,j,k) = p1.q1.r1 p1.q2.r2 p2.q3.r1
quietly cge_parameter b(i,j,k,i2) = a(i,j,k) * ord(i2)
quietly cge_variable X(i,j,k), value(10)
quietly cge_equation EX(i,j,k): X(i,j,k)^2 = a(i,j,k)
quietly cge_variable Y(i,j,k)$(m(i,j,k)), value(1)
quietly cge_equation EY(i,j,k)$(m(i,j,k)): Y(i,j,k) * X(i,j,k) = sum(i2, b(i,j,k,i2))
quietly cge_variable T = sum(m(i,j,k), Y(i,j,k)) + sum((i,j,k), X(i,j,k))
quietly cge_shock a, elements(p2.q3.r1) value(400)
quietly cge_solve, name(multiindex) tolerance(1e-12)
assert r(converged) == 1
if "`phase'" == "export" {
    cge_gams using `"`dir'/multiindex"', sim(multiindex) replace
}
else {
    capture confirm file `"`dir'/multiindex/cge_multiindex.csv"'
    if !_rc {
        cge_gams using `"`dir'/multiindex"', sim(multiindex) compare noexport
        post `post' ("multiindex") ("multiindex") (r(base_maxdiff)) (r(maxdiff)) (r(modelstat)) (r(base_modelstat)) ///
            (r(walras)) (r(N_compared))
    }
}

* Lags and leads on ordered sets (version 0.26.0): capital accumulated by
* K(t-1), a circular lead and a lead beyond the set (0); the equations reach
* GAMS written out with the labels
display as text _n "{hline 60}" _n "Case " as result "lagindex"
quietly cge_model new
quietly cge_set t = y1 y2 y3 y4 y5
quietly cge_parameter inv(t) = 10 * ord(t)
quietly cge_variable K(t), value(100)
quietly cge_equation K0(t)$(ord(t) == 1): K(t) = 100
quietly cge_equation KA(t)$(ord(t) > 1): K(t) = 0.9 * K(t-1) + inv(t-1)
quietly cge_variable Q(t), value(10)
quietly cge_equation EQ(t): Q(t)^2 = K(t++1) + K(t+1)
quietly cge_shock inv, elements(y2) value(40)
quietly cge_solve, name(lagindex) tolerance(1e-12)
assert r(converged) == 1
if "`phase'" == "export" {
    cge_gams using `"`dir'/lagindex"', sim(lagindex) replace
}
else {
    capture confirm file `"`dir'/lagindex/cge_lagindex.csv"'
    if !_rc {
        cge_gams using `"`dir'/lagindex"', sim(lagindex) compare noexport
        post `post' ("lagindex") ("lagindex") (r(base_maxdiff)) (r(maxdiff)) (r(modelstat)) (r(base_modelstat)) ///
            (r(walras)) (r(N_compared))
    }
}

* Linked regions (version 0.12.0): a free-trade area between the synthetic
* SAM and its institutions layout; each region's solution, with its world
* prices and tariffs from the links as parameters, solved by GAMS on its own
display as text _n "{hline 60}" _n "Case " as result "linked"
capture cge_region clear
quietly cge_synthetic, clear
quietly cge_sam, labels(account)
quietly cge_map, `stdmap'
quietly cge_calibrate, `sigmas'
quietly cge_region add A
quietly cge_synthetic, clear institutions
quietly cge_sam, labels(account)
quietly cge_map, `instmap'
quietly cge_calibrate, `sigmas'
quietly cge_region add B, units(2)
preserve
clear
input str4 exporter str4 importer str8 commodity double value double tariff
A B com_agr 8 .
A B com_man 24 0.08
A B com_ser 6 .
B A com_agr 10 .
B A com_man 30 .
B A com_ser 5 0
end
quietly cge_region trade, exporter(exporter) importer(importer) commodity(commodity) value(value) tariff(tariff)
restore
quietly cge_region tariff, from(A B) to(A B) value(0)
quietly cge_region solve, name(linked) tolerance(1e-12)
foreach r in A B {
    quietly cge_region select `r'
    if "`phase'" == "export" {
        cge_gams using `"`dir'/linked_`r'"', sim(linked) replace
    }
    else {
        capture confirm file `"`dir'/linked_`r'/cge_linked.csv"'
        if _rc continue
        cge_gams using `"`dir'/linked_`r'"', sim(linked) compare noexport
        post `post' ("linked_`r'") ("linked") (r(base_maxdiff)) (r(maxdiff)) (r(modelstat)) (r(base_modelstat)) ///
            (r(walras)) (r(N_compared))
    }
}
cge_region clear

* A scenario loop (version 0.9.9): GAMS solves the scenarios in order, each
* from the solution of the one before, as cge_loop does; a shock in place is
* part of every scenario
display as text _n "{hline 60}" _n "Case " as result "loop"
quietly cge_synthetic, clear institutions
quietly cge_sam, labels(account)
quietly cge_map, `instmap'
quietly cge_calibrate, `sigmas'
cge_shock tm, elements(com_agr) value(0)
cge_loop, name(loop) values(tm(com_man) = 0 0.5 1 1.5; QFS(lab) = 1 1.02 1.04 1.06; qg(com_ser) = 1 1.1 1 0.9) ///
    scale tolerance(1e-12)
assert r(N_converged) == 4
if "`phase'" == "export" {
    cge_gams using `"`dir'/loop"', loop(loop) replace
}
else {
    capture confirm file `"`dir'/loop/cge_loop4.csv"'
    if !_rc {
        cge_gams using `"`dir'/loop"', loop(loop) compare noexport
        post `post' ("loop") ("loop") (r(base_maxdiff)) (r(maxdiff)) (r(modelstat)) (r(base_modelstat)) ///
            (r(walras)) (r(N_compared))
    }
}

if "`phase'" == "compare" {
    postclose `post'
    use `"`dir'/export_check.dta"', clear
    export delimited using `"`dir'/export_check.csv"', replace
    list, noobs abbreviate(16)
}
