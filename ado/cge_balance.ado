*! cge_balance.ado  v0.58.0  2026-12-03
*! cge-stata: balance a SAM by RAS or cross entropy, keeping signs, zeros and
*! fixed cells (docs/sam_tools.md, Section 5)
*!
*! Author: Mustapha Wasseja Mohammed
*! Requires: Stata 13+

program define cge_balance, rclass
    version 13.0
    syntax [, METHod(string) TARGets(string) TOTals(string) FIXed(string) ///
        TOLerance(real 1e-10) ITERate(integer -1) NODisplay RELiability(string) ERRors(string)]

    if "`method'" == "" local method ras
    local method = strlower("`method'")
    if !inlist("`method'", "ras", "ce") {
        display as error "method() is ras or ce"
        exit 198
    }
    if "`targets'" == "" local targets average
    if "`method'" == "ce" & "`targets'" != "average" {
        display as error "targets() applies to method(ras); give known totals with totals()"
        exit 198
    }
    if !inlist("`targets'", "average", "rows", "columns") {
        display as error "targets() is average, rows or columns"
        exit 198
    }
    if `tolerance' <= 0 {
        display as error "tolerance() must be positive"
        exit 198
    }
    * reliability weights of the cells, or relative standard errors (from
    * version 0.58.0)
    if `"`reliability'"' != "" & `"`errors'"' != "" {
        display as error "give reliability() or errors(), not both"
        exit 198
    }
    local weighted = (`"`reliability'`errors'"' != "")
    * with weights both methods take Newton steps
    if `iterate' < 0 local iterate = cond("`method'" == "ras" & !`weighted', 10000, 100)
    _cge_load
    mata: _cge_balance("`method'", "`targets'", st_local("totals"), st_local("fixed"), ///
        `tolerance', `iterate', ("`nodisplay'" == ""), st_local("reliability"), st_local("errors"))
    return add
end
