* Examples of [CGE] cge_sam. The SAMs are SYNTHETIC, except that of sam_published,
* IFPRI's 2019 SAM for Malawi, shipped with the package.
*>> sam_wide
cge_synthetic, clear
cge_sam, labels(account)
*<<

*>> sam_rename
cge_synthetic, clear sut
cge_sam, labels(account)
*<<

*>> sam_long
clear
input str8 row str8 column double value
"act"  "com"  100
"com"  "act"   40
"com"  "hhd"   50
"com"  "s-i"   10
"lab"  "act"   60
"hhd"  "lab"   60
"s-i"  "hhd"   10
"hhd"  "com"    .
end
cge_sam, long(row column value)
*<<

* A wide CSV file, written as cge_samexport writes it
quietly cge_synthetic, clear
quietly cge_sam, labels(account)
quietly cge_samexport using sam.csv, replace

*>> sam_direct
cge_synthetic, clear
cge_sam using sam.csv, direct
describe, short
*<<

* A CSV file with a thousands separator
file open fh using bad.csv, write replace
file write fh "account,act,com" _n
file write fh `"act,0,"1,234""' _n
file write fh `"com,"1,234",0"' _n
file close fh

*>> sam_notnum
type bad.csv
capture noisily cge_sam using bad.csv, direct
di as err "r(" _rc ");"
*<<

*>> sam_published
cge_sam using cge_malawi_sam.csv, clear
describe, short
*<<

* A SAM in a GAMS file, as a table and assignments
file open fh using small.gms, write replace
file write fh "* a small SAM" _n
file write fh "Set ac 'accounts' / act, com, lab, hhd, sav /;" _n
file write fh "Alias (ac, acp);" _n
file write fh "Table SAM(ac,acp) 'a small SAM'" _n
file write fh "          act    com    lab    hhd    sav" _n
file write fh "act              100" _n
file write fh "com         40                  50     10" _n
file write fh "lab         60" _n
file write fh "hhd                     60" _n
file write fh ";" _n
file write fh "SAM('sav','hhd') = 10;" _n
file close fh

*>> sam_gams
type small.gms
cge_sam using small.gms
*<<

* A benchmark SAM, and the same SAM with noise, balanced
quietly cge_synthetic, sectors(20) seed(3) saving(bench.csv, replace)

*>> sam_compare
cge_synthetic, clear sectors(20) seed(3) noise(0.05)
cge_sam, labels(account)
quietly cge_balance, method(ce)
cge_sam using bench.csv, compare top(5)
*<<

*>> sam_compare_cols
cge_sam using bench.csv, compare basis(columns) top(0) saving(cells.dta, replace)
use cells, clear
list row column sam benchmark pct status in 1/5, noobs sep(0)
*<<
