* Examples of [CGE] cge_synthetic. The SAMs are SYNTHETIC.
*>> synth_load
cge_synthetic, clear
list account act_agr act_man act_ser com_agr com_man com_ser, noobs sep(0)
*<<

*>> synth_health
cge_synthetic, clear health
list account act_hlt com_hlt shi if act_hlt != 0 | com_hlt != 0 | shi != 0, noobs sep(0)
*<<

*>> synth_unbal
cge_synthetic, clear unbalanced
display r(maxdiff)
*<<

*>> synth_size
cge_synthetic, clear sectors(12) households(3) seed(5)
display "`r(activities)'"
*<<

*>> synth_model
local acts `r(activities)'
local coms `r(commodities)'
local hhs `r(households)'
quietly cge_sam, labels(account)
quietly cge_map, activities(`acts') commodities(`coms') households(`hhs') ///
    factors(lab_hi lab_lo cap) government(gov) savinv(sav) row(row)       ///
    dirtax(tax_dir) saltax(tax_sal) imptax(tax_imp)
quietly cge_calibrate, sigmava(0.8) sigmaq(2) sigmat(2)
cge_shock tm, value(0)
quietly cge_solve, name(notariff)
cge_check, sim(notariff)
*<<

*>> synth_large
cge_synthetic, sectors(400) households(10) saving(large.csv, replace)
cge_sam using large.csv, direct
*<<
