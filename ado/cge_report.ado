*! cge_report.ado  v0.57.0  2026-11-25
*! cge-stata: standard report tables for one or more simulations
*! Macroeconomic aggregates, government, institutions, factors, activities,
*! commodities, health and welfare (model_spec.md, Section 9); the variables,
*! items and, with cge_model roles, groups and welfare of a standalone model
*! (from version 0.37.0)
*!
*! Author: Mustapha Wasseja Mohammed
*! Requires: Stata 13+

program define cge_report, rclass
    version 13.0
    syntax [, SIMs(string) RUN(name) TABles(string) CLEAR SAVing(string) NODisplay VARiables(string) ITEMs(string) ///
        DOCument(string)]

    _cge_load
    if "`run'" != "" {
        if "`sims'" != "" {
            display as error "choose sims() or run(), not both"
            exit 198
        }
        * Every period of a dynamic run, in order
        mata: _cge_run_sims_local("`run'", "sims")
    }
    local file ""
    local replace ""
    if `"`saving'"' != "" {
        gettoken file rest : saving, parse(",")
        local file = trim(`"`file'"')
        gettoken comma rest : rest, parse(",")
        if trim(`"`rest'"') == "replace" local replace replace
        else if trim(`"`rest'"') != "" {
            display as error "saving(): only the option replace is allowed"
            exit 198
        }
    }
    * a document of the model (from version 0.57.0)
    if `"`document'"' != "" {
        gettoken dfile rest : document, parse(",")
        local dfile = trim(`"`dfile'"')
        gettoken comma rest : rest, parse(",")
        local dreplace = (trim(`"`rest'"') == "replace")
        if trim(`"`rest'"') != "" & !`dreplace' {
            display as error "document(): only the option replace is allowed"
            exit 198
        }
        mata: _cge_document(`"`dfile'"', "`sims'", `dreplace')
        local docfile `"`dfile'"'
    }
    local show = ("`nodisplay'" == "")
    if `"`document'"' != "" & "`clear'" == "" & `"`file'"' == "" local show = 0
    if "`clear'" != "" {
        drop _all
        mata: _cge_report_run("`sims'", "`tables'", `show', "long", st_local("variables"), st_local("items"))
        local show 0
    }
    else if `"`file'"' == "" {
        mata: _cge_report_run("`sims'", "`tables'", `show', "", st_local("variables"), st_local("items"))
    }
    if `"`file'"' != "" {
        mata: st_local("ext", strlower(pathsuffix(st_local("file"))))
        preserve
        drop _all
        if inlist("`ext'", ".xlsx", ".xls") {
            mata: _cge_report_run("`sims'", "`tables'", `show', "wide", st_local("variables"), st_local("items"))
            if "`replace'" != "" capture erase `"`file'"'
            else {
                capture confirm new file `"`file'"'
                if _rc {
                    display as error `"file `file' already exists; use saving(`file', replace)"'
                    exit 602
                }
            }
            quietly levelsof table, local(tabs) clean
            * Sheets in the order of the report
            foreach t in macro government debt institutions factors activities commodities health emissions welfare variables items groups {
                if strpos(" `tabs' ", " `t' ") == 0 continue
                quietly export excel table measure element base v* p* if table == "`t'" ///
                    using `"`file'"', sheet("`t'") sheetreplace firstrow(varlabels)
            }
            display as text `"Report saved to {res}`file'{txt} (one sheet per table)"'
        }
        else {
            mata: _cge_report_run("`sims'", "`tables'", `show', "long", st_local("variables"), st_local("items"))
            save `"`file'"', `replace'
        }
        restore
    }
    return add
end
