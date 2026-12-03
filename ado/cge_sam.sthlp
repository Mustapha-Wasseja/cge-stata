{smcl}
{* *! version 0.58.0  03dec2026}{...}
{title:Title}

{p2colset 5 16 18 2}{...}
{p2col:{bf:cge_sam} {hline 2}}Read a social accounting matrix{p_end}
{p2colreset}{...}


{title:Syntax}

{pstd}
Wide data: one observation and one variable per account

{p 8 12 2}
{cmd:cge_sam} [{cmd:using} {it:filename}] [{cmd:,} {opt lab:els(varname)} {opt sheet(string)} {opt direct} {opt clear}]

{pstd}
Long data: one observation per cell

{p 8 12 2}
{cmd:cge_sam} [{cmd:using} {it:filename}]{cmd:,} {opt long(rowvar colvar valuevar)} [{opt sheet(string)} {opt clear}]

{pstd}
A GAMS file: a GDX file, through GAMS, or a {cmd:.inc} or {cmd:.gms} file, read
without GAMS

{p 8 12 2}
{cmd:cge_sam} {cmd:using} {it:filename}{cmd:.gdx}{cmd:,} {opt sym:bol(name)} {opt clear} [{opt norun} {opt gams(path)}]

{p 8 12 2}
{cmd:cge_sam} {cmd:using} {it:filename}{cmd:.inc}|{cmd:.gms} [{cmd:,} {opt sym:bol(name)}]

{pstd}
Comparison of the SAM in memory with a benchmark SAM

{p 8 12 2}
{cmd:cge_sam} {cmd:using} {it:filename}{cmd:,} {opt comp:are} [{opt bas:is(levels|shares|columns)} {opt top(#)}
{opt sav:ing(filename[, replace])} {it:read_options}]


{title:Description}

{pstd}
{cmd:cge_sam} reads a social accounting matrix (SAM) and starts a new model. The
SAM is taken from the data in memory or, with {cmd:using}, from a {cmd:.csv},
{cmd:.dta}, {cmd:.xls} or {cmd:.xlsx} file (Reference Manual, {it:SAM tools}).
Cell ({it:r}, {it:c}) is a payment from column account {it:c} to row account
{it:r}. Blank cells are treated as zero and counted in {cmd:r(N_blank)}.

{pstd}
{bf:A real SAM to work with.} The package ships IFPRI's 2019 SAM for Malawi,
{cmd:cge_malawi_sam.csv}, as published (see {help cge_sam##data:Example data} below). When the
working directory has no file of that name, {cmd:cge_sam using cge_malawi_sam.csv}
reads the copy shipped with the package, and {cmd:r(filename)} gives its path.
The examples below read it in each form, and {cmd:examples/malawi_sam.do} in the
package's repository takes it to the results of policy simulations.

{pstd}
{bf:SAMs as published} (from version 0.51.0). A SAM file often has a column
of descriptions besides the codes of the accounts, and a total row and a total
column. String variables other than the labels hold text and are left out; a
row labelled {cmd:total} or {cmd:totals}, in any case, and a column so named are
checked against the sums of the cells, within 1e-4 of the largest total, and
left out. A row or column so labelled that is not the sum of the cells is an
error. The direct reader treats the leading fields of the first row that are
text, neither numbers nor blank, as columns of labels in the same way.

{pstd}
{bf:Wide data.} One observation per account, a string variable holding the
account labels, and one numeric variable per account, named exactly as the
account labels and in the same order. Other string variables, such as
descriptions of the accounts, are left out.

{pstd}
{bf:A wide CSV file read directly.} A SAM can have more accounts than Stata can
hold as variables ({cmd:c(maxvar)}; 2,048 in Stata/IC). Such a CSV file is
parsed directly in Mata, without loading it as data; the option {opt direct}
does the same for any CSV file. The data in memory are not changed. The first
line holds the column labels, the first field of each other line the row label
(or, after columns of descriptions, the field of the column of codes). Fields
may be quoted. A field that is not a number, such as {cmd:1,234} with a
thousands separator, is an error, never a zero.

{pstd}
{bf:Long data.} With {opt long()}, each observation is a cell: string
variables with the row and column accounts and a numeric variable with the
value. The number of accounts is limited only by memory. Accounts are ordered
as they first appear as row accounts, then any that appear only as column
accounts. A cell given twice is an error.

{pstd}
{bf:Labels.} Account labels are used as names in {helpb cge_map}, so they must be
valid Stata names. When Stata imports a wide file, it renames a column whose
label is not a valid name ({cmd:s-i} becomes {cmd:si}), and the variable names
are used. The direct reader and long data apply the same rule: characters
other than letters, digits and the underscore are removed, then any leading
digits, and the result is cut to 32 characters. A label that cannot be
converted, or that gives the same name as another label, is an error. Each
change is displayed.

{pstd}
{bf:GAMS files} (from version 0.58.0). A SAM kept for GAMS is often a
{cmd:.inc} or {cmd:.gms} file. {cmd:cge_sam} reads the parameter
{opt symbol()} ({cmd:SAM} by default) from such a file without GAMS, given in
any of three ways, or in several: as a list of data,
{cmd:Parameter SAM(ac,acp) / com1.act1 40, ... /;}; as a {cmd:Table}, whose
numbers belong to the column whose label they lie under, with {cmd:+} before
the labels of a continued block of columns; or as assignments of numbers to
quoted labels, {cmd:SAM('com1','act1') = 40;}. In a list, labels in
parentheses stand for each of them ({cmd:a1.(a2,a3) 5}), a range {cmd:a1*a9}
for the labels between, and {cmd:eps} for zero. Comments ({cmd:*} in the first
column, and {cmd:$ontext} to {cmd:$offtext}) are left out, and an
{cmd:$include} file is read in place, a relative name first in the folder of
the file that includes it. Labels are compared without regard to case, as
GAMS compares them, and a later value of a cell replaces an earlier one. The
accounts are ordered as the elements of the sets of the parameter's indexes,
when the file declares them (directly or through {cmd:Alias}), and then as
labels first appear. A file that computes the SAM, with assignments by sets
or loops, needs GAMS: run it, write the SAM to a GDX file and read that.
{helpb cge_samexport} writes a SAM as a list or a table.

{pstd}
{bf:Comparison with a benchmark SAM} (from version 0.58.0). With
{opt compare}, the SAM of the model in memory is compared with the SAM read
from {it:filename}, in any form {cmd:cge_sam} reads; the model and the data in
memory are not changed. Accounts are matched by label. {cmd:cge_sam} lists the
accounts of one SAM only and counts the cells of the accounts in both that are
not zero in either SAM: in both, in one only, of opposite signs. Over those
cells it reports the mean absolute and the root mean squared difference, the
largest absolute difference, the weighted absolute percentage error (WAPE),
the standardised weighted absolute difference (SWAD; Jackson and Murray
2004), Theil's U, the correlation of the cells, the psi statistic of Knudsen
and Fotheringham (1986), and the median absolute percentage change of the
cells not zero in both. It then lists the cells with the largest differences
and the accounts whose totals changed most. With d = a - b the difference
between a cell in memory (a) and in the benchmark (b): WAPE = 100 sum|d| /
sum|b|; SWAD = sum |b||d| / sum b^2; U = sqrt(sum d^2 / sum b^2); and psi =
sum p ln(p/s) + sum q ln(q/s), with p and q the cells' shares of the absolute
totals of the two SAMs and s = (p + q)/2, from 0 (the same shares) to 2 ln 2
(no cell in common). Comparisons show what balancing or an update did to a
SAM, or how a new SAM differs from an earlier one.

{pstd}
{cmd:cge_sam} reports the largest difference between an account's row and column
totals. Balance is enforced by {helpb cge_map}; {helpb cge_balance} balances a
SAM.


{title:Options}

{phang}
{opt labels(varname)} names the string variable with the account labels in
wide data or, with the direct reader, the heading of the column of labels.
By default, of several string variables (columns of text), the labels are the
one whose values are the names of the account variables (columns), as the
codes of a SAM published with descriptions are; otherwise the first.

{phang}
{opt long(rowvar colvar valuevar)} reads long data.

{phang}
{opt symbol(name)} names the parameter with two indexes that holds the SAM in
a GAMS file; the default is {cmd:SAM}. A GDX file (from version 0.10.0) is
read through {helpb cge_gdx}, and {opt norun} and {opt gams()} are those of
{cmd:cge_gdx}. A {cmd:.inc} or {cmd:.gms} file (from version 0.58.0) is read
without GAMS, and the name is not case-sensitive.

{phang}
{opt direct} reads a wide CSV file directly, as described above.

{phang}
{opt sheet(string)} names the Excel worksheet to read.

{phang}
{opt clear} allows the data in memory to be replaced when reading a file.

{phang}
{opt compare} (from version 0.58.0) compares the SAM of the model in memory
with the benchmark SAM read from {it:filename}. The options that read a SAM
({it:read_options}: {opt labels()}, {opt long()}, {opt direct}, {opt sheet()},
{opt symbol()}, {opt norun} and {opt gams()}) apply to the benchmark.

{phang}
{opt basis(levels|shares|columns)} chooses what is compared: the cells
({cmd:levels}, the default); the cells as shares of their SAM's total
({cmd:shares}), which leaves out a difference of scale; or the cells as shares
of their column totals ({cmd:columns}), the spending coefficients that a model
calibrates.

{phang}
{opt top(#)} sets the number of cells and accounts listed; the default is 10,
and {cmd:top(0)} lists none.

{phang}
{opt saving(filename[, replace])} saves the cells, in the units of
{opt basis()}, as a Stata dataset: one observation per cell not zero in either
SAM, with the variables {cmd:row}, {cmd:column}, {cmd:sam} (the SAM in
memory), {cmd:benchmark}, {cmd:difference}, {cmd:pct} (the percentage change
from the benchmark) and {cmd:status}: {cmd:both}, {cmd:only in memory},
{cmd:only in benchmark} or {cmd:opposite signs}, or, for the cells of an
account in one SAM only, {cmd:account only in memory} or
{cmd:account only in benchmark}.


{title:Examples}

{pstd}IFPRI's 2019 SAM for Malawi, shipped with the package and read as published:
the codes are the labels, the descriptions are left out, and the total row and
column are checked and left out{p_end}

{phang2}{cmd:. cge_sam using cge_malawi_sam.csv, clear}{p_end}

{pstd}The same file read directly, leaving the data in memory unchanged{p_end}

{phang2}{cmd:. cge_sam using cge_malawi_sam.csv, direct}{p_end}

{pstd}A copy of the file in the working directory, to open in Excel or edit{p_end}

{phang2}{cmd:. cge_sam using cge_malawi_sam.csv, clear}{p_end}

{phang2}{cmd:. copy "`r(filename)'" malawi_sam.csv, replace}{p_end}

{phang2}{cmd:. cge_sam using malawi_sam.csv, clear}{p_end}

{pstd}An Excel worksheet and a dataset of cells, written by {helpb cge_samexport} and read back{p_end}

{phang2}{cmd:. cge_samexport using malawi_sam.xlsx, replace}{p_end}

{phang2}{cmd:. cge_sam using malawi_sam.xlsx, sheet("SAM") labels(account) clear}{p_end}

{phang2}{cmd:. cge_samexport using malawi_cells.dta, long replace}{p_end}

{phang2}{cmd:. cge_sam using malawi_cells.dta, long(row column value) clear}{p_end}

{pstd}The SAM in memory: the synthetic SAM of {helpb cge_synthetic}{p_end}

{phang2}{cmd:. cge_synthetic, clear}{p_end}

{phang2}{cmd:. cge_sam, labels(account)}{p_end}

{pstd}A SAM written as a GAMS include file, as a list of data, and read back
without GAMS{p_end}

{phang2}{cmd:. cge_sam using cge_malawi_sam.csv, clear}{p_end}

{phang2}{cmd:. cge_samexport using malawi_sam.inc, replace}{p_end}

{phang2}{cmd:. cge_sam using malawi_sam.inc}{p_end}

{pstd}The Malawi SAM balanced, compared with the SAM as published: in levels,
then as shares of the column totals, saving the cells{p_end}

{phang2}{cmd:. cge_sam using cge_malawi_sam.csv, clear}{p_end}

{phang2}{cmd:. cge_balance, nodisplay}{p_end}

{phang2}{cmd:. cge_sam using cge_malawi_sam.csv, compare}{p_end}

{phang2}{cmd:. cge_sam using cge_malawi_sam.csv, compare basis(columns) top(5) saving(changes.dta, replace)}{p_end}

{pstd}A SAM in a GDX file, which needs GAMS; the examples of {helpb cge_gdx} write {cmd:model.gdx}{p_end}

{phang2}{cmd:. cge_sam using model.gdx, symbol(SAM) clear gams(C:/GAMS/54/gams.exe)}{p_end}

{pstd}The whole workflow on the Malawi SAM, from mapping to simulations, is the example of {helpb cge}.{p_end}


{marker data}{...}
{title:Example data}

{pstd}
{cmd:cge_malawi_sam.csv} is the 2019 Social Accounting Matrix for Malawi of
the International Food Policy Research Institute (IFPRI), from its Nexus
project, as published: 107 accounts in billions of Malawian kwacha. They are
42 activities and 42 commodities, a transaction-cost account for margins,
labour of three levels of education, agricultural land, capital, enterprises,
ten households by rural and urban area and expenditure quintile, government,
direct, import and sales taxes, savings-investment and the rest of the world.
The first column describes the accounts, the second holds their codes, and
the last row and column are totals. The SAM balances to the rounding of its
cells (5e-6); {helpb cge_balance} removes the difference before calibration.

{pstd}
Source: International Food Policy Research Institute (IFPRI). 2023. 2019
Social Accounting Matrix for Malawi. Washington, DC: IFPRI [dataset].
{browse "https://doi.org/10.7910/DVN/C9WA0I"}. Harvard Dataverse. Version 1.
Data paper: Kankwamba, H., K. Pauw, J. Randriamamonjy and J. Thurlow. 2023.
2019 Social Accounting Matrix for Malawi: A Nexus Project SAM. Washington, DC:
IFPRI. {browse "https://doi.org/10.2499/p15738coll2.136898"}.

{pstd}
The SAM is licensed under the Creative Commons Attribution 4.0 International
licence (CC BY 4.0). This data was provided by the International Food Policy
Research Institute (IFPRI). IFPRI bears no responsibility for the analyses or
interpretations of the data presented here.


{title:Stored results}

{synoptset 16 tabbed}{...}
{p2col 5 16 20 2: Scalars}{p_end}
{synopt:{cmd:r(N_accounts)}}number of accounts{p_end}
{synopt:{cmd:r(total)}}sum of all cells{p_end}
{synopt:{cmd:r(maxdiff)}}largest row-column imbalance{p_end}
{synopt:{cmd:r(N_blank)}}number of blank cells treated as zero{p_end}
{p2col 5 16 20 2: Macros}{p_end}
{synopt:{cmd:r(source)}}{cmd:wide}, {cmd:direct}, {cmd:long} or {cmd:gams} (a {cmd:.inc} or {cmd:.gms} file){p_end}
{synopt:{cmd:r(symbol)}}the parameter read from a {cmd:.inc} or {cmd:.gms} file{p_end}
{synopt:{cmd:r(labels)}}label variable (wide data){p_end}
{synopt:{cmd:r(filename)}}the file read (from version 0.51.0), the copy shipped with the package for {cmd:cge_malawi_sam.csv}{p_end}

{pstd}
With {opt compare}, {cmd:cge_sam} stores instead:

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:r(N_common)}}accounts in both SAMs{p_end}
{synopt:{cmd:r(N_only)}}accounts only in the SAM in memory{p_end}
{synopt:{cmd:r(N_only_benchmark)}}accounts only in the benchmark{p_end}
{synopt:{cmd:r(N_cells)}}cells of the accounts in both, not zero in either SAM{p_end}
{synopt:{cmd:r(N_both)}}of which not zero in both{p_end}
{synopt:{cmd:r(N_new)}}of which zero in the benchmark only{p_end}
{synopt:{cmd:r(N_gone)}}of which zero in the SAM in memory only{p_end}
{synopt:{cmd:r(N_sign)}}of which of opposite signs{p_end}
{synopt:{cmd:r(total)}}total of the SAM in memory{p_end}
{synopt:{cmd:r(total_benchmark)}}total of the benchmark{p_end}
{synopt:{cmd:r(mad)}}mean absolute difference{p_end}
{synopt:{cmd:r(rmse)}}root mean squared difference{p_end}
{synopt:{cmd:r(maxabsdiff)}}largest absolute difference{p_end}
{synopt:{cmd:r(wape)}}weighted absolute percentage error{p_end}
{synopt:{cmd:r(swad)}}standardised weighted absolute difference{p_end}
{synopt:{cmd:r(theil)}}Theil's U{p_end}
{synopt:{cmd:r(corr)}}correlation of the cells{p_end}
{synopt:{cmd:r(psi)}}psi statistic{p_end}
{synopt:{cmd:r(medpct)}}median absolute percentage change of the cells not zero in both{p_end}
{p2col 5 22 26 2: Macros}{p_end}
{synopt:{cmd:r(basis)}}{cmd:levels}, {cmd:shares} or {cmd:columns}{p_end}
{synopt:{cmd:r(only)}}accounts only in the SAM in memory{p_end}
{synopt:{cmd:r(only_benchmark)}}accounts only in the benchmark{p_end}
{synopt:{cmd:r(saving)}}the dataset saved{p_end}
{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:r(totals)}}row and column totals, in levels, of the accounts in both SAMs{p_end}


{title:References}

{phang}
Jackson, R. W. and A. T. Murray (2004). Alternative input-output matrix
updating formulations. {it:Economic Systems Research} 16(2): 135-148.

{phang}
Knudsen, D. C. and A. S. Fotheringham (1986). Matrix comparison,
goodness-of-fit, and spatial interaction modeling. {it:International Regional
Science Review} 10(2): 127-147.

{phang}
Theil, H. (1966). {it:Applied Economic Forecasting}. Amsterdam: North-Holland.


{title:Also see}

{psee}
{helpb cge}, {helpb cge_template}, {helpb cge_aggregate}, {helpb cge_balance},
{helpb cge_samexport}, {helpb cge_map}
{p_end}
