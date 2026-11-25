*! cge_calibrate.ado  v0.53.0  2026-11-25
*! cge-stata: calibrate the model to the mapped SAM
*! Computes base values and parameters and checks benchmark replication
*!
*! Author: Mustapha Wasseja Mohammed
*! Requires: Stata 13+

program define cge_calibrate, rclass
    version 13.0
    * a standalone model has no SAM (from version 0.13.0)
    _cge_load
    mata: _cge_need_sam()
    syntax , sigmava(numlist >0) sigmaq(numlist >0) sigmat(numlist >0) ///
        [FQuantities(name) INCelas(numlist >0) FRISch(numlist) SIGMAA(numlist >=0) ///
        healthcom(namelist) healthfac(namelist) healthelas(numlist >=0)          ///
        VATCredit(string) DEBT(string) INTerest(string) DEBTHolders(string)     ///
        FOReignborrowing(string) EXPORTOnly(namelist) EXPORTDemand(string)      ///
        UNEMPloyment(string) WAGECurve(string) MINWage(string) SMOOTHing(string)        ///
        SICKDays(string) SICKElas(string) MORTality(string) MORTElas(string)           ///
        NESTs(string) SIGMANest(string) SIGMAAC(string) FACTORAbroad(string)               ///
        EMISsions(name) GWP(string) EMBodied(string) BORDERshare(string)]

    if "`fquantities'" != "" confirm matrix `fquantities'
    if "`emissions'" != "" confirm matrix `emissions'

    _cge_load
    mata: _cge_calibrate("`sigmava'", "`sigmaq'", "`sigmat'", "`fquantities'", ///
        "`incelas'", "`frisch'", "`sigmaa'", "`healthcom'", "`healthfac'", "`healthelas'", ///
        strtrim(st_local("vatcredit")), strtrim(st_local("debt")), strtrim(st_local("interest")), ///
        strtrim(st_local("debtholders")), strtrim(st_local("foreignborrowing")), "`exportonly'", ///
        strtrim(st_local("exportdemand")), strtrim(st_local("unemployment")),                 ///
        strtrim(st_local("wagecurve")), strtrim(st_local("minwage")), strtrim(st_local("smoothing")), ///
        strtrim(st_local("sickdays")), strtrim(st_local("sickelas")), strtrim(st_local("mortality")),  ///
        strtrim(st_local("mortelas")), strtrim(st_local("nests")), strtrim(st_local("sigmanest")),     ///
        strtrim(st_local("sigmaac")), strtrim(st_local("factorabroad")), "`emissions'",          ///
        strtrim(st_local("gwp")), strtrim(strlower(st_local("embodied"))), strtrim(st_local("bordershare")))
    return add
end
