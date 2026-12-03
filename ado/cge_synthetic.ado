*! cge_synthetic.ado  v0.58.0  2026-12-03
*! cge-stata: load the synthetic social accounting matrix (SAM)
*! Loads a bundled synthetic SAM and reports its balance
*!
*! Author: Mustapha Wasseja Mohammed
*! Requires: Stata 13+

program define cge_synthetic, rclass
    version 13.0
    syntax [, CLEAR NATional INStitutions MARgins TERritorial MULTiproduct NONimported SUT HEALTH UNBalanced VAT HOME TRADE ///
        FACTORTax NESTs SECTors(integer 0) HOUSEholds(integer 1) SEED(integer 12345) DENSity(real 0.5) NOISE(real 0) ///
        SAVing(string asis)]

    * A SAM of any size (from version 0.58.0)
    if `sectors' > 0 {
        if "`national'`institutions'`margins'`territorial'`multiproduct'`nonimported'`sut'`health'`unbalanced'`vat'`home'`trade'`factortax'`nests'" != "" {
            display as error "sectors() builds a SAM of its own layout; it does not take a layout option"
            exit 198
        }
        if `sectors' > 2000 {
            display as error "sectors() is at most 2,000"
            exit 198
        }
        if `households' < 1 | `households' > 1000 {
            display as error "households() is from 1 to 1,000"
            exit 198
        }
        if `seed' < 1 | `seed' > 2147483646 {
            display as error "seed() is from 1 to 2,147,483,646"
            exit 198
        }
        if `density' <= 0 | `density' > 1 {
            display as error "density() is above 0 and at most 1"
            exit 198
        }
        if `noise' < 0 | `noise' > 1 {
            display as error "noise() is from 0 to 1"
            exit 198
        }
        local savefile
        local savereplace 0
        if `"`saving'"' != "" {
            gettoken savefile rest : saving, parse(",")
            local rest : subinstr local rest "," ""
            local rest = strtrim(`"`rest'"')
            if !inlist(`"`rest'"', "", "replace") {
                display as error "saving() takes a file name and the option replace"
                exit 198
            }
            local savereplace = (`"`rest'"' == "replace")
            local savefile = strtrim(`"`savefile'"')
        }
        local nacc = 2 * `sectors' + `households' + 9
        if `"`savefile'"' == "" {
            if `nacc' + 1 > c(maxvar) {
                display as error "the SAM has `nacc' accounts, more than fit as variables (set maxvar); write it with saving()"
                exit 900
            }
            if c(changed) & "`clear'" == "" error 4
            clear
        }
        _cge_load
        mata: _cge_synthetic_size(`sectors', `households', `seed', `density', `noise', st_local("savefile"), `savereplace')
        local tot = strtrim(string(r(total), "%20.2f"))
        display as text _n "Synthetic SAM generated: " as result `sectors' as text " sectors, " as result `households' ///
            as text " " plural(`households', "household group") as text ", seed " as result `seed' _continue
        if `noise' > 0 display as text ", noise " as result `noise' _continue
        display ""
        display as text "Accounts: " as result r(N_accounts) as text "; total " as result "`tot'"
        display as text "Largest row-column imbalance: " as result %9.2e r(maxdiff)
        if `"`savefile'"' != "" display as text `"Written to `savefile'; read it with cge_sam using `savefile', direct"'
        return add
        return local layout "generated"
        if `"`savefile'"' != "" return local filename `"`savefile'"'
        exit
    }
    if `"`saving'"' != "" {
        display as error "saving() goes with sectors()"
        exit 198
    }

    if ("`national'" != "") + ("`institutions'" != "") + ("`margins'" != "") ///
        + ("`territorial'" != "") + ("`multiproduct'" != "") + ("`nonimported'" != "") ///
        + ("`sut'" != "") + ("`health'" != "") + ("`unbalanced'" != "") + ("`vat'" != "") + ("`home'" != "") + ("`trade'" != "") ///
        + ("`factortax'" != "") + ("`nests'" != "") > 1 {
        display as error "choose only one layout"
        exit 198
    }
    local file cge_synthetic_sam.csv
    local layout "standard layout"
    if "`national'" != "" {
        local file cge_synthetic_sam_na.csv
        local layout "national-accounts layout"
    }
    if "`institutions'" != "" {
        local file cge_synthetic_sam_inst.csv
        local layout "institutions layout"
    }
    if "`margins'" != "" {
        local file cge_synthetic_sam_margins.csv
        local layout "margins layout"
    }
    if "`territorial'" != "" {
        local file cge_synthetic_sam_tc.csv
        local layout "territorial-correction layout"
    }
    if "`multiproduct'" != "" {
        local file cge_synthetic_sam_mp.csv
        local layout "multi-product layout"
    }
    if "`nonimported'" != "" {
        local file cge_synthetic_sam_cnm.csv
        local layout "non-imported layout"
    }
    if "`sut'" != "" {
        local file cge_synthetic_sam_sut.csv
        local layout "supply-use layout"
    }
    if "`health'" != "" {
        local file cge_synthetic_sam_health.csv
        local layout "health layout"
    }
    if "`home'" != "" {
        local file cge_synthetic_sam_home.csv
        local layout "home-consumption layout"
    }
    if "`trade'" != "" {
        local file cge_synthetic_sam_trade.csv
        local layout "trade layout"
    }
    if "`factortax'" != "" {
        local file cge_synthetic_sam_ftax.csv
        local layout "factor-tax layout"
    }
    if "`nests'" != "" {
        local file cge_synthetic_sam_nest.csv
        local layout "nested value-added layout"
    }
    if "`vat'" != "" {
        local file cge_synthetic_sam_vat.csv
        local layout "VAT layout"
    }
    if "`unbalanced'" != "" {
        local file cge_synthetic_sam_unbal.csv
        local layout "institutions layout, unbalanced for the balancing tests"
    }
    * from the package's bundle of SAMs (from version 0.27.1: Stata's package
    * files take at most 100 files)
    * into a file of its own name that lasts the session, whose path the
    * command returns
    _cge_load
    mata: st_local("samfile", _cge_bundle_tmp("`file'"))
    mata: _cge_bundle_get("cge_sam_library.txt", "`file'", st_local("samfile"))

    import delimited using `"`samfile'"', varnames(1) case(preserve) ///
        stringcols(1) asdouble `clear'

    /* ------------------------------------------------------------------ */
    /*  Structure: square SAM with matching row and column labels         */
    /* ------------------------------------------------------------------ */
    quietly ds account, not
    local accounts `r(varlist)'
    local n : word count `accounts'

    if _N != `n' {
        display as error "SAM is not square: `=_N' rows and `n' columns"
        exit 459
    }
    forvalues i = 1/`n' {
        local acc : word `i' of `accounts'
        if account[`i'] != "`acc'" {
            * A label that is not a valid Stata name (s-i) was renamed as a
            * variable (si); cge_sam then uses the variable name
            capture confirm name `=account[`i']'
            if _rc == 0 {
                display as error "row `i' is labelled " account[`i'] ///
                    " but column `i' is labelled `acc'"
                exit 459
            }
        }
    }

    /* ------------------------------------------------------------------ */
    /*  Balance: row total equals column total for every account           */
    /* ------------------------------------------------------------------ */
    tempvar rowtotal
    quietly egen double `rowtotal' = rowtotal(`accounts')

    local maxdiff = 0
    local grand = 0
    forvalues i = 1/`n' {
        local acc : word `i' of `accounts'
        quietly summarize `acc', meanonly
        local diff = abs(`rowtotal'[`i'] - r(sum))
        if `diff' > `maxdiff' local maxdiff = `diff'
        local grand = `grand' + r(sum)
    }

    display as text _n "Synthetic SAM loaded (`layout'): " as result `n' as text ///
        " accounts, total " as result %9.2f `grand'
    display as text "Largest row-column imbalance: " as result %9.2e `maxdiff'

    return scalar N_accounts = `n'
    return scalar total = `grand'
    return scalar maxdiff = `maxdiff'
    return local accounts "`accounts'"
    return local filename `"`samfile'"'
end
