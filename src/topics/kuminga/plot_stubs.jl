# Plot function stubs implemented in ext/kuminga_plots.jl when Makie is loaded.

"""
    plot_kuminga_career_trajectory(stints; kwargs...)

Plot Kuminga's 8-stint career arc (`2021–22 GSW -> ATL -> 2026–27 MIN`):
Panel A shows Usage%, True Shooting%, and 3P% across stints;
Panel B shows On-Court ORtg, DRtg, and NetRtg vs. Team Baseline NetRtg.
"""
function plot_kuminga_career_trajectory end

"""
    plot_kuminga_role_playtypes(playtypes, shot_grav; kwargs...)

Plot Kuminga's tactical role shift across teams:
Panel A compares Synergy Self-Creation vs. Off-Ball / Play-Finishing possession shares and PPP;
Panel B compares Catch-and-Shoot vs. Pull-Up shot diet alongside 2026–27 NBA×AWS Shot Quality
(Actual vs. Expected 3PT & 2PT) and Perimeter Gravity scores.
"""
function plot_kuminga_role_playtypes end

"""
    plot_kuminga_ecosystem_wowy(wowy, game_decomp; kwargs...)

Plot the "Trifoliate North / Orange South" ecosystem vs. player breakdown:
Panel A displays Kuminga's 2-man pairing Net Ratings across GSW, ATL, and MIN;
Panel B displays the Oaxaca–Blinder decomposition of his Plus-Minus jump from `2025–26 GSW`
to `2026–27 MIN` into Team Ecosystem, Role Compression, Scoring Efficiency, and Fit Residual.
"""
function plot_kuminga_ecosystem_wowy end

"""
    plot_team_changers_benchmark(changers; kwargs...)

Benchmark Kuminga's `GSW -> MIN` transition against all NBA rotation team-changers (`2022–2027`):
Panel A plots `ΔUSG%` vs. `ΔNetRtg`; Panel B plots `ΔNetRtg` vs. Team-Adjusted `ΔRelNetRtg`.
"""
function plot_team_changers_benchmark end

"""
    plot_salary_market_curve(models; kwargs...)

Plot the 2026–27 NBA Veteran Fair Market Salary model:
Panel A compares Actual Salary vs. Model-Predicted Fair Market Value (`\$M`) with the 45° parity line,
highlighting Jonathan Kuminga (`\$6.06M`) and Timberwolves rotation peers;
Panel B displays standardized Ridge feature weights and 5-fold cross-validation accuracy.
"""
function plot_salary_market_curve end

"""
    plot_kuminga_valuation_comps(valuations, comps; kwargs...)

Plot Kuminga's Fair Market Salary triangulation:
Panel A displays the 4-scenario valuation ladder with 80% prediction intervals vs. his
`\$6.06M` MIN contract, `\$24.30M` declined ATL option, and `\$30.00M` GSW extension anchor;
Panel B shows the 12 nearest-neighbor veteran wing comparables' 2026–27 salaries and IQR band.
"""
function plot_kuminga_valuation_comps end
