{smcl}
{* *! version 0.58.0  03dec2026}{...}
{title:Title}

{p2colset 5 22 24 2}{...}
{p2col:{bf:cge_synthetic} {hline 2}}Load or generate a synthetic social accounting matrix{p_end}
{p2colreset}{...}


{title:Syntax}

{p 8 12 2}
{cmd:cge_synthetic} [{cmd:,} {opt clear} {opt nat:ional} {opt ins:titutions} {opt mar:gins} {opt ter:ritorial} {opt mult:iproduct} {opt non:imported} {opt sut}
{opt health} {opt unb:alanced} {opt vat} {opt home} {opt trade} {opt factort:ax} {opt nest:s}]

{pstd}
A SAM of any size (from version 0.58.0)

{p 8 12 2}
{cmd:cge_synthetic}{cmd:,} {opt sect:ors(#)} [{opt house:holds(#)} {opt seed(#)} {opt dens:ity(#)} {opt noise(#)}
{opt clear} {opt sav:ing(filename[, replace])}]


{title:Options}

{phang}
{opt clear} replaces the data in memory.

{phang}
{opt sectors(#)} (from version 0.58.0) generates a SAM of {it:#} sectors, each
an activity and its commodity, from 1 to 2,000, instead of loading a bundled
SAM; see {it:SAMs of any size} below. It is not combined with a layout option.

{phang}
{opt households(#)} sets the number of household groups, from 1 (the default)
to 1,000.

{phang}
{opt seed(#)} sets the seed of the numbers that generate the SAM, from 1 to
2,147,483,646; the default is 12345. A seed gives the same SAM in every
version of Stata on every computer.

{phang}
{opt density(#)} sets the probability that an activity buys a commodity other
than its own as an intermediate input, above 0 and at most 1; the default is
0.5, and {cmd:density(1)} gives activities that buy every commodity.

{phang}
{opt noise(#)} multiplies every cell by exp({it:#} e), with e standard normal,
so that the SAM no longer balances, to test balancing; # is from 0 (the
default) to 1.

{phang}
{opt saving(filename[, replace])} writes the generated SAM to a CSV file,
which {helpb cge_sam} reads with {opt direct}, instead of loading it as data:
for a SAM with more accounts than fit as variables.

{phang}
{opt national} loads the same economy in the layout of many national SAMs:
exports are recorded as sales by activities to the rest of the world, and sales
and direct taxes are paid directly to the government account (13 accounts; the
{cmd:tax_sal} and {cmd:tax_dir} accounts are absent). Map it with
{cmd:saltax(gov)} and {cmd:dirtax(gov)}; it gives the same model as the
standard layout.

{phang}
{opt institutions} loads a 17-account variant with an enterprise ({cmd:ent})
and a non-profit institution ({cmd:npi}). It includes transfers among
institutions, transfers to and from the rest of the world, factor income from
and to abroad, transfers within government, and negative savings. Map it with
{cmd:households(hhd npi)} and {cmd:enterprises(ent)}.

{phang}
{opt margins} loads the standard SAM with 30 of margins netted out of the
service activity: its output is recorded as 120 and its use of its own product
as -10. Map it with {cmd:margins(act_ser)}.

{phang}
{opt territorial} loads a 17-account variant with a territorial correction
({cmd:act_tc}, {cmd:com_tc}): residents' purchases abroad of 4, non-residents'
purchases of 9, and household consumption of the correction of -5. It also has
an inventory run-down of {cmd:com_agr} (-2). Map it with
{cmd:territorial(com_tc act_tc)}.

{phang}
{opt multiproduct} loads the standard SAM with secondary production:
{cmd:act_agr} also produces 10 of {cmd:com_man}.

{phang}
{opt nonimported} loads the standard SAM with {cmd:com_ser}, which pays sales
tax, not imported: its imports move to {cmd:com_man}.

{phang}
{opt sut} loads a 19-account supply-use layout: margin accounts {cmd:trd} and
{cmd:trp} that collect margins from commodities and buy margin services, a
commodity imported only ({cmd:com_fuel}), a stock-change account
({cmd:dstk}), savings-investment labelled {cmd:s-i}, which
{helpb cge_sam} renames {cmd:si}, and exports at least as large as domestic
output: {cmd:com_fuel} re-exports 2 of its imports, and {cmd:com_agr} exports
105 against output of 100, with a fall in its stocks. Map it with
{cmd:commodities(com_agr com_man com_ser com_fuel)}, {cmd:savinv(si)},
{cmd:marginaccounts(trd trp)} and {cmd:stocks(dstk)}.

{phang}
{opt health} loads an 18-account layout with health services ({cmd:act_hlt},
{cmd:com_hlt}, neither imported, exported nor taxed) and a social health
insurance fund ({cmd:shi}) that receives contributions of 6 on labour income, 2
from the government and 1 from abroad, buys 8 of health services and saves 1.
Map it with the four activities and commodities and {cmd:insurance(shi)}.

{phang}
{opt home} loads the standard layout with home consumption: the household
consumes 20 of {cmd:act_agr}'s output at home and buys 20 less of {cmd:com_agr}.

{phang}
{opt trade} loads the standard layout with a cash crop, {cmd:com_cash}, that
{cmd:act_agr} produces and the economy exports entirely, and margin accounts
on {cmd:com_man}'s domestic sales ({cmd:mtrd}), imports ({cmd:mtrm}) and exports
({cmd:mtre}). Map it with the four commodities and {cmd:domesticmargins(mtrd)},
{cmd:importmargins(mtrm)} and {cmd:exportmargins(mtre)}, and calibrate with
{cmd:exportonly(com_cash)}.

{phang}
{opt factortax} (from version 0.5.0) loads the standard layout with a payroll
tax on labour of 4, 3 and 6 paid by the three activities ({cmd:tax_pay}) and a
tax of 7 on capital income ({cmd:tax_fy}); direct taxes are 20 lower, so
government revenue is unchanged. Map it with {cmd:factortax(tax_pay:lab)} and
{cmd:factorincometax(tax_fy)}.

{phang}
{opt nests} (from version 0.5.1) loads a layout with four activities and
commodities, including energy ({cmd:act_ene}, {cmd:com_ene}), two labour
types ({cmd:lab_hi}, {cmd:lab_lo}), capital, and a payroll tax on skilled
labour ({cmd:tax_pay}). It is used to test nests of value added: map it with
{cmd:factortax(tax_pay:lab_hi)} and calibrate with, for example,
{cmd:nests(labour: lab_hi lab_lo, ke: cap com_ene)} (see {helpb cge_calibrate}).

{phang}
{opt vat} loads the standard layout with a VAT account ({cmd:tax_vat}) that
collects 18 from the commodities and passes it to the government, which
returns it to households as transfers. Map it with {cmd:vattax(tax_vat)}.

{phang}
{opt unbalanced} loads the institutions layout made unbalanced, for the
balancing examples and tests of {helpb cge_balance}: every non-zero cell is
changed by up to 6 per cent, by a fixed rule, and rounded to four decimals; the
negative savings of {cmd:npi} and {cmd:gov} keep their signs. Accounts are out
of balance by up to 12.


{title:Description}

{pstd}
{cmd:cge_synthetic} loads the synthetic social accounting matrix (SAM) bundled
with {bf:cge-stata}, checks that it is square and that row and column labels
match, and reports the largest difference between an account's row and column
totals (zero, except in the unbalanced layout).

{pstd}
The SAM is constructed for testing and teaching. It does not describe any
country. It has 15 accounts: three activities ({cmd:act_agr}, {cmd:act_man},
{cmd:act_ser}), three commodities ({cmd:com_agr}, {cmd:com_man},
{cmd:com_ser}), two factors ({cmd:lab}, {cmd:cap}), one household
({cmd:hhd}), government ({cmd:gov}), direct, sales and import-tariff tax
accounts ({cmd:tax_dir}, {cmd:tax_sal}, {cmd:tax_imp}), savings-investment
({cmd:sav}) and the rest of the world ({cmd:row}).

{pstd}
Each cell is a payment from the column account to the row account. The string
variable {cmd:account} holds the row labels; there is one numeric variable per
column account.

{pstd}
{bf:SAMs of any size} (from version 0.58.0). With {opt sectors()},
{cmd:cge_synthetic} generates a balanced SAM, to test models, solvers and SAM
tools at the size of a real SAM, or larger. With {it:n} sectors and {it:h}
households it has 2{it:n} + {it:h} + 9 accounts: activities {cmd:act01},
{cmd:act02}, ..., each making one commodity, {cmd:com01}, {cmd:com02}, ...;
high- and low-skilled labour ({cmd:lab_hi}, {cmd:lab_lo}) and capital
({cmd:cap}); the households ({cmd:hhd}, or {cmd:hhd01}, ...); the government
({cmd:gov}); direct, sales and import tax accounts ({cmd:tax_dir},
{cmd:tax_sal}, {cmd:tax_imp}); savings-investment ({cmd:sav}); and the rest of
the world ({cmd:row}). Every account but the rest of the world spends its
income in fixed shares drawn at random: activities buy intermediate inputs
and pay the factors; commodities are made at home and, most of them,
imported, and pay sales and import taxes; factor income goes to households,
low-skilled labour more to the first and capital and high-skilled labour more
to the last; households pay direct taxes, save, and buy commodities; the
government buys commodities, makes transfers to households and saves. The
rest of the world buys exports, at most half of an activity's output, makes
transfers to households and grants to the government, and saves. The totals
solve the multiplier system of these shares, so the SAM balances. It is
SYNTHETIC and describes no country. A noisy SAM may have commodities whose
totals RAS cannot reach with its zeros; balance it with
{cmd:cge_balance, method(ce)}.


{title:Examples}

{phang2}{cmd:. cge_synthetic, clear}{p_end}

{phang2}{cmd:. list account act_agr act_man act_ser, noobs}{p_end}

{pstd}A SAM of 12 sectors and 3 household groups, mapped, calibrated and solved{p_end}

{phang2}{cmd:. cge_synthetic, clear sectors(12) households(3) seed(5)}{p_end}

{phang2}{cmd:. local acts `r(activities)'}{p_end}

{phang2}{cmd:. local coms `r(commodities)'}{p_end}

{phang2}{cmd:. local hhs `r(households)'}{p_end}

{phang2}{cmd:. cge_sam, labels(account)}{p_end}

{phang2}{cmd:. cge_map, activities(`acts') commodities(`coms') households(`hhs') factors(lab_hi lab_lo cap) government(gov) savinv(sav) row(row) dirtax(tax_dir) saltax(tax_sal) imptax(tax_imp)}{p_end}

{phang2}{cmd:. cge_calibrate, sigmava(0.8) sigmaq(2) sigmat(2)}{p_end}

{phang2}{cmd:. cge_shock tm, value(0)}{p_end}

{phang2}{cmd:. cge_solve, name(notariff)}{p_end}

{pstd}A SAM of 400 sectors written to a file and read directly{p_end}

{phang2}{cmd:. cge_synthetic, sectors(400) households(10) saving(large.csv, replace)}{p_end}

{phang2}{cmd:. cge_sam using large.csv, direct}{p_end}

{pstd}A SAM with noise, balanced by cross entropy{p_end}

{phang2}{cmd:. cge_synthetic, clear sectors(20) noise(0.05)}{p_end}

{phang2}{cmd:. cge_sam, labels(account)}{p_end}

{phang2}{cmd:. cge_balance, method(ce)}{p_end}


{title:Stored results}

{pstd}
{cmd:cge_synthetic} stores the following in {cmd:r()}:

{synoptset 18 tabbed}{...}
{p2col 5 18 22 2: Scalars}{p_end}
{synopt:{cmd:r(N_accounts)}}number of accounts{p_end}
{synopt:{cmd:r(total)}}sum of all cells{p_end}
{synopt:{cmd:r(maxdiff)}}largest absolute row-column imbalance{p_end}
{synopt:{cmd:r(N_nonzero)}}number of non-zero cells (generated SAM){p_end}

{p2col 5 18 22 2: Macros}{p_end}
{synopt:{cmd:r(accounts)}}account labels in SAM order{p_end}
{synopt:{cmd:r(filename)}}path of the bundled SAM file, or the file of {opt saving()}{p_end}
{synopt:{cmd:r(layout)}}{cmd:generated} for a generated SAM{p_end}
{synopt:{cmd:r(activities)}}activities of a generated SAM{p_end}
{synopt:{cmd:r(commodities)}}commodities of a generated SAM{p_end}
{synopt:{cmd:r(factors)}}factors of a generated SAM{p_end}
{synopt:{cmd:r(households)}}households of a generated SAM{p_end}


{title:References}

{phang}
Box, G. E. P. and M. E. Muller (1958). A note on the generation of random
normal deviates. {it:Annals of Mathematical Statistics} 29(2): 610-611.

{phang}
Park, S. K. and K. W. Miller (1988). Random number generators: good ones are
hard to find. {it:Communications of the ACM} 31(10): 1192-1201.


{title:Author}

{pstd}
Mustapha Wasseja Mohammed{p_end}


{title:Also see}

{psee}
Help: {helpb cge}, {helpb cge_sam}, {helpb cge_balance}
{p_end}
