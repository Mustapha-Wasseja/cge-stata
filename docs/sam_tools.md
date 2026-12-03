# SAM tools (from version 0.3.0)

These commands prepare a social accounting matrix (SAM) before it is mapped and
calibrated. They change the SAM only; the model of `model_spec.md` is
unchanged. Each command that changes the SAM starts a new model from the
result, as `cge_sam` does: earlier mappings, calibrations and simulations are
discarded.

Cell (r, c) of a SAM is a payment from column account c to row account r.
X̄ is the SAM before a command and X the SAM after it.

## 1. Reading a SAM

`cge_sam` reads a SAM in one of four forms.

1. **Wide data**: one observation per account, a string variable with the
   account labels and one numeric variable per account (as in version 0.1).
   Files are read with `import delimited`, `use` or `import excel`.
2. **Wide CSV read directly**: the file is parsed in Mata and the data in
   memory are not changed. This is automatic when the SAM has more accounts
   than Stata can hold as variables (`c(maxvar)`; 2,048 in Stata/IC), and is
   selected for any CSV file with the option `direct`.
3. **Long data**: one observation per non-zero cell, with string variables for
   the row and column accounts and a numeric variable for the value (option
   `long(row column value)`). The number of accounts is limited only by memory.
   Accounts are ordered as they first appear as row accounts, followed by
   any accounts that appear only as column accounts, so that a SAM written in
   long form and read again keeps its order. A cell given twice is an error.
4. **GAMS files** (from version 0.58.0; model_spec.md, Section 69): the
   parameter `symbol()` (`SAM` by default) of a `.inc` or `.gms` file, read
   without GAMS. (A GDX file, from version 0.10.0, is read through GAMS by
   `cge_gdx`.)

In the direct reader the first line holds the column labels, the first field
of each following line the row label, and the remaining fields the values.
Fields may be quoted. A blank field is a zero, counted in `r(N_blank)`; a
field that is not a number (for example `1,234` with a thousands separator)
is an error, never a zero. Row and column labels must agree, in the same
order.

**SAMs as published** (from version 0.51.0; model_spec.md, Section 62). A SAM
file often has a column describing the accounts besides their codes, and a
total row and a total column. In wide data, string variables other than the
labels are left out, and by default the labels are the string variable whose
values are the names of the numeric variables; the direct reader treats the
leading text fields of the first row as columns of labels in the same way,
taking the column headed `labels()` or else the one whose fields are the
column labels. A row labelled `total` or `totals`, in any case, and a column
so named are checked against the sums of the cells, within 1e-4 of the
largest total, and left out; one that is not the sum of the cells is an
error. The package ships IFPRI's 2019 SAM for Malawi in this form,
`cge_malawi_sam.csv`, which `cge_sam` reads from the package when the
working directory has no file of that name; `r(filename)` gives the file
read.

**GAMS files.** The parameter may be given in any of three ways, or in
several:

- a list of data, `Parameter SAM(ac,acp) / com1.act1 40, com1.hhd 50 /;`,
  in which entries are separated by commas or new lines, labels in
  parentheses stand for each of them (`a1.(a2,a3) 5`), a range `a1*a9` for
  the labels between, with the zeros of `a01*a09` kept, and `eps` for zero;
- a `Table`, whose first line holds column labels: a number belongs to the
  column whose label it overlaps, a line starting with `+` holds the labels
  of a further block of columns, and `;` ends the table;
- assignments of numbers to quoted labels, `SAM('com1','act1') = 40;`.

Lines starting with `*` and the lines from `$ontext` to `$offtext` are
comments; an `$include` file is read in place, a relative name first in the
folder of the including file; other dollar control lines are left out. Tabs
count to stops every 8 columns. Labels may be quoted, and are compared
without regard to case, as in GAMS; a later value of a cell replaces an
earlier one. The accounts are ordered as the elements of the one-dimensional
sets of the parameter's indexes, followed through `Alias` statements, when
the file declares them, and then as labels first appear; a label outside
those sets is reported. A statement that assigns cells by sets, a loop or a
computed value is an error (459) that says that GAMS is needed: run the
file, unload the SAM to a GDX file and read that. A file without the
parameter is error 111, which lists the parameters it has. Total rows and
columns are handled as in a published SAM, and labels are converted as in
the direct reader.

**Labels.** Account labels are used as names in `cge_map`, so they must be
valid Stata names. In wide data, Stata renames invalid labels when the file is
imported (`s-i` becomes `si`), and the variable names are used, as before. In
the direct reader and in long data the same rule is applied: characters other
than letters, digits and the underscore are removed, then any leading digits,
and the result is cut to 32 characters. If a label cannot be converted (the
result is empty, a reserved word, or the same as another label), `cge_sam`
stops and names the label; `import delimited` would instead number the
variable (`v5`). Each change is displayed.

## 2. Writing a SAM

`cge_samexport` writes the SAM of the current model, as read, aggregated or
balanced, to a `.csv`, `.dta` or `.xlsx` file, or loads it as data. Wide
output has one variable per account (`.dta` and `.xlsx` require the accounts
to fit as variables; `.csv` is written in Mata and has no such limit). Long
output (option `long`) has variables `row`, `column` and `value`, one
observation per non-zero cell. With the option `mapped`, the SAM after the
layout rewrites of `model_spec.md`, Section 7.0, is written instead,
including the internal tax accounts.

Numbers are written in the shortest of `%21.0g` and `%24.17g` that reads back
as the same double, so that a SAM written and read again is unchanged.

A `.inc` or `.gms` file (from version 0.58.0) holds a comment line, the set
`AC` of the accounts, `Alias (AC, ACP);`, and the SAM as the parameter
`symbol()` (`SAM` by default) over `(AC, ACP)`: a list of data, one non-zero
cell `r.c value` per line, or with `table` a table in blocks of eight
columns, each number ending in the last column of its column label and
continued blocks marked with `+`. Numbers are written as in a CSV file, with
a leading zero before a decimal point. A GAMS program reads the file with
`$include`; GAMS and `cge_sam` read the same cells from it.

## 3. Mapping template

`cge_template using file` writes a template with one row per account and the
columns

| Column | Content |
|---|---|
| `account` | the account label |
| `role` | the `cge_map` options that list the account, separated by spaces |
| `pair` | for an activity, the commodity it is paired with |
| `group` | for aggregation (Section 4), the account it is merged into |
| `row_total`, `column_total`, `difference` | the account's totals and their difference |

An Excel template also has a sheet `roles` that lists the valid entries. When
the model in memory is already mapped, `role` and `pair` are filled from the
mapping; otherwise they are blank.

A role is any option name of `cge_map` (`activities`, `commodities`,
`factors`, `households`, `enterprises`, `government`, `savinv`, `row`,
`dirtax`, `saltax`, `imptax`, `exptax`, `acttax`, `margins`, `territorial`,
`marginaccounts`, `stocks`, `insurance`), in either case, with the singular
forms `activity`, `commodity`, `factor`, `household`, `enterprise`, `margin`,
`marginaccount` and `stock` also accepted. An account may have several roles
when `cge_map` allows it, for example `activities margins` for a margin
activity, or `government saltax` when sales taxes are paid directly to
government. A blank role leaves the account unmapped, which `cge_map` accepts
only for accounts without flows.

`cge_map using file` maps the SAM from a template:

- Each option lists its accounts in the order of the SAM. For
  `territorial`, the correction commodity (the account that households
  consume) is listed before its activity.
- Activities are paired with commodities by the `pair` column. A blank `pair`
  pairs the activity with the commodity whose column pays it most (the
  largest cell X[a, c] among the commodities). A tie, no sales to any
  commodity, or a commodity paired with two activities is an error. The
  `commodities()` list then starts with the paired commodities, in the order
  of the activities.
- After aggregation with the same template, an account of the current SAM may
  be a group: it takes the role of its members, which must agree, and is
  paired with the group of its members' pairs, which must also agree (or, if
  no member has a pair, by the largest-sale rule).

The resulting options are passed to `cge_map` and displayed, so that the same
mapping can be written as a command.

## 4. Aggregation

`cge_aggregate` merges accounts into groups, given in the template's `group`
column or in the option `groups(new: old old ..., new: old ...)`. Accounts
not listed keep their label. With the indicator matrix G (groups by accounts,
G[g, k] = 1 if account k is in group g),

    X = G X̄ G'

so that every cell is the sum of the cells it merges. Totals add up, and an
account balance is the sum of its members' balances. A group takes the
position of its first member. Group labels must be valid Stata names that are
not the labels of accounts left as they are.

Flows among the members of a group become a diagonal cell of the new account.
They are kept, as transfers within the group: the model accepts diagonal cells
for households, enterprises and government, and `cge_map` reports any other
as an unsupported flow. The option `netdiagonal` removes them; totals then
fall by the diagonal cell, and balances do not change.

When the template has roles, the members of each group must have the same
role.

## 5. Balancing

`cge_balance` makes the SAM balanced: every account's row total equals its
column total. Both methods keep:

- the sign of every cell, and every zero cell (structural zeros stay zero);
- the cells listed in `fixed()` at their values in X̄: a cell `row:col`, a
  whole row `row:*`, a whole column `*:col`, or an account's row and column
  (`account`).

Both minimise the same measure of the information added to X̄ (Junius and
Oosterhaven 2003; Lenzen, Wood and Gallego 2007), over the cells that may
change,

    D(X, X̄) = Σ |x_ij| ln(|x_ij| / |x̄_ij|) − |x_ij| + |x̄_ij|

which for non-negative matrices is the cross entropy that RAS minimises
(McDougall 1999). They differ in what is known about the totals.

### 5.1 RAS (`method(ras)`, the default)

Every account k has a target total t_k, and the row and column totals of X
are set to it. By default t_k is the average of the account's row and column
totals in X̄; `targets(rows)` or `targets(columns)` use one of them instead,
and `totals(account:value ...)` gives the target of individual accounts. If an
account's row has no cell that may change, its target is its row total (and
likewise for its column); if both are fixed and differ, or a given target
contradicts them, no balanced SAM exists and `cge_balance` stops.

From version 0.51.0, when the column of an account has a single cell, in the
row of another account that has no other cell, the two totals are that cell
and take one target: the total given for either or implied by cells that
cannot change, or else the average of their targets, for each chain of such
pairs. A commodity produced by one activity and neither imported nor taxed,
and that activity, are the common case; before, their targets differed by
the rounding of the SAM and RAS stopped (error 430).

With P the positive and N the absolute value of the negative part of the
cells that may change, and u and v the targets less the fixed cells of each
row and column, generalised RAS (GRAS) finds row factors r and column factors
s such that

    x_ij = r_i p_ij s_j − n_ij / (r_i s_j)

has row totals u and column totals v. Starting from s = 1, it alternates

    r_i = (u_i + sqrt(u_i² + 4 p_i n_i)) / (2 p_i),  p_i = Σ_j p_ij s_j,  n_i = Σ_j n_ij / s_j

(r_i = −n_i / u_i when p_i = 0), and the same for s with the roles of rows
and columns exchanged, until every row and column total is within the
tolerance of its target. Without negative cells this is RAS. A factor that is
not positive and finite means the targets cannot be met with the signs of the
cells, and `cge_balance` stops.

### 5.2 Cross entropy (`method(ce)`)

Only some totals are known, or none: the totals of the other accounts are
estimated with the cells. X minimises D(X, X̄) subject to

    Σ_j x_kj − Σ_i x_ik = 0          for every account k (balance)
    Σ_j x_kj = t_k                    for the accounts in totals()

The solution has the form

    x_ij = p_ij exp(a_ij) − n_ij exp(−a_ij),  a_ij = μ_i − μ_j + ρ_i

with a multiplier μ_k for the balance of each account and ρ_k for each known
total (ρ_k = 0 for other accounts). The multipliers minimise the convex dual

    φ(μ, ρ) = Σ p_ij exp(a_ij) + Σ n_ij exp(−a_ij) + Σ_k μ_k c_k + Σ_{k known} ρ_k (f_k − t_k)

where c_k is the fixed cells' row total less their column total and f_k their
row total. Its gradient is the vector of balances and of differences from the
known totals, and its Hessian is

    H = Σ |x_ij| d_ij d_ij',  d_ij = ∂a_ij/∂(μ, ρ)

Newton's method with a backtracking line search minimises φ until every
balance and known total is within the tolerance. Adding a constant to all μ
in a connected set of accounts changes nothing, so one μ in each set is fixed
at zero; an account without cells that may change must already balance. If
the iterations do not converge, no balanced SAM with the same pattern of
signs and zeros may exist.

When every account's total is known, the solution is the RAS solution
(r_i = exp(μ_i + ρ_i), s_j = exp(−μ_j)); the tests use this.

This is not the column-coefficient cross entropy of Robinson, Cattaneo and
El-Said (2001), which measures the distance between the column shares of X
and X̄ rather than between the cells; that method is not implemented.

### 5.3 Tolerance and results

Convergence is measured against the largest absolute cell of X̄: every
balance (and target) is met to `tolerance()` times max(1, max |x̄_ij|), by
default 1e-10, well within the 1e-8 of the balance check in `cge_map`.
`cge_balance` reports the largest imbalance before and after, the number of
cells changed, the largest relative change of a cell, the SAM total before
and after, and the cells with the largest changes.

The balanced SAM is an estimate. Which totals are known, which cells are
fixed and which method is used should be stated with any results.

### 5.4 Reliability weights (from version 0.58.0)

The cells of a SAM are not known equally well. With weights w_ij > 0 both
methods minimise

    D_w(X, X̄) = Σ w_ij ( |x_ij| ln(|x_ij| / |x̄_ij|) − |x_ij| + |x̄_ij| )

subject to their constraints. The solution of Section 5.2 becomes

    x_ij = p_ij exp(a_ij / w_ij) − n_ij exp(−a_ij / w_ij)

the dual φ has w_ij p_ij exp(a_ij / w_ij) and w_ij n_ij exp(−a_ij / w_ij) in
place of p_ij exp(a_ij) and n_ij exp(−a_ij), with the same gradient, and the
Hessian has |x_ij| / w_ij in place of |x_ij|. Only the ratios of the weights
matter. RAS with weights takes every account's target as a known total and
solves this problem by Newton's method (Section 5.2): the factors r_i and s_j
of RAS give the solution only when the weights are equal. With equal weights
both give the solutions without weights.

The weights come from one of two options, each a list of items `cells=#`,
with cells `row:col`, `row:*`, `*:col`, `*:*` or `account` (its row and
column), and account names that may hold the wildcards `*` and `?`; a later
item replaces an earlier one:

- `reliability()`: the weights; cells that no item names have weight 1;
- `errors()`: relative standard errors e_ij of the cells, from which
  w_ij = 1 / (e_ij² |x̄_ij|), scaled to a geometric mean of one over the cells
  that may change. Every such cell needs an error.

With relative standard errors, a second-order expansion at X̄ gives

    D_w ≈ ½ Σ (x_ij − x̄_ij)² / (e_ij x̄_ij)²

the generalised least-squares adjustment of Stone, Champernowne and Meade
(1942) with independent errors of variance (e_ij x̄_ij)²: the least precise
cells take most of the change. Unlike least squares, the cross entropy does
not reverse the sign of a cell or make it zero. The tests check this
expansion against a least-squares solution computed in the test.

## 6. Multiplier analysis (from version 0.4.1)

`cge_multiplier` computes the accounting multipliers of the mapped SAM
(Pyatt and Round 1979): the effects of an injection into one account on the
incomes of all the accounts whose spending the SAM explains, with prices
fixed. It uses the SAM after the layout rewrites of model_spec.md, Section 7.0,
and needs no calibration.

### 6.1 Accounting multipliers

The accounts are divided into endogenous accounts $n$ and exogenous accounts
$x$. By default the endogenous accounts are the activities, commodities and
margin accounts (the production block, $b = 1$), the factors ($b = 2$), and the
households and enterprises (the institutions block, $b = 3$); the government,
savings-investment, the rest of the world, the tax accounts and the health
insurance fund are exogenous. `endogenous()` adds exogenous accounts to the
institutions block, and `exogenous()` removes endogenous ones.

With $t_j$ the column total of account $j$, the average expenditure
propensities among endogenous accounts are

$$A_{ij} = SAM_{ij} / t_j, \qquad i, j \in n,$$

(zero for an account without payments), and the incomes of the endogenous
accounts satisfy $y = A y + x$, where $x$ is their income from exogenous
accounts. Hence

$$y = M x, \qquad M = (I - A)^{-1}.$$

Column $j$ of $M$ is the change in the incomes of every endogenous account for
a unit injection into $j$. The command reports, for each injection, the total
multiplier $\sum_i M_{ij}$ and its parts: gross output (the rows of the
activities), value added (the factors) and household income (the households).
$I - A$ is invertible when every chain of payments among the endogenous
accounts eventually leaks to an exogenous account (taxes, savings, imports);
an activity may pay all of its income to endogenous accounts.

### 6.2 Decomposition

With the three blocks ordered as above, $A$ has a circular structure: factors
are paid by production ($A_{21}$), institutions by factors ($A_{32}$), and
production by institutions ($A_{13}$), with transfers within production
($A_{11}$), within factors ($A_{22}$) and within institutions ($A_{33}$). With
$\tilde A$ the block-diagonal part of $A$ and
$A^* = (I - \tilde A)^{-1}(A - \tilde A)$, Pyatt and Round (1979) write

$$M = M_3 M_2 M_1, \qquad M_1 = (I - \tilde A)^{-1}, \quad M_2 = I + A^* + A^{*2}, \quad M_3 = (I - A^{*3})^{-1},$$

the transfer, open-loop and closed-loop multipliers, and additively

$$M = I + (M_1 - I) + (M_2 - I) M_1 + (M_3 - I) M_2 M_1.$$

The three terms after $I$ are the transfer effects within the injected
account's block, the open-loop effects on the other blocks, and the
closed-loop effects of the circular flow back to the injected block. The
decomposition requires the blocks outside the circle ($A_{12}$, $A_{23}$,
$A_{31}$) to be zero; `decompose` stops with an error, listing the largest
flows that break the structure, if they are not.

### 6.3 Injections

`inject()` gives a vector $x$ of injections into endogenous accounts, for
example more government purchases of a commodity, and reports $M x$: the
change in gross output by activity, in factor incomes and in household
incomes, and their totals.

### 6.4 Use

Accounting multipliers assume fixed prices, unused capacity in every sector
and average propensities equal to marginal ones; they are upper bounds on
the effects that a CGE model, with its supply constraints and price changes,
would find. They complement the CGE model; they do not replace it.

## 7. Structural path analysis (from version 0.4.2)

`cge_spa` decomposes one accounting multiplier into the paths along which an
injection travels through the SAM (Defourny and Thorbecke 1984). The accounts
are the poles of a graph; there is an arc from pole $i$ to pole $j$ when $j$
receives part of $i$'s spending, with intensity $A_{ji}$ (Section 6.1). An
elementary path $p$ from origin $i$ to destination $j$ is a sequence of arcs
that passes through no pole twice.

- The **direct influence** of $i$ on $j$ along $p$ is the product of the
  intensities of its arcs, $I^D_p = A_{k_1 i} A_{k_2 k_1} \cdots A_{j k_{m}}$:
  the effect along the path with every other account held fixed.
- The **path multiplier** $M_p$ adds the feedback of the loops that start and
  end at the poles of $p$. With $P$ the set of poles of $p$,
  $$M_p = \frac{\det\big((I - A)_{-P,-P}\big)}{\det(I - A)} = \det\big(M_{P,P}\big),$$
  where $(I - A)_{-P,-P}$ leaves out the rows and columns of $P$ and
  $M_{P,P}$ is the block of $M = (I - A)^{-1}$ on $P$; the two are equal by
  Jacobi's identity for complementary minors, and the second needs only a
  small determinant.
- The **total influence** along $p$ is $I^T_p = I^D_p M_p$.
- The **global influence** of $i$ on $j$ is the multiplier $M_{ji}$, and it is
  the sum of the total influences along all elementary paths from $i$ to $j$
  ($i \neq j$).

The number of elementary paths grows quickly with the size of the SAM, so the
search stops at paths of `maxlength()` arcs (default 6) and drops a path, and
every extension of it, once its direct influence falls below `threshold()`
times the global influence in absolute value (default 0.001). With intensities
no larger than one, as when a SAM has no negative cells, extensions can only
lower the direct influence, so no path above the threshold is missed. The
share of the global influence explained by the paths found is reported.

## 8. Comparison with a benchmark SAM (from version 0.58.0)

`cge_sam using file, compare` compares the SAM of the model in memory with a
benchmark SAM read from a file in any form of Section 1; the model and the
data in memory are kept. Accounts are matched by label. With `basis()`, the
cells compared are levels (the default), shares of each SAM's total
(`shares`), or shares of their column totals (`columns`), the spending
coefficients a model calibrates.

Let a_k and b_k, k = 1, ..., m, be the cells of the accounts in both SAMs
that are not zero in either, in the SAM in memory and in the benchmark, and
d_k = a_k − b_k. The measures are

    mean absolute difference       Σ |d_k| / m
    root mean squared difference   (Σ d_k² / m)^½
    largest absolute difference    max |d_k|
    WAPE                           100 Σ |d_k| / Σ |b_k|
    SWAD                           Σ |b_k| |d_k| / Σ b_k²
    Theil's U                      (Σ d_k² / Σ b_k²)^½
    correlation                    of a and b
    psi                            Σ p_k ln(p_k / s_k) + Σ q_k ln(q_k / s_k)
    median absolute change (%)     median of 100 |d_k| / |b_k| over cells not zero in both

with p_k = |a_k| / Σ |a|, q_k = |b_k| / Σ |b|, s_k = (p_k + q_k) / 2 and terms
with a zero share left out. The weighted absolute percentage error (WAPE)
weights each difference by the size of the SAM; the standardised weighted
absolute difference (SWAD; Jackson and Murray 2004) weights it by the size of
its own cell, so that large cells count for more; Theil's U is the inequality
coefficient of Theil (1966); psi (Knudsen and Fotheringham 1986) is the
information of the two distributions of cells about their average, 0 when
the shares are equal and 2 ln 2 when no cell is in both.

The display lists the accounts of one SAM only, with their share of the
SAM's absolute total; the counts of cells in both, in one only and of
opposite signs; the measures; the `top()` cells with the largest absolute
differences; and the `top()` accounts whose row or column totals, in levels,
changed most in per cent. `saving()` writes one observation per cell not
zero in either SAM, including the cells of accounts in one SAM only, with
the status of each cell. Stored results are listed in `cge_sam.sthlp`.

## 9. Synthetic SAMs of any size (from version 0.58.0)

`cge_synthetic, sectors(n)` generates a balanced SAM of n sectors, to test
models, solvers and the SAM tools at the size of a real SAM or larger. With h
households (`households()`) it has 2n + h + 9 accounts: activities `act01`
... and commodities `com01` ... (one commodity per activity), `lab_hi`,
`lab_lo`, `cap`, the households (`hhd`, or `hhd01` ...), `gov`, `tax_dir`,
`tax_sal`, `tax_imp`, `sav` and `row`. Labels have at least two digits.

Every account but the rest of the world spends its income in fixed shares,
the columns of a matrix A:

- activity j: intermediate inputs of 30 to 60 per cent of output, from its
  own commodity and from each other commodity with probability `density()`
  (default 0.5); the rest to the three factors;
- commodity i: its activity's output and, for four commodities in five and
  always the first, imports of 5 to 40 per cent of its total, an import tax
  of up to 15 per cent of imports, and a sales tax of up to 8 per cent of the
  total;
- factors: to the households, low-skilled labour more to the first and
  high-skilled labour and capital more to the last;
- household k: direct taxes of 2 to 12 per cent and savings of 5 to 20 per
  cent of income, rising from the first household to the last, and the rest
  on about four commodities in five;
- the government: 60 per cent of its income on commodities (always the last),
  20 per cent on transfers to households and 20 per cent saved; the tax
  accounts pay the government;
- investment: commodities, always the first.

The rest of the world's column z holds exports of three commodities in five
and of the first, transfers to households, grants to the government and
foreign savings. The totals of the other accounts solve y = A y + z, and the
SAM is x_ij = a_ij y_j with the column z of the rest of the world, whose
receipts, the imports, then equal its payments. An export above half the
output of its activity is set to half that output and the system solved
again, until none is, so that domestic sales are positive.

The numbers come from the minimal standard generator of Park and Miller
(1988), u ← 16807 u mod (2³¹ − 1), exact in double precision, so that a seed
(`seed()`) gives the same SAM in every version of Stata on every computer.
With `noise(σ)` each cell is multiplied by exp(σ ε), ε standard normal by the
method of Box and Muller (1958), so that the SAM is out of balance for tests
of balancing. In a noisy SAM, a commodity without imports and with a small
sales tax has a total close to its activity's, and RAS targets may then be
out of reach with the SAM's zeros; cross entropy balances it. `saving()`
writes the SAM to a CSV file for `cge_sam, direct`, for SAMs with more
accounts than fit as variables.

## 10. Testing

The Python reference (`reference/cge_ref/samtools.py`) implements aggregation,
GRAS and the cross-entropy method; its results for a SYNTHETIC unbalanced SAM
(`data/cge_synthetic_sam_unbal.csv`, derived from the institutions layout by
fixed perturbations, with negative cells) are written to `tests/expected`.
The Stata tests compare:

- the balanced SAMs of both methods, with and without fixed cells and known
  totals;
- RAS with given targets against cross entropy with the same known totals;
- an aggregated SAM, mapped from a template, calibrated and solved, against
  the Python model on the same aggregated SAM;
- the three readers against each other, and a SAM larger than `c(maxvar)`
  written and read back;
- the multipliers and their decomposition for five layouts and closures of the
  accounts (`reference/cge_ref/multipliers.py`, `tests/expected/multipliers_*`),
  injections against the expected multipliers, and the identities of the
  decomposition; the Python tests add a SAM whose multipliers are worked by
  hand;
- structural paths for four layouts (`tests/expected/spa_*`), including every
  elementary path of one, whose total influences add up to the multiplier; the
  Python tests check that identity on five pairs of accounts, the path
  multiplier against the ratio of determinants, and a hand-worked path.

`tests/test_samtools_more.do` (from version 0.58.0) checks:

- reliability weights: equal weights against the methods without weights; the
  optimality conditions of the weighted measure, ln(x/x̄) w equal to the
  difference of two multipliers, by regression with residuals below 1e-9; a
  reliable row changing less and its column more; `errors()` against the
  same weights given in `reliability()`; and the expansion of Section 5.4
  against a generalised least-squares solution computed in the test;
- GAMS files written by hand as lists, tables and assignments, with an
  `$include`, read to a known matrix, the order of the accounts and the
  errors; the Malawi SAM written by `cge_samexport` as a list and a table and
  read back exactly; outside the suite, GAMS itself read the same files to
  the same cells;
- the comparison: a SAM against itself; the balanced Malawi SAM against the
  SAM as published, with every measure recomputed from the saved cells; a
  renamed account; shares of column totals that sum to one; the model and the
  data in memory kept;
- synthetic SAMs: the size, a total fixed to 1e-10 so that the generator
  gives the same SAM on every version, the same and another seed, exports at
  most half of output, a SAM that calibrates, solves and passes `cge_check`,
  `density(1)`, a noisy SAM balanced by cross entropy, and `saving()`.

## References

Junius, T. and J. Oosterhaven (2003). The solution of updating or
regionalizing a matrix with both positive and negative entries. *Economic
Systems Research* 15(1): 87–96.

Lenzen, M., R. Wood and B. Gallego (2007). Some comments on the GRAS method.
*Economic Systems Research* 19(4): 461–465.

McDougall, R. A. (1999). Entropy theory and RAS are friends. GTAP Working
Paper 6, Center for Global Trade Analysis, Purdue University.

Robinson, S., A. Cattaneo and M. El-Said (2001). Updating and estimating a
social accounting matrix using cross entropy methods. *Economic Systems
Research* 13(1): 47–64.

Pyatt, G. and J. I. Round (1979). Accounting and fixed price multipliers in a
social accounting matrix framework. *Economic Journal* 89(356): 850–873.

Stone, R., D. G. Champernowne and J. E. Meade (1942). The precision of
national income estimates. *Review of Economic Studies* 9(2): 111–125.

Jackson, R. W. and A. T. Murray (2004). Alternative input-output matrix
updating formulations. *Economic Systems Research* 16(2): 135–148.

Knudsen, D. C. and A. S. Fotheringham (1986). Matrix comparison,
goodness-of-fit, and spatial interaction modeling. *International Regional
Science Review* 10(2): 127–147.

Theil, H. (1966). *Applied Economic Forecasting*. Amsterdam: North-Holland.

Park, S. K. and K. W. Miller (1988). Random number generators: good ones are
hard to find. *Communications of the ACM* 31(10): 1192–1201.

Box, G. E. P. and M. E. Muller (1958). A note on the generation of random
normal deviates. *Annals of Mathematical Statistics* 29(2): 610–611.

Defourny, J. and E. Thorbecke (1984). Structural path analysis and multiplier
decomposition within a social accounting matrix framework. *Economic Journal*
94(373): 111–136.
