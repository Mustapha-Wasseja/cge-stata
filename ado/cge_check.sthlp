{smcl}
{* *! version 0.59.0  03dec2026}{...}
{title:Title}

{p2colset 5 18 20 2}{...}
{p2col:{bf:cge_check} {hline 2}}Run model validation checks{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 12 2}
{cmd:cge_check} [{cmd:,} {opt sim(name)} {opt hom:ogeneity} {opt pert:urb(#)} {opt seed(#)}
{opt step:s(#)} {opt rev:erse} {opt jac:obian} {opt round:trip}
{opt sym:metry} {opt eps:ilon(#)} {opt solv:ers} {opt unit:s(#)} {opt all}]


{title:Description}

{pstd}
{cmd:cge_check} runs the validation checks of the Reference Manual ({it:Validation checks})
and reports each as {cmd:[ok]} or {cmd:[fail]} with the value tested:

{p 8 12 2}- SAM balance;{p_end}

{p 8 12 2}- benchmark replication: the base solves every equation of the model (user equations, which may act as shocks, are left out from version 0.7.1);{p_end}

{p 8 12 2}- the closure has as many free variables as equations;{p_end}

{p 8 12 2}- for the selected simulation: the solution residual, Walras's law and the GDP identity;{p_end}

{p 8 12 2}- with {opt homogeneity}: doubling every fixed nominal value doubles all prices and nominal values and leaves quantities unchanged;{p_end}

{p 8 12 2}- with {opt perturb()}: the solver returns to the base from perturbed starting values.{p_end}

{pstd}
The homogeneity and perturbed-start checks measure deviations relative to each
value (with a floor of one). {cmd:WALRAS}, which is zero in the base, is measured
relative to the largest SAM entry, as in the Walras's-law check, so the results
do not depend on the units of the SAM. A model with public debt
({helpb cge_calibrate}, {opt debt()}) pays interest fixed in nominal terms, so
it is not homogeneous and fails the homogeneity check by design.

{pstd}
{cmd:cge_check} exits with error 9 if any check fails.


{title:Options}

{phang}
{opt sim(name)} selects the simulation; the default is the last one stored (a
simulation solved again under its own name keeps its place).

{phang}
{opt homogeneity} adds the homogeneity check.

{phang}
{opt perturb(#)} adds the perturbed-start check, with starting values drawn
uniformly within plus or minus {it:#} times the base (for example 0.1).

{phang}
{opt seed(#)} sets the random-number seed for {opt perturb()}; the default is
12345.

{pstd}
From version 0.56.0 (Reference Manual, {it:Checks of a simulation}), four checks of the selected simulation:

{phang}
{opt steps(#)} checks path independence: the simulation's shocks, applied in
{it:#} equal steps from the base, each solution the start of the next, reach
its solution (within 1e-7).

{phang}
{opt reverse} checks reversal: from the simulation's solution, with the shocks
removed, the solver returns to the base (within 1e-7). A model with more than
one equilibrium near the solution can fail it.

{phang}
{opt jacobian} checks the exact Jacobian at the simulation's solution, with
its parameters, against central differences, for the reduced and the full
system (within 1e-6).

{phang}
{opt roundtrip} saves the model to a temporary file and loads it, then checks
that the base and every stored solution are unchanged and that each
simulation, solved again from the base, gives its solution.

{pstd}
From version 0.59.0 (Reference Manual, {it:Symmetry, units and other solvers}), three more:

{phang}
{opt symmetry} solves the model with the simulation's shocks, parameters and
fixed values alike, scaled by {it:t} = {it:e}, -{it:e}, {it:e}/2 and
-{it:e}/2. Where the solution is a smooth function of {it:t}, the even part
x({it:t}) + x(-{it:t}) - 2 x(0) shrinks with the square of {it:t}: the check
reports its order, from the ratio of its values at {it:e} and {it:e}/2, and
fails if the order differs from 2 by more than 0.1. If the even part stays
below 1e-7, the response is linear in {it:t} and the order is not computed.
The odd part x({it:t}) - x(-{it:t}) at {it:e} must be twice that at
{it:e}/2, up to a share of 10{it:e}^2 (at least 1e-6). A kink, a switch of
regime or a jump to another solution near the base fails one of them.

{phang}
{opt epsilon(#)} sets {it:e}, the step of {opt symmetry}; the default is 0.01.

{phang}
{opt solvers} solves the simulation again from the base by other methods:
Newton's method with the dense LU on the reduced system, with the sparse LU
on the full system, and with a Jacobian from central differences, each
without the fallbacks of {helpb cge_solve}, and Powell's hybrid method alone
(up to 500 equations, in models without constraints). Each solution must
agree with the stored one, within 1e-7 for Newton's method and 1e-6 for
Powell's.

{phang}
{opt units(#)} calibrates the model again, quietly, with every value of the
SAM multiplied by {it:#} (for example 1000, a SAM in thousands instead of
millions), and with public debt, given in SAM units, multiplied alike.
Matrices of factor quantities and emissions keep their own units. Every base
value must then be in the same units or {it:#} times larger. The simulation's
shocks are applied to that model as the same changes in the units of each
parameter and fixed variable, and the proportional change of every variable
must be the same (within 1e-7). The model in memory is not changed. The check
is skipped, with a note, for a model with user definitions, constraints or
bounds, whose values may be in levels.

{pstd}
The path, reversal, symmetry, solver and units checks need the closure of the
simulation; with another closure they are skipped, with a note. {opt all}
runs every check: {opt homogeneity}, {opt perturb(0.05)}, {opt steps(4)},
{opt reverse}, {opt jacobian}, {opt symmetry}, {opt solvers},
{opt units(1000)} and {opt roundtrip}.


{title:Examples}

{pstd}Setup: the SYNTHETIC SAM of {helpb cge_synthetic}, mapped and calibrated as in {helpb cge_calibrate}, and tariffs removed{p_end}

{phang2}{cmd:. cge_synthetic, clear}{p_end}

{phang2}{cmd:. cge_sam, labels(account)}{p_end}

{phang2}{cmd:. cge_map, activities(act_agr act_man act_ser) commodities(com_agr com_man com_ser) factors(lab cap) households(hhd)}
{cmd:government(gov) savinv(sav) row(row) dirtax(tax_dir) saltax(tax_sal) imptax(tax_imp)}{p_end}

{phang2}{cmd:. cge_calibrate, sigmava(0.8) sigmaq(2) sigmat(2)}{p_end}

{phang2}{cmd:. cge_shock tm, value(0)}{p_end}

{phang2}{cmd:. cge_solve, name(notariff)}{p_end}

{phang2}{cmd:. cge_check}{p_end}

{phang2}{cmd:. cge_check, sim(notariff) steps(5) reverse jacobian roundtrip}{p_end}

{phang2}{cmd:. cge_check, symmetry epsilon(0.02) solvers units(1000)}{p_end}

{phang2}{cmd:. cge_check, all}{p_end}


{title:Stored results}

{synoptset 16 tabbed}{...}
{p2col 5 16 20 2: Scalars}{p_end}
{synopt:{cmd:r(failures)}}number of failed checks{p_end}


{title:References}

{phang}
Powell, M. J. D. (1970). A hybrid method for nonlinear equations. In
P. Rabinowitz (ed.), {it:Numerical Methods for Nonlinear Algebraic Equations},
87-114. London: Gordon and Breach.


{title:Also see}

{psee}
{helpb cge}, {helpb cge_solve}, {helpb cge_results}
{p_end}
