# Changes

The changes in each version of cge-stata, newest first. The equations of
each feature are specified in [docs/model_spec.md](docs/model_spec.md), and
the [Reference Manual](docs/manual/cge-stata-manual.pdf) documents every
command.

## 0.59.0

Version 0.59.0 adds a fiscal closure and three checks of a simulation.

- `cge_closure, government(fixgsav transfers)` keeps government savings
  fixed by scaling the government's transfers to households and enterprises
  instead of a tax rate. The new variable `TRGADJ`, one in the base and fixed
  under every other closure, multiplies each transfer, which stays indexed
  to the consumer price index. Microsimulation groups receive their income
  from the government scaled alike. Models saved by earlier versions gain
  the variable when loaded, with their user definitions unchanged.
- `cge_check, symmetry` solves the model with the simulation's shocks scaled
  by plus and minus a small step and half of it: the even part of the
  response must shrink with the square of the step and the odd part in
  proportion to it, which a kink, a switch of regime or a jump to another
  solution breaks. `epsilon()` sets the step.
- `cge_check, solvers` solves the simulation again by Newton's method with
  the dense and the sparse LU and with a Jacobian from central differences,
  each without fallbacks, and by Powell's hybrid method, and compares each
  solution with the stored one.
- `cge_check, units(#)` calibrates the model again with the SAM, and public
  debt, multiplied by `#`, applies the simulation's shocks in the new units
  and checks that every variable changes in the same proportion. The model
  in memory is not changed.
- `cge_check, all` adds the three checks; the summary line now follows every
  check, including the round trip.

## 0.58.0

Version 0.58.0 extends the SAM tools.

- `cge_balance, reliability()` and `errors()` weight the cells by how well
  they are known: reliability weights, or relative standard errors from
  which the weights follow, so that the least reliable cells take most of
  the change. Both RAS and cross entropy take weights; with relative
  standard errors, balancing approximates the generalised least-squares
  adjustment of Stone, Champernowne and Meade (1942) while keeping the sign
  of every cell.
- `cge_sam` reads a SAM from a GAMS `.inc` or `.gms` file without GAMS: a
  parameter given as a list of data, a table or assignments, with
  `$include` files, comments, ranges and aliases. `cge_samexport` writes
  one, as a list or a table, which GAMS reads with `$include`.
- `cge_sam using file, compare` compares the SAM in memory with a benchmark
  SAM: accounts and cells in one SAM only, nine measures of distance (among
  them WAPE, SWAD, Theil's U and psi) in levels, shares or column
  coefficients, the largest differences and the accounts that changed most,
  and the cells saved as data.
- `cge_synthetic, sectors()` generates a balanced SAM of any size, with
  several households, a chosen density of input use and optional noise, the
  same for a seed on every computer and version of Stata, to test models,
  solvers and the SAM tools at scale.

The tests are in `test_samtools_more.do`, and section 69 of the
specification and sections 1, 2, 5.4, 8 and 9 of `sam_tools.md` describe
the methods.

## 0.57.0

Version 0.57.0 writes a document of the model. `cge_report, document()`
records, in Markdown or HTML and read from the model in memory, the SAM and
the roles of its accounts, the calibration settings and elasticities,
emissions accounts, the closure, each simulation's shocks (every parameter and
fixed variable changed from the base), its results and the checks of its
solution, so that what was run can be read and repeated. The tests are in
`test_document.do`, and section 68 of the specification describes the
document.

## 0.56.0

Version 0.56.0 adds checks of a simulation to `cge_check`: path independence
(`steps()`, the shocks applied in steps reach the same solution), reversal
(`reverse`, the shocks removed return the base), the exact Jacobian at the
solution (`jacobian`), and a round trip through a saved file (`roundtrip`);
`all` runs every check. The tests are in `test_checks_more.do`, and section 67
of the specification describes the checks.

## 0.55.0

Version 0.55.0 estimates elasticities from a country's own data and carries
their uncertainty into the simulations.

`cge_elasticities estimate` estimates an Armington, CET or value-added
elasticity from series in memory, by OLS, fixed effects of a panel,
Newey-West standard errors or two-stage least squares, with the long-run
elasticity of partial adjustment; it can store the estimate and its standard
error in a matrix. `cge_elasticities ..., values uncertainty()` stores the
standard errors of library entries in the same form.

`cge_sensitivity, uncertainty()` draws those elasticities from normal
distributions with their relative standard errors, under any design, so that
quadrature gives the spread of results that the uncertainty of the estimates
implies. The tests are in `test_elas_estimate.do`, and section 66 of the
specification describes the methods.

## 0.54.0

Version 0.54.0 adds designs of sensitivity analysis and the importance of
each elasticity for each result.

`cge_sensitivity, design()` draws the elasticities (or the parameters of a
standalone model) at random as before, by a Latin hypercube (`lhs`), which
covers each factor's range evenly, or at the 2k points of Stroud's degree-3
Gaussian quadrature (`quadrature`), which gives the mean and standard
deviation of each result from a handful of solutions: six with one factor per
type of elasticity. `distribution(normal)` adds normal factors.

`importance` reports, for each result, the shares of its variance explained by
the elasticities in value added, Armington, CET and the top nest (or by each
parameter), from standardised regression coefficients, with R2. The tests are
in `test_sens_design.do`, and section 65 of the specification describes the
methods.

## 0.53.0

Version 0.53.0 adds emissions accounts, carbon pricing and a border carbon
levy on exports.

**Emissions accounts.** `cge_calibrate, emissions()` takes a matrix of
emissions by source and gas: commodities emit when used at home (by
activities, households, government, investment), activities through their
processes. `gwp()` weights the gases in CO2 equivalents.

**Carbon pricing.** The carbon price `cprice`, a parameter of `cge_shock` in
real terms, raises the prices final users pay, the cost of intermediate
inputs and of process emissions, and government revenue; `ccover` exempts
activities in part or in full and `ccoverf` final users. With nests of value
added, activities substitute capital for energy. The revenue is recycled
through the existing fiscal closures.

**A border levy on exports.** A market with a border carbon levy (`bprice`, in
foreign currency) buys the share `bshare` of a commodity's exports
(`bordershare()`), charging their embodied CO2 equivalents, direct or with
their inputs (`embodied()`). A share `bcredit` of the domestic carbon price is
credited against the levy, so a domestic price keeps at home revenue that
would otherwise be paid abroad.

The report has a table `emissions`, and the government table the carbon
revenue. The model is written to GAMS by `cge_gams`, with which it agrees
within 3e-11. The tests are in `test_carbon.do`, and section 64 of the
specification describes the equations.

## 0.52.0

Version 0.52.0 adds two conventions of the IFPRI standard model that SAMs
often need: margins recorded in one account, split among markets, and factor
income paid abroad fixed in foreign currency.

**Margins split by market.** `cge_map, splitmargins()` divides the margins of
an account among domestic sales, imports and exports (`splitmarkets()` chooses
the markets) at one rate per unit of value before margins: domestic sales and
exports at producer prices, imports including tariffs. Each market's margins
go to an internal margin account of that market, so the margins enter the
choice between imports and domestic goods, and exports at producer prices
exclude their margins. A SAM whose exports of a commodity exceed its output
because the f.o.b. value includes margins, such as beverages in the Malawi SAM
shipped with the package, then calibrates with those exports drawn from
domestic output. A commodity is now exported from domestic output whenever its
exports net of export taxes and export margins are below its output (before,
exports including margins were compared with output). Templates record the
role `splitmargins`.

**Factor income paid abroad.** `cge_calibrate, factorabroad()` sets, factor by
factor, whether payments to the rest of the world are a share of the factor's
income (`share`, the default and the model of earlier versions), fixed in
foreign currency (`foreign`), or a mix (a weight from 0 to 1). The part fixed in
foreign currency is the new parameter `frow`, which `cge_shock` can change, for
example to study higher repatriation of profits.

Both conventions are written to GAMS by `cge_gams`; GAMS agrees within 5e-10.
The tests are in `test_conventions.do`, and section 63 of the specification
describes them.

## 0.51.0

Version 0.51.0 ships a real SAM to work with, reads SAM files as they are
published, and speeds up the sparse LU's factorisation and solves.

**A real SAM.** The package ships IFPRI's 2019 Social Accounting Matrix for
Malawi (International Food Policy Research Institute 2023; Kankwamba, Pauw,
Randriamamonjy and Thurlow 2023, CC BY 4.0), unchanged, as
`cge_malawi_sam.csv`: 107 accounts in billions of kwacha, with 42 activities
and commodities, a transaction-cost account, three kinds of labour, land and
capital, enterprises, ten households, government, three tax accounts,
savings-investment and the rest of the world. `cge_sam using
cge_malawi_sam.csv` reads it from the package when the working directory has
no file of that name, and `r(filename)` gives the path of the file read. The
examples of `help cge_sam`, which named files that do not exist
(`mysam.xlsx`, `large_sam.csv`, `sam_cells.dta`), now read it in each form,
and those of `cge_template`, `cge_aggregate`, `cge_map`, `cge_balance` and
`cge_samexport` start from it; `help cge` and `examples/malawi_sam.do` take
it to the results of two simulations. The synthetic SAMs and the Malawi SAM
are installed as one bundle, `cge_sam_library.txt` (before,
`cge_synthetic_sams.txt`), since Stata's package files take at most 100
files.

**SAMs as published.** A SAM file often has a column describing the accounts
besides their codes, and a total row and column. `cge_sam` now leaves out
string variables other than the labels (before, an error), takes as labels by
default the string variable whose values are the names of the account
variables (before, the first), and checks a row and a column labelled
`total` or `totals` against the sums of the cells, within 1e-4 of the largest
total, before leaving them out; the direct reader does the same with the
leading text columns of a CSV file, and `labels()` names its column of
labels.

**Balancing and calibration.** RAS stopped (error 430) on a SAM with a
commodity produced by one activity and neither imported nor taxed, as
construction is in the Malawi SAM: the commodity's column total and the
activity's row total are one cell, but their targets, the averages of their
own totals, differed by the rounding of the SAM. Such accounts now take one
target. A balance check of the calibration that fails now names the account
and, when the SAM balances only to more than calibration allows (1e-9 of the
largest cell, against 1e-8 for `cge_map`), suggests `cge_balance`.

**The sparse LU.** The analysis now plans the factorisation and the solves.
The columns of the sparse block with no entry in U, which depend on no other
column, are factorised together, by vector operations; the solves with L and
U go by levels, the rows that do not depend on one another together, where
they went row by row (a loop over the rows with entries remains for factors
whose levels are as many as their rows, as in a chain); and the positions of
the entries of the dense block are found once. The factors are those of
version 0.50.1. Fastest of nine alternate runs in StataNow 19.5 on a laptop:

| System | Equations | Factorisation, before (s) | Now (s) | Solve, before (s) | Now (s) |
|---|---:|---:|---:|---:|---:|
| equations of one term each | 20,000 | 0.071 | under 0.001 | 0.018 | 0.001 |
| full system of a model from a SAM, 120 activities | 10,555 | 0.330 | 0.205 | 0.059 | 0.028 |
| reduced system, 200 activities | 3,418 | 0.247 | 0.214 | 0.038 | 0.020 |
| the Malawi SAM | 1,017 | 0.028 | 0.021 | 0.011 | 0.006 |

In the systems from a SAM most of the factorisation is then the Schur
complement of the dense block, whose cost is set by the entries of U times
the columns of the block. Each solve is also refined: while its residual
exceeds 1e-12 of the right-hand side, up to three corrections are solved for
with the same factors. A new test exposed a matrix of 400 equations with six
full rows, well conditioned (174), whose sparse block, with pivots chosen
among its own rows, had a condition number of 1e13; version 0.50.1 solved it
to 7e-4, version 0.51.0 to 1e-15. The tests of `test_samtools.do`,
`test_sparse.do` and `test_examples.do` cover the changes, and section 62 of
the specification describes them.

**Help and manual.** Besides the examples above, `help cge_calibrate` and the
manual's entry describe the balance checks of the calibration and the new
message, and `help cge_solve`, `help cge_options` and the manual's section on
the sparse LU describe the factorisation by levels and the refinement.

## 0.50.1

Version 0.50.1 speeds up three to four times the analysis of the sparse LU,
which chooses its pivot order once for each model, and about halves the time
of its factorisations of models from a SAM. The analysis spent most of its
time where little was to be done: each column with one entry, which is its
own pivot and leaves no row to update, went through the search of the pool
and the candidates, at about a millisecond a column in Mata, so that the
10,000 such columns of the full system of a model from a SAM with 120
activities, or the 20,000 of as many equations of one term each, took
seconds; they are now taken at once from a stack. And in the reduced system
of a model from a SAM with 200 activities the elimination filled in its last
450 rows and columns, which then had a fifth of their entries and made nine
tenths of its work, row by row; the rows left now join the dense block once
100 to 4,000 remain with a fifth of their entries in the pattern, and Mata's
dense LU factorises them. The candidate columns are also searched in order
of the least cost they allow, and no further once it exceeds the best.

In StataNow 19.5 on a laptop, in alternate runs of the two versions:

| System | Equations | Analysis, before (s) | Now (s) | Solve, before (s) | Now (s) |
|---|---:|---:|---:|---:|---:|
| equations of one term each | 20,000 | 2.0 to 2.4 | 0.6 | 2.7 to 3.0 | 1.6 |
| full system of a model from a SAM, 120 activities | 10,555 | 1.3 to 1.4 | 0.3 to 0.4 | 5.3 | 4.4 to 4.6 |
| reduced system, 200 activities | 3,418 | 3.0 to 3.3 | 0.7 to 0.8 | 8.1 to 8.9 | 5.9 to 6.2 |

The three factorisations of the reduced system took 1.7 to 1.9 seconds and
take 0.7. The solutions agree with those of the dense LU to the solver's
tolerance; the pivot order changes, so that the last digits of a solution
may differ from those of version 0.50.0. The help of cge, cge_options and
cge_set, and the manual, describe the large models the package now builds
and solves.

## 0.50.0

Version 0.50.0 solves large systems with a sparse Jacobian far faster, by
taking the sparse LU for them by default. Newton's steps factorised the
Jacobian with Mata's dense LU unless `cge_options, linsolver()` chose
another. The dense LU holds the Jacobian as a square matrix and factorises it
in time that grows with the cube of the number of equations, so that a
standalone model of 20,000 equations of one term each took six to seven
minutes to solve, and the full system of a model from a SAM with 120
activities three and a half. The default is now `linsolver(auto)`: the
sparse LU for systems of 1,000 equations or more whose Jacobian has at most
5 per cent of its entries in its pattern, with the rows of the sums of
revenue and spending, the balances and the price indexes counted as full,
and the dense LU for the others. `auto` took the sparse LU from 1,000
equations whatever the Jacobian; it now keeps the dense LU for a dense one,
such as that of an input-output model with sums over every sector, for which
the dense LU is about five times faster. Below 1,000 equations nothing
changes, and `linsolver(dense)` and `linsolver(sparse)` still choose one LU
for every system.

In StataNow 19.5 on a laptop, the solve alone:

| System | Equations | Before (s) | Now (s) |
|---|---:|---:|---:|
| equations of one term each | 20,000 | 345 to 434 | 2.5 |
| equations of one term each | 8,000 | 32.5 | 0.9 |
| equations of one term each | 2,000 | 1.2 | 0.3 |
| full system of a model from a SAM, 120 activities | 10,555 | 212 | 5.3 |
| reduced system, 120 activities | 2,045 | 2.8 | 2.4 |
| reduced system, 200 activities | 3,418 | 9 to 15 | 8 to 13 |
| a dense input-output model of 500 sectors | 1,005 | 26 | 26 |

The solutions are those of the dense LU to the solver's tolerance, within
1e-10 in the tests, which compare the two on systems on both sides of 1,000
equations and of the 5 per cent threshold.

## 0.49.1

Version 0.49.1 reads sets of many labels in time that grows with their
number rather than with its square, and builds the variables, parameters
and equations written over them in the same way. A list of 20,000 labels,
`cge_set j = v1 v2 ... v20000`, took more than an hour and a half and now
takes about three seconds. `cge_set` read each label against a copy of the
rest of the list and took each label as the union of the elements before it
with one more, rebuilding a table of all of them; the checks of a label
against the domain or every label of the model, and of each pair against
the labels of its sets, searched them one by one. The list is now read once,
the union grows in one hash table, and the checks use hash tables made once
per command. A domain of several indexes is no longer listed whole unless
`yes`, `not` or a condition needs it. Every check of a new name read the
labels of all the sets one at a time, so that even `cge_variable T` took a
second beside a set of 2,000 labels. And each element of a variable,
parameter or equation over a set read all the labels of the set again to
put its own in; they are now found only for a lag or lead of the index,
from the table that a build keeps, which `cge_parameter` and the conditions
of a domain now keep as well.

In StataNow 19.5 on a laptop, with sets of 2,000 and 20,000 labels (before:
the code of version 0.48.0, which these commands share with 0.49.0):

| Command | 2,000, before (s) | 2,000, now (s) | 20,000, now (s) |
|---|---:|---:|---:|
| `cge_set j = v1 ... vn` | 60.2 | 0.34 | 3.1 |
| a second set of n new labels | 51.7 | 0.38 | 3.9 |
| a subset of half of them, `cge_set s(j) = ...` | 21.6 | 0.19 | 2.1 |
| n pairs, `cge_set m(j,j2) = v1.wn ...` | 3.3 | 0.31 | 3.3 |
| n labels from data, `cge_set k, from(lab)` | 6.5 | 0.32 | 3.7 |
| `cge_variable T` beside them | 6.1 | 0.08 | 0.8 |
| `cge_variable V(j), value(1)` | 2.3 | 0.35 | 7.4 |
| `cge_parameter b(j) = 1 + ord(j) / n` | 3.5 | 0.55 | 6.5 |

Equations over such sets are built faster as well: 20,000 equations of one
term each, `cge_equation FV(j): V(j) = b(j)`, in 17 seconds instead of about
400, since the starts, lengths, labels and GAMS text of an equation's
elements are now added once per equation, as its rows were from version
0.49.0. A model over a set of 20,000 labels, with the set, a parameter and
two variables, is set up in 14 seconds instead of more than an hour and a
half. The solve is not changed.

The sets, their elements and their order, and the errors are unchanged, and
so are the models built over them: the sets in the table, and the rows,
labels, GAMS text and base values of a test model with conditions, lags and
leads, match those of version 0.48.0 exactly.

## 0.49.0

Version 0.49.0 builds standalone models with many terms two to nine times
faster, and the equations, their postfix rows and their GAMS text do not
change. `cge_equation` wrote out each sum, such as `sum(j, a(j,i) * X(j))`,
as one term per element of its set and compiled every term token by token; a
model of 200 dense sectors writes out about 80,000 terms. A sum or product
whose body has only numbers, arithmetic, `exp()`, `ln()`, `log()`, `sqrt()`
and references to variables and user parameters is now compiled once, with a
placeholder for the index, and the values of the references for all its
terms are found together from the positions of the labels. Sums with
conditions (`$`), `ord()`, lags or leads of the index, other functions or
inner sums are written out as before. The values of the equations at the
base are also kept, so that each `cge_equation` evaluates only the elements
it adds.

In StataNow 19.5 on a laptop, building the dense models with `cge_equation`:

| Sectors | Equations | Before (s) | Now (s) |
|---:|---:|---:|---:|
| 25 | 55 | 1.21 | 0.50 |
| 50 | 105 | 3.09 | 0.88 |
| 100 | 205 | 10.79 | 1.92 |
| 200 | 405 | 44.03 | 5.00 |

Building and solving the model of 200 sectors now takes about 10 seconds,
against 48 in version 0.48.0 and 134 in version 0.47.2. One sum of 2,000
terms builds in 1.5 seconds instead of 42. The solutions are unchanged and
agree with GAMS/PATH to within 4e-11. Equations without such sums, the solve
and models from a SAM take the same time as before.

## 0.48.0

Version 0.48.0 solves standalone models with many terms 12 to 20 times
faster, and the equations and their solutions do not change. The residuals
and derivatives of the user equations were computed by reading the postfix
rows of each element one at a time, which costs about a microsecond a row in
Mata; a model of 200 dense sectors has 528,000 rows. All the simple elements
now form one tape, grouped so that each group of like operations is one
vector operation, and the Jacobian comes from one reverse sweep of the tape.
The tape is made once, in under a second at that size. Elements with lags,
leads, comparisons or functions of several arguments stay row by row.

In StataNow 19.5 on a laptop, the solve alone:

| Sectors | Equations | Before (s) | Now (s) |
|---:|---:|---:|---:|
| 25 | 55 | 0.93 | 0.06 |
| 50 | 105 | 3.28 | 0.18 |
| 100 | 205 | 15.11 | 1.26 |
| 200 | 405 | 84.99 | 4.40 |

At every size the solutions agree with GAMS/PATH to within 4e-11.
Time spent by `cge_equation` building these models is unchanged, and models
from a SAM take the same time as before.

## 0.47.2

Version 0.47.2 reads the values of user parameters from data,
`cge_parameter NAME(i,j), from() labels()`, in time that grows with the
number of observations rather than with their product with the number of
elements. For each observation of long data `cge_parameter` searched every
element of the parameter, so a parameter of 100 x 100 elements made about
10^8 comparisons of labels and took about five minutes in StataNow 19.5 (30
seconds for 50 x 50), most of the time it took to build a standalone model of
100 sectors; it now takes about a second (half a second for 50 x 50). The
elements are found in a hash table of their labels, made once by each
command; so are the pairs of `values()`, which took several minutes for every
element of a 100 x 100 parameter and now take about ten seconds, most of them
spent reading the list, and the labels of the rows of wide data. The values
are unchanged: rows without a first label or a value are skipped, a label
that is not an element stops with error 111, a later row replaces an earlier
one, and the labels of three or more indexes are joined by periods as before.

## 0.47.1

Version 0.47.1 fixes the sparse LU of Newton's steps (`cge_options,
linsolver(sparse)`, and `auto` from 1,000 equations), which stopped with a
conformability error, `r(3200)`, for a system of one equation and for a
system with a single row of many entries, such as one total over 60 goods,
which the LU sets apart as a dense block of one row. It also stopped on
some singular matrices instead of reporting them, and, with
`scaling(ruiz)`, on a 1 x 1 matrix whose entry was given twice. In Mata a
1 x 1 vector is also a row vector, so subscripting it by a column of
another length gives a row. `solver(highs)` stopped in the same way for a
linear programme of one variable. Solutions with the sparse LU agree with
those with the dense LU to about 1e-15; the models and other solvers are
unchanged.

## 0.47.0

Version 0.47.0 builds standalone models with sums over large sets more than
20 times faster. Each `cge_variable` and `cge_equation` compiled every user
definition again, writing out and compiling sums in time that grew with the
square of their terms: a model of Cobb-Douglas prices and markets of 50 goods,
each using every good, took about 86 seconds to build, and one of 100 goods
four to seven minutes; they now take about 4 and 11 seconds. A definition
whose text and whose inputs are unchanged takes the elements compiled
before, and the elements compiled are those of version 0.46.0. The first
solve of each session in Stata 16 or later no longer starts Python and
imports SciPy unless `cge_options, linsolver(python)` asks for it (`&` in
Mata evaluates both its sides), which took from 5 seconds to most of a
minute.

## 0.46.0

Version 0.46.0 adds MPSGE's nests indexed by a set (`g.tl:`), as GTAP's
models nest imports and domestic goods for each commodity, with an
elasticity of each: a model with such nests and a tariff agrees with
GAMS/MPSGE to about 1e-14.

## 0.45.0

Version 0.45.0 completes `cge_mpsge` with MPSGE's auxiliary variables and
constraints, endogenous tax rates (`n:`, `m:`), rationed endowments (`r:`),
report variables and starting levels: an equal-yield tax and a floor on the
real wage with unemployment agree with GAMS/MPSGE to about 1e-14.

## 0.44.0

Version 0.44.0 adds `cge_mpsge`, which writes a model as MPSGE writes one:
sectors, commodities and consumers, with production blocks (`prod:`) and
demand blocks (`demand:`) whose records give reference quantities, prices
and taxes of nested CES and CET functions. `cge_mpsge end` writes it as the
mixed complementarity problem MPSGE generates, zero profits, market
clearing and income balance, in user variables and equations of a
standalone model; `cge_mpsge using` reads the model of a GAMS program
between `$ontext` and `$offtext`. Three test models, with taxes, nests,
joint products, a free good and a sector that shuts down, agree with
GAMS/MPSGE to about 1e-13.

## 0.43.0

Version 0.43.0 evaluates the `$` conditions of user variables and equations
at each solve, as GAMS does: with `cge_options, conditions(solve)`, a shock
to a parameter that a condition uses brings elements into their domains, or
takes them out, at the next `cge_solve` and in each scenario of `cge_loop`.

## 0.42.0

Version 0.42.0 adds an experimental link to SCIP: `cge_solve,
minimize(expression) solver(scip)` solves nonlinear and mixed-integer
programmes, nonconvex ones included, to a global optimum within SCIP's
tolerances, through the Python package PySCIPOpt, on Stata 16 and later.

## 0.41.0

Version 0.41.0 adds an experimental link to IPOPT: `cge_solve,
minimize(expression) solver(ipopt)` solves a nonlinear programme with IPOPT
through the Python package cyipopt, with the package's exact Jacobian and
Hessian, on Stata 16 and later.

## 0.40.0

Version 0.40.0 adds terms to the model's own equations: `cge_variable NAME =
expression, add(BLOCK)` adds a variable to the right side of a built-in
equation block, such as government revenue or market clearing, while the
block's own formula and derivatives stay; `cge_gams` writes the terms into
the GAMS model.

## 0.39.0

Version 0.39.0 passes the results of standalone models to household surveys:
with the roles of its variables, `cge_microsim` takes a standalone model's
groups, goods, prices and incomes as it takes those of a model from a SAM.

## 0.38.0

Version 0.38.0 extends `cge_sensitivity` to standalone models: it draws the
parameters named in `vary()`, runs an optional `calibrate()` program, and
measures each draw from its own benchmark.

## 0.37.0

Version 0.37.0 reports standalone models. `cge_model roles` names the
variables of a model's groups, goods, prices, consumption and incomes, and
`cge_report` then gives each group's expenditure, price indexes and welfare;
`items()` adds measures written in the user language to the report of any
model.

## 0.36.0

Version 0.36.0 adds a feasibility restoration phase to the interior point:
where its steps cannot reduce the infeasibility, it minimises the residuals
within the bounds and goes on, or stops at a local minimum of the
infeasibility (model status 5). `cge_iis` finds an irreducible infeasible set
of a scenario's bounds and constraints, by the deletion filter.

## 0.35.0

Version 0.35.0 adds `cge_structure`: from the Jacobian's pattern, a maximum
matching of equations and variables, the over- and under-determined parts of
a structurally singular system (the equations and variables at fault, named),
and the blocks of its square part in the order they can be solved;
`cge_solve, blocks` solves a standalone model block by block.

## 0.34.0

Version 0.34.0 adds box pairs, `cge_equation NAME: lhs = rhs, perp(VAR)
lower(#) upper(#)`: an equation paired with a variable between bounds, as
PATH writes a mixed complementarity problem, for tariff-rate quotas and
capped instruments; GAMS gets the same pairs.

## 0.33.0

Version 0.33.0 adds `cge_options, scaling(ruiz)`: Ruiz's equilibration of
each Jacobian of Newton's method before it is factorised, for badly scaled
models (on a test model the condition number fell from 5.4e8 to 3.9); the
Newton steps and solutions are unchanged.

## 0.32.0

Version 0.32.0 makes the Jacobian of runs with perfect foresight exact in
every state: debt, the efficiency of growth targets, population and labour
forces, in place of central differences, as capital stocks already were.

## 0.31.0

Version 0.31.0 makes the Jacobian of linked regions (`cge_region`) exact:
each region's equations in its world prices and tariffs, and the link
equations through the price indexes and quantities of the trade routes,
in place of central differences.

## 0.30.0

Version 0.30.0 differentiates long expressions of the user language in
reverse: a sum over a thousand elements, in an equation or the objective of
a nonlinear programme, takes one pass back instead of a row of a thousand
derivatives at every step (four times faster at 1,024 variables, and
memory that grows with the expression, not its square). Forward
differentiation also no longer returns missing derivatives where a constant
part of an expression has none, as `sqrt(par)` with `par` = 0, and
`cge_equation, clear` works in a standalone model.

## 0.29.0

Version 0.29.0 adds set algebra to `cge_set`, as GAMS's subsets and dynamic
sets: `cge_set imp(c) = yes$(tm(c) > 0)` for the commodities with tariffs,
`cge_set others(c) = not imp`, unions, intersections and differences with
`+`, `*` and `-`, subsets checked against their domain, and sets of pairs
from conditions, `cge_set large(f,a) = yes$(QF(f,a) > 20)`.

## 0.28.0

Version 0.28.0 gives nonlinear programmes exact second derivatives: the
interior point's Hessian of the Lagrangian comes from differentiating the
compiled objective and equations twice, in place of differences of exact
gradients, with the same iterations (27 to 35 times faster on the test
problems). Branch and bound also solves programmes without equations, whose
nodes at a bound it used to lose.

## 0.27.1

Version 0.27.1 fixes installation error `r(640)`, "package file too long".
The package now installs 95 files, within Stata's limit of 100, by bundling
the synthetic SAMs, model library and GAMS support files. Their original
source files remain in the repository. Parallel scenario runs also wait for
the worker's complete status record, preventing an intermittent empty-status
error. Model equations and numerical solvers are unchanged.

## 0.27.0

Version 0.27.0 is an experimental prototype of links to solvers through
Stata's Python, on Stata 16 and later with SciPy only: `cge_options,
linsolver(python)` factorises Newton's Jacobians with SuperLU (2 to 2.5 times
faster solves of the largest benchmark models), and `cge_solve,
solver(highs)` solves linear and mixed-integer programmes with HiGHS. Stata
13 to 15 keep the package's own solvers.

## 0.26.0

Version 0.26.0 adds lags and leads on ordered sets, as in GAMS: `K(t-1)`,
`K(t+1)` and the circular `t++1` and `t--1`, 0 beyond the set.

## 0.25.0

Version 0.25.0 lets user sets, parameters, variables and equations have
three or more indexes, as `X(i,j,k)`, with sums over tuples of indexes and
sets of tuples, `cge_set m(i,j,k) = p1.q1.r1 ...`.

## 0.24.0

Version 0.24.0 finds Nash equilibria by Newton's method on the players'
first-order conditions (`cge_nash solve, method(newton)`) and damps best
responses (`damping()`); starts nonlinear programmes and the relaxations of
branch and bound from several points (`cge_solve, starts()`); and, on
Stata 16 and later, runs `cge_loop, parallel()` from batch mode by starting
the processes through Stata's Python integration. Parallel runs from batch
mode work only on Stata 16 and later with Python; Stata 13 to 15 solve the
scenarios one after another, with a note.

## 0.23.0

Version 0.23.0 fixes sums over an alias whose labels are the names of
indexes (labels g1 to g3 with the aliases g2 and g3), scales `cge_optimize`'s
instruments by no less than 1 per cent of their range, and tries a GAMS run
of the export check again after a licence error.

## 0.22.1

Version 0.22.1 fixes equations over two indexes whose element labels are
the names of indexes (labels t1, t2 with the alias t2).

## 0.22.0

Version 0.22.0 lets `cge_optimize` start from instruments on their bounds and
adds a Ramsey growth model to the library.

## 0.21.0

Version 0.21.0 adds a library of ready-to-run models in the user language
(`cge_modlib`), from an exchange economy to Dantzig's transportation problem,
a knapsack and a Stackelberg game, and error messages that point to the place
in an equation.

## 0.20.0

Version 0.20.0 finds Nash equilibria of players who each choose instruments
to maximise an outcome (`cge_nash`), and the choice of a Stackelberg leader;
Cournot and Stackelberg closed forms are reproduced.

## 0.19.0

Version 0.19.0 solves the scenarios of `cge_loop` in several Stata processes
at once (`parallel()`), merging their simulations as one run.

## 0.18.0

Version 0.18.0 adds integer and binary variables (`cge_bound, integer` or
`binary`): a nonlinear programme with them is solved by branch and bound, as
GAMS's MINLP and MIP models are, and exported to GAMS as one.

## 0.17.0

Version 0.17.0 adds named models over subsets of the equations of a
standalone model, as GAMS's model statement (`cge_model define`), solved on
their own with `cge_solve, model()`, from the levels of a stored simulation
(`from()`) and with variables held at their levels (`hold()`), so that a
model can be solved block by block.

## 0.16.0

Version 0.16.0 adds solver options as GAMS's option statement (`cge_options`:
tolerance, iteration and time limits, the Jacobian of Newton's method,
saved with the model) and reports GAMS's model and solver statuses for every
solve, stored with each simulation.

## 0.15.0

Version 0.15.0 gives `cge_optimize` exact derivatives with respect to the
instruments, from the model's exact Jacobian at each solution by the implicit
function theorem, so that the optimiser needs far fewer solves of the model,
and solves standalone models as nonlinear programmes, `cge_solve,
minimize()` or `maximize()`, by a primal-dual interior-point method after
Waechter and Biegler, with the marginals of the equations. It reproduces
problem 71 of Hock and Schittkowski, balances a matrix by cross entropy to
the RAS solution, and agrees with IPOPT in GAMS.

## 0.14.0

Version 0.14.0 solves constraints and the inequalities of user equations by
a semismooth Newton method, as complementarity problems: every constraint in
Fischer-Burmeister form, all at once, with a non-monotone line search; the
active-set method of earlier versions is the fallback and an option
(`cge_options, mcp()`). It solves problems of MCPLIB with known solutions,
including Kojima and Shindo's, and agrees with PATH.

## 0.13.0

Version 0.13.0 adds standalone models, `cge_model new`: a model written whole
in the language of `cge_variable` and `cge_equation`, as a GAMS program is,
without a SAM or the built-in equations. Sets take labels of their own or
come from the data in memory, parameters are calibrated by assignments
evaluated element by element (`cge_parameter share(c,a) = io(c,a) /
sum(c2, io(c2,a))`, with conditions), a SAM in memory becomes a parameter
with two indexes, and variables start at levels given by expressions.
`cge_model describe` gives GAMS-style model statistics. The standard model
written this way (`examples/standard_model.do`) reproduces the built-in
model's solutions to about 1e-12, and GAMS solves it to the same solution.

## 0.12.0

Version 0.12.0 adds linked regions, `cge_region`: calibrated single-country
models, each from its own SAM with its own closure and shocks, solved together
with bilateral trade, as multi-region models such as GTAP are. Each region's
imports of a commodity it trades with the others are a CES aggregate of the
routes into it, from the other regions and the rest of the world, at prices
that include each route's tariff; its world prices and average tariffs are
link variables. `cge_region tariff` changes tariffs by route, so a free-trade
area is one command. The solutions agree with a Python reference of the
linked model to 1e-8.

## 0.11.0

Version 0.11.0 adds `cge_nest`, which declares a nested CES or CET block as
MPSGE's production blocks do: `cge_nest begin` with the output, its price and
the top elasticity, `cge_nest nest` and `cge_nest input` or `output` for the
tree, and `cge_nest end`, which writes it as user equations in calibrated
share form in place of the built-in equations named in `replace()`. A block
of value added at the built-in elasticity gives the built-in solution, and a
block of two nests the built-in nests of value added, to 1e-10.

## 0.10.2

Version 0.10.2 adds perfect foresight: `cge_dynamic, foresight` solves the
periods of a run together, with `lead()` in user equations for the values of
later periods, a terminal condition beyond the last
(`terminal(constant|growth|base)`) and `tperiod`, `tfirst` and `tlast` for
equations of their own in a period. Capital stocks, public debt, efficiency
under growth targets and, with a death rate, population become states of the
stacked system, solved by Newton's method with the sparse LU; without leads it
gives the recursive run.

## 0.10.1

Version 0.10.1 adds a sparse LU for Newton's steps, `cge_options,
linsolver(sparse|auto)` or `cge_solve, sparse`: a pivot order chosen once by
Markowitz's rule with threshold pivoting, the rows with many entries in a small
dense block, and each Jacobian factorised in that order. It holds systems far
larger than the dense LU can, the full system of large models among them.

## 0.10.0

Version 0.10.0 exchanges data with GAMS through GDX files: `cge_gdx write`
writes the SAM, the calibrated parameters and the levels of the variables;
`cge_gdx read` reads any symbol of a GDX file, to the last bit; and `cge_sam
using model.gdx, symbol(SAM)` reads a SAM from one.

## 0.9.9

Version 0.9.9 adds scenario loops, as GAMS's loops and GUSS: `cge_loop,
name(tariff) values(tm(com_man) = 0(0.05)0.3) measures(YG)` solves each
scenario from the one before, stores it, collects measures and returns the
results as a dataset; `cge_gams, loop()` writes the loop for GAMS.

## 0.9.8

Version 0.9.8 adds GAMS's attributes of variables, `cge_bound` (`.lo`,
`.up`, `.scale`, `.l`, `.fx`); the solution listing with bounds and marginals,
`cge_listing, solution`; and shadow prices of targets and constraints, and
reduced costs of instruments, from `cge_optimize`.

## 0.9.7

Version 0.9.7 adds the functions of GAMS to the language of user variables
and equations, `max()`, `min()`, `abs()`, `sqr()`, `log10()` and `ifthen()`,
products and extremes over sets, `prod()`, `smax()` and `smin()`, `card()`,
and macros, as GAMS's `$macro`:
`cge_macro ces(x, y, d, r) = (d * x^(-r) + (1 - d) * y^(-r))^(-1 / r)`.

## 0.9.6

Version 0.9.6 lets `cge_microsim` draw its results, `graph(gic incidence
poverty shapley ...)`, in the style of figures in economics journals, and save
them as PDF, EPS or PNG files with `gexport()`.

## 0.9.5

Version 0.9.5 adds `cge_listing`, the equation listing and infeasibility
report of a GAMS run: every element of the model's equations at a simulation,
the base or the current point, with its left and right sides and scaled
residual, and the elements that are infeasible, largest first.

## 0.9.4

Version 0.9.4 lets `cge_optimize` take any expression of the user language
as its objective or targets, with inequality constraints, as in an NLP model:
`cge_optimize, instruments(tm(com_man)) maximize(YG) constraints(QM(com_man) >= 0.98 * base(QM(com_man)))`.

## 0.9.3

Version 0.9.3 lets a user equation take the place of elements of the
model's own equations, as a GAMS modeller would edit them:
`cge_equation qe: QE(com_agr) = base(QE(com_agr)), replace(T2(com_agr))` holds
agricultural exports at the base in place of their export supply.

## 0.9.2

Version 0.9.2 adds lags to user equations: in a dynamic run,
`lag(GL)` is the value of `GL` in the period before and `lag(QA(act_man), 2)`
the value two periods before, so stocks and partial adjustment, such as
`GL = 0.5 * lag(GL) + 0.5 * YG / base(YG)`, can be written in the model's own
terms; GAMS receives the lagged values period by period.

## 0.9.1

Version 0.9.1 gives user variables and equations two indexes, as in
`cge_variable X(c,h) = PQ(c) * QH(c, h)`, with sums over two indexes,
`sum((c,h), X(c,h))`, and sets of pairs, `cge_set map(a,c) = act_agr.com_agr
act_man.com_man`, which serve, as GAMS mapping sets do, in sums,
`sum(map(a,c), PA(a) * QA(a))`, and in conditions, `Y(a,c)$(map(a,c))`.

## 0.9.0

Version 0.9.0 brings GAMS's complementarity to user equations: an inequality,
`QM(com_man) =l= 1.02 * base(QM(com_man)), perp(RM(com_man))`, is paired with
a variable that the closure fixes and that moves only when the inequality
binds, as in a mixed complementarity problem. Quotas, capacity limits, floors
on spending and minimum prices can so be written in the model's own terms.
User variables can also be exogenous or bounded.

## 0.8.3

Version 0.8.3 completes the survey link with three tools. Survey weights can
be adjusted, by minimum relative entropy, so that totals such as employment
by sector follow the model, as in reweighting approaches to macro-micro
simulation; standard errors from the survey design (`svyset`) accompany the
mean and the poverty measures; and `cge_sensitivity, keep()` stores each draw
of the elasticities, so that `cge_microsim, bands()` gives the range of
poverty and inequality across them.

## 0.8.2

Version 0.8.2 adds fiscal incidence to `cge_microsim`, as the Commitment to
Equity (CEQ) method measures it, before and after a simulation: market, net
market, disposable, consumable and final income; for each tax and benefit,
its concentration coefficient, Kakwani index, coverage and marginal
contribution to inequality and poverty; the Reynolds-Smolensky index and
fiscal impoverishment. Taxes and benefits change with the model, and in-kind
health benefits with its health spending, so the incidence of health spending
can be traced from the budget to the household.

## 0.8.1

Version 0.8.1 adds welfare and decomposition to `cge_microsim`: each
household's equivalent and compensating variations, consistent with the
groups' welfare in `cge_report`, and, with `decompose`, the contribution of
each channel (each source of income, direct taxes and savings, prices) to
every change in poverty and inequality, by the Shapley method, with the
growth and redistribution components of the change in poverty.

## 0.8.0

Version 0.8.0 extends the link to household surveys (`cge_microsim`): several
simulations in one call, with every result as a dataset; several poverty
lines, including lines that differ by household, and the number of poor; the
Theil index, mean log deviation, GE(2), Atkinson indexes and the Palma and
S80/S20 ratios beside the Gini coefficient; and incidence by decile (or any
number of quantiles) of base consumption per person, with the growth
incidence curve. Quantile groups and percentiles are those of Stata's `xtile`
and `_pctile`.

## 0.7.2

Version 0.7.2 adds conditions, as GAMS's dollar operator: a sum over the
elements that meet a condition, `sum(c$(tm(c) > 0), PM(c) * QM(c))`, a term
that is 0 where a condition fails, and user variables and equations defined
only for some elements, `TMV(c)$(tm(c) > 0)`. Conditions use comparisons,
`&`, `|`, `!`, set membership, `sameas()` and `ord()`, and are evaluated at
the base, so the model has the same equations in every scenario, in Stata and
in GAMS.

## 0.7.1

Version 0.7.1 adds user sets and parameters (`cge_set`, `cge_parameter`): a
set of elements, such as the goods or the health commodities, serves as the
index of user variables, equations and sums, and a parameter with values of
the user's own, by element, from options or from the data in memory, enters
user equations, is changed by `cge_shock`, may be an instrument of
`cge_optimize`, and is written into the GAMS program. A user equation that
does not hold at the base no longer stops the model from being calibrated
again.

## 0.7.0

Version 0.7.0 solves faster: the Jacobian is exact, from the derivatives of
every equation of the model and forward differentiation of user equations,
and Newton's method continues after each step with Broyden's updates of the
inverse Jacobian. On a synthetic SAM with 40,190 equations (4,254 in the
reduced system), a tariff removal takes 27 to 32 seconds in Stata 13.1/IC
instead of 96, and 27 to 29 in StataNow/MP 19.5 instead of 72. `cge_solve` also notes
solutions whose quantities, prices or incomes collapse to zero or turn
negative, which satisfy the equations but rarely make economic sense.

## 0.6.4

Version 0.6.4 corrects the help files against the commands and fixes the
faults that the review found: `cge_solve` stops with error 459 when a user
variable has no equation; user variables are shocked over their own sets;
the Excel report has a sheet for public debt; `cge_dynresults` keeps the data
in memory when a run cannot be loaded; a poverty line must be positive; the
template's roles sheet lists every role; and commands no longer leave the
results of the commands they call in `r()`. A dynamic run that fails now
stores nothing: before, the periods solved until the failure were kept and,
when an earlier run had the same name, mixed with its later periods. Every
example in the help files runs on the SYNTHETIC data shipped with the
package, except those that name the user's own files.

## 0.6.3

Version 0.6.3 builds the Jacobian with one-sided differences, one evaluation
of the equations for each group of variables instead of two. On a synthetic
SAM with 40,190 equations, a tariff removal took 96 seconds in Stata
13.1/IC and 72 in StataNow/MP 19.5 on four cores; the solutions were unchanged.

## 0.6.2

Version 0.6.2 brings GAMS solutions back into Stata (`cge_gams ..., import()`):
the solution is checked against the model's equations and stored as a
simulation, for reports and microsimulation. On a synthetic SAM with
40,190 equations (4,254 in the reduced system), a tariff removal took
143 seconds in Stata 13.1/IC, 127 in StataNow/MP 19.5 on four cores
and 4.1 in GAMS with PATH, so larger models are best solved in GAMS.

## 0.6.1

Version 0.6.1 adds user variables and equations (`cge_variable`, `cge_equation`;
Section 19), written in a small language that Stata compiles for its solver
and `cge_gams` writes into the GAMS program. With closure swaps they give new
closure rules, such as nominal government consumption fixed with volumes
adjusting.

## 0.6.0

Version 0.6.0 adds policy optimisation (`cge_optimize`; Section 18): a few
instruments, such as a tax rate or a public service, chosen to maximise or
minimise a report measure, such as household welfare, or to reach targets,
with the model solved at every trial. It agrees with scipy's SLSQP to about
1e-6 in the instruments, the precision to which a flat optimum can be
located, and a target for government savings reached by the direct tax rate
reproduces the closure `fixgsav` to 1e-10.

## 0.5.3

Version 0.5.3 exports dynamic runs to GAMS (`cge_gams using dir, dynamic(run)`):
GAMS solves the periods in order, each from the solution of the one before.

## 0.5.2

Version 0.5.2 combines the output of a commodity from several activities by a
CES function, as in the IFPRI standard model (`cge_calibrate, sigmaac(com_man:2)`;
Section 17.3): each activity is paid its own price, instead of the outputs
being perfect substitutes.

## 0.5.1

Version 0.5.1 adds nests of value added (Section 17.2): labour as a
combination of skill types, or capital with energy, each nest with its own
elasticity (`cge_calibrate, nests(labour: lab_hi lab_lo, ke: cap com_ene)
sigmanest(labour:1.5 ke:0.4)`). A commodity in a nest leaves intermediate
input, so that activities substitute energy for capital. A nest of factors
with the elasticity of value added reproduces the flat model to 1e-10.

## 0.5.0

Version 0.5.0 adds taxes on factor use, such as payroll taxes paid by
activities, and on factor income, as in the IFPRI standard and PEP models
(`cge_map, factortax(tax_pay:lab) factorincometax(tax_fy)`; Section 17.1),
with shocks `tf` and `tfy`. With a fixed labour supply, halving a payroll tax
on the synthetic SAM raises the net wage by 5 per cent and leaves the cost of
labour almost unchanged: workers bear the tax.

## 0.4.5

Version 0.4.5 brings three habits of GAMS modelling into the package.
Closure swaps fix any free variable and free any fixed one
(`cge_closure, swap(GSAV GADJ)`), and a closure that leaves an equation
without a free variable is rejected, naming the equation. A solve that fails
is retried by continuation, the shock applied in steps. A failure is followed
by diagnostics: the equations with the largest residuals, by element, and the
smallest pivot of the Jacobian.

## 0.4.4

Version 0.4.4 adds limits that may bind (`cge_constraint`; Section 16). Each
is a bound on one element of a variable, such as imports of a commodity or the
output of health services, paired with a variable that the closure fixes and
that may move in one direction. The solver finds whether each limit binds.
Quotas and capacity limits work through rents, paid to the government, a
household, an enterprise, a factor or the rest of the world. Other limits
switch the closure: a peg that holds until foreign borrowing reaches a limit,
or government spending cut once the deficit reaches a ceiling. Stata
(smoothed, then exact conditions), the Python reference (an active-set method)
and GAMS (a mixed complementarity problem solved with PATH) agree on 13 test
cases to 4e-12 or better, and `cge_gams` exports such scenarios.

## 0.4.3

Version 0.4.3 writes the model and a scenario as a GAMS program (`cge_gams`;
[docs/gams.md](docs/gams.md)). GAMS calibrates the model itself from the SAM
and the calibration settings, with the package's independent GAMS
implementation of the equations. It can then be solved with PATH, CONOPT or
KNITRO as a system of equations, or with IPOPT and other NLP solvers, and
compared with Stata's solution from within Stata. On 17 cases covering every
model feature and closure, the four solvers reproduce Stata's solutions to
4e-9 or better.

## 0.4.2

Version 0.4.2 adds structural path analysis (`cge_spa`; Defourny and Thorbecke
1984): the paths along which an injection reaches an account, each with its
direct influence, path multiplier and total influence, which add up to the
multiplier.

## 0.4.1

Version 0.4.1 adds SAM multiplier analysis (`cge_multiplier`; Pyatt and Round
1979): the accounting multipliers of the mapped SAM, their decomposition into
transfer, open-loop and closed-loop effects, and the fixed-price effects of
injections such as more government spending on health services, without
calibrating a model.

## 0.4.0

Version 0.4.0 adds a user manual (now the
[Reference Manual](docs/manual/cge-stata-manual.pdf)), and a worked
example that takes an unbalanced SAM through every step: a template,
aggregation, balancing, mapping, elasticities from the library, calibration
and checks, three policy simulations, report tables, sensitivity analysis, a
dynamic baseline and scenario, and poverty and inequality in a household
survey (`examples/raw_sam_to_results.do`). The test suite runs every example.

## 0.3.5

Version 0.3.5 adds a library of published elasticities
([docs/elasticities.md](docs/elasticities.md)): aggregate Armington and CET
elasticities for 51 African countries, income elasticities for nine
consumption categories in 47 African countries, a Frisch parameter, an African
capital-labour substitution elasticity, wage-curve elasticities and health
outcome elasticities, each with its source, the table and page where it is
printed, and the check made when it was read. `cge_elasticities` lists or
loads entries and returns them as options for `cge_calibrate`, mapping model
commodities to consumption categories; users can add their own entries.

## 0.3.4

Version 0.3.4 adds the health outcomes above. `cge_calibrate` gains
`sickdays()`, `sickelas()`, `mortality()` and `mortelas()`; `cge_shock`
changes the share of time lost (`sick`, for example an epidemic) and the
death rate (`mort`); the health report shows services per head, the share of
time lost, days worked, the death rate and the population; and
`cge_dynamic` gains `deathfactors()`, `deathshare()` and `workingage()`.
Deaths respond to health services within a period and change population and
labour from the next one. The elasticities are the user's, from studies of
the country; the package supplies none.

## 0.3.3

Version 0.3.3 adds the labour-market regimes above. `cge_calibrate` gains
`unemployment()`, `wagecurve()`, `minwage()` and `smoothing()`; `cge_closure`
gains the factor closures `wagecurve` and `minwage`; `cge_shock` changes the
labour force, the minimum wage and the wage curve's reference wage; reports
show the labour force and the unemployment rate, with rates in percentage
points; and the labour force grows in dynamic runs. The minimum-wage condition
is a complementarity condition, solved with the rest of the model in a
smoothed Fischer-Burmeister form, and the tests check it against the exact
regimes.

## 0.3.2

Version 0.3.2 adds the trade and household extensions above: home consumption
is read from the SAM's household payments to activities; `cge_map` gains
`domesticmargins()`, `importmargins()` and `exportmargins()`; `cge_calibrate`
gains `exportonly()` and `exportdemand()`; and `cge_microsim` prices home
consumption at the activity price.

## 0.3.1

Version 0.3.1 adds the fiscal instruments above. `cge_map` gains `vattax()`
and `vatshare()` (VAT recorded separately or within the sales tax);
`cge_calibrate` gains `vatcredit()`, `debt()`, `interest()`, `debtholders()`
and `foreignborrowing()`; `cge_closure, government(fixgsav sales)` and the
like choose the tax that replaces lost revenue; `cge_shock` changes VAT rates,
credit shares, interest rates and debt stocks; and `cge_report` adds VAT
revenue and a public debt table. A model saved by an earlier version is
upgraded when it is loaded.

## 0.3.0

Version 0.3.0 adds tools to prepare a SAM ([docs/sam_tools.md](docs/sam_tools.md)).
`cge_sam` reads SAMs of any size, as wide CSV files parsed directly (beyond
the 2,048 variables of Stata/IC) or as long data with one observation per
cell. `cge_template` writes an Excel or CSV template in which accounts are
given their roles, pairs and aggregation groups; `cge_map using` and
`cge_aggregate using` read it. `cge_aggregate` merges accounts. `cge_balance`
balances a SAM by generalised RAS, given every account's total, or by cross
entropy, estimating the totals subject to balance and any known totals; both
keep signs, zeros and fixed cells. `cge_samexport` writes the SAM.

## 0.2.2

Version 0.2.2 links simulations to household survey data (`cge_microsim`).
Each survey household's income sources, consumption and prices change as the
model says they change for its group. The command reports poverty and
inequality before and after, using the survey's own weights and poverty line.

## 0.2.1

Version 0.2.1 adds sensitivity analysis (`cge_sensitivity`). It runs Monte Carlo
draws of the elasticities, recalibrates the model for each draw, and gives the
distribution of every report measure.

## 0.2.0

Version 0.2.0 adds recursive dynamics (`cge_dynamic`). Capital accumulates from
investment, which is allocated among activities by relative rental rates. Other
factors, population, government and foreign flows grow at given rates.
Efficiency grows at a given rate or is calibrated to a GDP growth target, and
scenarios reuse the baseline's efficiency path. Shocks can vary over time.
Every period is stored as a simulation for `cge_report`, and `cge_dynresults`
compares a run with its baseline. Five runs agree with the Python reference to
about 1e-13 in every period.

Version 0.2.0 also solves much larger models. Explicit definitions are left out of
the Newton system, and the rows with many variables get exact derivatives. LU
factors are reused across Newton steps. A synthetic SAM with 250 activities and
20 households (40,190 equations, 4,254 solved) solves a tariff removal in about
3 minutes on a laptop with Stata 13; see [tools/bench](tools/bench/README.md).
From version 0.3.0, a SAM with more accounts than Stata/IC can hold as
variables is read directly from a CSV file or from long data.

## 0.1.15

Version 0.1.15 adds standard report tables for several simulations side by side
(macroeconomic aggregates, government, institutions, factors, sectors, health,
and equivalent and compensating variations), to screen, Stata or Excel
(`cge_report`); the calibrated parameters as a dataset (`cge_parameters`); and
saving and loading a model with its simulations (`cge_save`, `cge_use`).

## 0.1.13

Version 0.1.13 adds shocks to the fund's contribution rates, purchases and
transfers received; version 0.1.14 adds shocks to factor efficiency.

## 0.1.10

Version 0.1.10 adds shocks to government and investment demand by product and to
transfers, such as public spending on health services or donor funding.

## 0.1.9

Version 0.1.9 speeds up the solver for large SAMs: the Jacobian combines exact
derivatives for the aggregate equations with grouped central differences for
the sparse rest (on a 4,439-equation model, about 3 seconds instead of about
250). It also repairs the fallback solver, which failed in Stata 13.

## 0.1.6

Version 0.1.6 makes the homogeneity and perturbed-start checks independent of
the units of the SAM.

## 0.1.5

Version 0.1.5 keeps benchmark replication exact when a CET or Armington share
is close to one, as with a low elasticity and a very small trade share.

## The standard model, versions 0.1.1 to 0.4.4

The standard single-country model of [docs/model_spec.md](docs/model_spec.md)
gained its features in these versions:

- CES or Cobb-Douglas value added, Leontief intermediate inputs; a Leontief,
  CES or Cobb-Douglas nest between value added and intermediate inputs (version
  0.1.12); activities may produce several commodities in fixed proportions
  (version 0.1.4);
- CET transformation between exports and domestic sales, Armington aggregation
  of imports and domestic goods;
- households with Cobb-Douglas or, from version 0.1.11, linear expenditure
  system (LES) demand (non-profit institutions can be mapped as households),
  enterprises, and transfers among institutions and with the rest of the world
  (version 0.1.2);
- government with direct, sales, import, export and activity taxes,
  savings-investment and the rest of the world;
- a social health insurance fund (version 0.1.13), financed by contributions on
  factor income and by transfers from the government and the rest of the world,
  which buys health services with its revenue less a fixed share saved;
- factors in efficiency units (version 0.1.14): an exogenous efficiency for each
  factor, and optionally an efficiency that rises with the volume of health
  services consumed, with an elasticity for each factor;
- selectable closures for the external account, government, savings-investment,
  the numeraire and each factor (mobile, activity-specific, unemployed, or,
  from version 0.3.3, a wage curve or a minimum wage);
- SAMs in national-accounts layout: exports recorded as sales by activities,
  taxes paid directly to the government account (version 0.1.1), trade and
  transport margins netted out of the margin activities (version 0.1.3), the
  territorial correction and inventory run-downs (version 0.1.4);
- SAMs in supply-use layout (version 0.1.7): margin accounts paid by
  commodities, commodities that are imported only, separate stock-change
  accounts, and account labels that are not valid Stata names (such as `s-i`);
- exports at least as large as domestic output, such as re-exports and exports
  from inventories, drawn from composite supply (version 0.1.8);
- fiscal instruments (version 0.3.1, [Section 12](docs/model_spec.md)): VAT
  with input credits by activity, so that exempt activities bear VAT on their
  inputs; revenue-neutral closures in which direct, sales, import or VAT rates
  adjust to hold government savings; and public debt, with interest separated
  from the SAM's transfers, paid on domestic and foreign debt, and deficits
  added to the debt in dynamic runs;
- trade and household extensions (version 0.3.2, [Section 13](docs/model_spec.md)):
  home consumption of own produce at producer prices; export demand that falls
  as world export prices rise; commodities whose output is all exported; and
  margins that differ between domestic sales, imports and exports;
- labour-market regimes (version 0.3.3, [Section 14](docs/model_spec.md)): a
  labour force from the base unemployment rate; a wage curve, on which real
  wages fall as unemployment rises; and a minimum real wage, below which wages
  cannot fall, with the regime (unemployment at the floor, or full employment
  above it) found by the solver;
- health outcomes and demography (version 0.3.4, [Section 15](docs/model_spec.md)):
  working time lost to illness and a death rate that respond to health
  services per head; days worked scale labour input, and in dynamic runs
  deaths change the growth of the population and of labour;
- limits that bind in some scenarios and not in others (version 0.4.4,
  [Section 16](docs/model_spec.md)): import and export quotas and capacity
  limits, whose rents go to a chosen recipient, and closure switches such as
  a peg that holds until borrowing reaches a limit or a deficit ceiling,
  solved as complementarity conditions.
