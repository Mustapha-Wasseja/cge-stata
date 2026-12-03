{smcl}
{* *! version 0.58.0  03dec2026}{...}
{title:Title}

{p2colset 5 20 22 2}{...}
{p2col:{bf:cge_balance} {hline 2}}Balance a SAM by RAS or cross entropy{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 12 2}
{cmd:cge_balance} [{cmd:,} {opt meth:od(ras|ce)} {opt targ:ets(average|rows|columns)}
{opt tot:als(account:value ...)} {opt fix:ed(list)} {opt rel:iability(list)} {opt err:ors(list)}
{opt tol:erance(#)} {opt iter:ate(#)} {opt nod:isplay}]


{title:Description}

{pstd}
{cmd:cge_balance} makes the SAM in memory balanced, so that every account's row
total equals its column total, and starts a new model from the result
(Reference Manual, {it:SAM tools}). Both methods keep the sign of every cell, every
zero cell and the cells listed in {opt fixed()}, and both minimise the same
measure of the information added to the SAM (Junius and Oosterhaven 2003;
Lenzen, Wood and Gallego 2007),

{p 8 8 2}
D = sum over cells of |x| ln(|x| / |x0|) - |x| + |x0|,

{pstd}
where x0 is the cell before balancing and x after. For a SAM without negative
cells this is the cross entropy that RAS minimises (McDougall 1999). The
methods differ in what is known about the totals.

{pstd}
{bf:RAS} ({cmd:method(ras)}, the default) sets every account's row and column
total to a target: by default the average of its row and column totals, or the
totals given in {opt totals()}. Negative cells are handled by generalised RAS
(GRAS). An account whose row or column cannot change has that total as its
target. Two accounts whose totals are one cell take one target (from version
0.51.0): when the column of one account has a single cell, in the row of
another account that has no other cell, as for a commodity produced by one
activity and neither imported nor taxed, and that activity. They take the
total given for either or implied by cells that cannot change, or else the
average of their targets. Before, their targets differed by the rounding of
the SAM, and RAS stopped with error 430.

{pstd}
{bf:Cross entropy} ({cmd:method(ce)}) needs no targets: it estimates the totals
with the cells, subject to balance and to any totals given in {opt totals()}.
It is solved by Newton's method on the dual problem. With every total given, it
gives the RAS solution.

{pstd}
{bf:Reliability weights} (from version 0.58.0). The cells of a SAM are not all
known equally well: a flow taken from the national accounts is more reliable
than one split from a survey. With {opt reliability()} or {opt errors()}, each
cell's part of the measure is multiplied by a weight w, so that a cell with a
larger weight changes less,

{p 8 8 2}
D = sum over cells of w (|x| ln(|x| / |x0|) - |x| + |x0|),

{pstd}
and a positive cell becomes x0 exp(a/w), where a is the combination of the
multipliers of its row and column that it would have without weights.
{opt reliability()} gives the weights: a cell of weight 10 is ten times as
costly to change as a cell of weight 1, the default. {opt errors()} gives the
relative standard error of each cell instead, and sets w = 1/(se^2 |x0|). Near
x0 the measure is then half the sum of ((x - x0)/(se x0))^2, the generalised
least-squares adjustment of Stone, Champernowne and Meade (1942), in which the
cells that are least precise take most of the change; unlike least squares,
the cross entropy keeps the sign of every cell. Both methods take weights. RAS
with weights meets the same targets, by Newton steps on the cross entropy with
every total given, since the row and column factors of RAS give the solution
only when all weights are equal.

{pstd}
This is not the column-coefficient cross entropy of Robinson, Cattaneo and
El-Said (2001), which measures the distance between column shares rather than
cells.

{pstd}
Targets may be impossible to meet with the zeros and fixed cells of a SAM. For
example, in a SAM whose activities and product-tax accounts are paid only by
commodities, fixing every import cell fixes the difference between the
commodities' totals and theirs; RAS targets that do not respect it cannot be
met, and RAS stops when its gap no longer falls (error 430). Cross entropy,
which needs fewer totals, can often balance such a SAM.

{pstd}
The balanced SAM is an estimate: state which totals were given, which cells were
fixed and which method was used with any results.


{title:Options}

{phang}
{opt method(ras|ce)} chooses the method.

{phang}
{opt targets(average|rows|columns)} sets the RAS targets of accounts not in
{opt totals()}: the average of row and column totals (the default), the row
totals or the column totals. With {cmd:method(ce)}, which estimates the
totals that are not given, only {cmd:targets(average)} is accepted, and it has
no effect.

{phang}
{opt totals(account:value ...)} gives known account totals: targets for RAS,
constraints for cross entropy.

{phang}
{opt fixed(list)} lists cells kept at their values: {it:row}{cmd::}{it:col},
a whole row {it:row}{cmd::*}, a whole column {cmd:*:}{it:col}, or an account's
row and column ({it:account}).

{phang}
{opt reliability(list)} (from version 0.58.0) gives reliability weights of
cells, as items {it:cells}{cmd:=}{it:#} separated by spaces: a cell
{it:row}{cmd::}{it:col}{cmd:=}{it:#}, a whole row {it:row}{cmd::*=}{it:#}, a
whole column {cmd:*:}{it:col}{cmd:=}{it:#}, every cell {cmd:*:*=}{it:#}, or an
account's row and column {it:account}{cmd:=}{it:#}. Account names may hold the
wildcards {cmd:*} and {cmd:?}, as in {cmd:act_*:*=5}. A later item replaces an
earlier one for the cells both name, and cells that no item names have weight
1. Weights must be positive; only their ratios matter.

{phang}
{opt errors(list)} (from version 0.58.0) gives relative standard errors of
cells in the same form, for example {cmd:errors(*:*=0.1 hhd:lab=0.02)}, where
0.02 says that the cell is known to within about 2 per cent. Every cell that
may change needs an error, so the list usually starts with {cmd:*:*}.
{opt reliability()} and {opt errors()} may not be combined.

{phang}
{opt tolerance(#)} sets the convergence tolerance, relative to the largest
absolute cell; every balance and target is met to {it:#} times
max(1, largest cell). The default is 1e-10.

{phang}
{opt iterate(#)} sets the maximum number of iterations: by default 10,000 for
RAS and 100 for cross entropy and for RAS with weights, which take Newton
steps.

{phang}
{opt nodisplay} suppresses the table of the largest changes.


{title:Examples}

{phang2}{cmd:. cge_synthetic, clear unbalanced}{p_end}

{phang2}{cmd:. cge_sam, labels(account)}{p_end}

{phang2}{cmd:. cge_balance}{p_end}

{phang2}{cmd:. cge_sam, labels(account)}{p_end}

{phang2}{cmd:. cge_balance, method(ce) totals(act_agr:97 hhd:290) fixed(row:* hhd:lab)}{p_end}

{pstd}The household's receipts known well and the rest of the world's payments
and receipts fairly well: cross entropy with reliability weights{p_end}

{phang2}{cmd:. cge_sam, labels(account)}{p_end}

{phang2}{cmd:. cge_balance, method(ce) reliability(hhd:*=20 row=5)}{p_end}

{pstd}RAS with relative standard errors: 5 per cent for most cells, 2 per cent
for the receipts of the activities and 1 per cent for the household's labour
income{p_end}

{phang2}{cmd:. cge_sam, labels(account)}{p_end}

{phang2}{cmd:. cge_balance, errors(*:*=0.05 act_*:*=0.02 hhd:lab=0.01)}{p_end}

{pstd}A real SAM that balances to the rounding of its cells: IFPRI's 2019 SAM for
Malawi ({helpb cge_sam##data:cge_sam}, {it:Example data}). Construction ({cmd:acons},
{cmd:ccons}) and trade ({cmd:atrad}, {cmd:ctrad}) are pairs of accounts whose
totals are one cell{p_end}

{phang2}{cmd:. cge_sam using cge_malawi_sam.csv, clear}{p_end}

{phang2}{cmd:. cge_balance}{p_end}


{title:Stored results}

{synoptset 20 tabbed}{...}
{p2col 5 20 24 2: Scalars}{p_end}
{synopt:{cmd:r(iterations)}}iterations (RAS) or Newton steps (cross entropy){p_end}
{synopt:{cmd:r(maxdiff_before)}}largest row-column imbalance before{p_end}
{synopt:{cmd:r(maxdiff)}}largest row-column imbalance after{p_end}
{synopt:{cmd:r(total_before)}}sum of all cells before{p_end}
{synopt:{cmd:r(total)}}sum of all cells after{p_end}
{synopt:{cmd:r(N_changed)}}number of cells changed{p_end}
{synopt:{cmd:r(maxrelchange)}}largest relative change of a cell{p_end}
{synopt:{cmd:r(N_accounts)}}number of accounts{p_end}
{p2col 5 20 24 2: Macros}{p_end}
{synopt:{cmd:r(method)}}{cmd:ras} or {cmd:ce}{p_end}
{synopt:{cmd:r(weights)}}{cmd:reliability}, {cmd:errors} or empty{p_end}


{title:References}

{phang}
Junius, T. and J. Oosterhaven (2003). The solution of updating or regionalizing
a matrix with both positive and negative entries. {it:Economic Systems Research}
15(1): 87-96.

{phang}
Lenzen, M., R. Wood and B. Gallego (2007). Some comments on the GRAS method.
{it:Economic Systems Research} 19(4): 461-465.

{phang}
McDougall, R. A. (1999). Entropy theory and RAS are friends. GTAP Working Paper
6, Center for Global Trade Analysis, Purdue University.

{phang}
Robinson, S., A. Cattaneo and M. El-Said (2001). Updating and estimating a
social accounting matrix using cross entropy methods.
{it:Economic Systems Research} 13(1): 47-64.

{phang}
Stone, R., D. G. Champernowne and J. E. Meade (1942). The precision of national
income estimates. {it:Review of Economic Studies} 9(2): 111-125.


{title:Also see}

{psee}
{helpb cge_sam}, {helpb cge_aggregate}, {helpb cge_samexport}, {helpb cge_map}
{p_end}
