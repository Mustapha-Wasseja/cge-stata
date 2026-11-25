{smcl}
{* *! version 0.56.0  25nov2026}{...}
{title:Title}

{p2colset 5 18 20 2}{...}
{p2col:{bf:cge_check} {hline 2}}Run model validation checks{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 12 2}
{cmd:cge_check} [{cmd:,} {opt sim(name)} {opt hom:ogeneity} {opt pert:urb(#)} {opt seed(#)}
{opt step:s(#)} {opt rev:erse} {opt jac:obian} {opt round:trip} {opt all}]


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
do not depend on the units of the SAM.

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
The path and reversal checks need the closure of the simulation; with another
closure they are skipped, with a note. {opt all} runs every check:
{opt homogeneity}, {opt perturb(0.05)}, {opt steps(4)}, {opt reverse},
{opt jacobian} and {opt roundtrip}.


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

{phang2}{cmd:. cge_check, all}{p_end}


{title:Stored results}

{synoptset 16 tabbed}{...}
{p2col 5 16 20 2: Scalars}{p_end}
{synopt:{cmd:r(failures)}}number of failed checks{p_end}


{title:Also see}

{psee}
{helpb cge}, {helpb cge_solve}, {helpb cge_results}
{p_end}
