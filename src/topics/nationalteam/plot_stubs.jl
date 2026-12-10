# Plot function stubs implemented in ext/nationalteam_plots.jl when Makie is loaded.

"""
    plot_selection_rank_distribution(sel_panel; kwargs...)

Plot the CBA within-position rank distributions (`rank_vorp`, `rank_eff`) of selected
Chinese National Team players across `Guard`, `Forward`, and `Center`, comparing
`Major` tournaments against `Qualifier` windows.
"""
function plot_selection_rank_distribution end

"""
    plot_selection_probability_curves(sel_res; kwargs...)

Plot logistic model predicted national-team selection probabilities across CBA `VORP_dom`
z-scores, stratified by powerhouse vs. non-powerhouse clubs and prior national-team tenure.
"""
function plot_selection_probability_curves end

"""
    plot_selection_bias_forest(sel_res; kwargs...)

Plot standardized log-odds / odds ratios with 95% confidence intervals from the full
selection model (`M2`), contrasting CBA performance against club, tenure, age, and import crowding.
"""
function plot_selection_bias_forest end

"""
    plot_snubs_and_reaches_quadrant(sel_panel; kwargs...)

Plot a 3-panel (`Guard`, `Forward`, `Center`) scatter of CBA cumulative value (`vorp_dom`)
versus Empirical Bayes Per-40 efficiency (`pos_z_eff`), highlighting Selected players,
Available Snubs, Injured/Unavailable stars, and Low-Rank Selections with labeled names.
"""
function plot_snubs_and_reaches_quadrant end

"""
    plot_cba_fiba_translation(trans_res; kwargs...)

Plot game-level CBA EFF/40 versus FIBA EFF/40 across opponent strength tiers
(`Tier 1: World / Oceania`, `Tier 2: Asia Contender`, `Tier 3: Qualifier Lower`)
with fitted mixed-effects translation slopes.
"""
function plot_cba_fiba_translation end

"""
    plot_skill_translation_heatmap(trans_res; kwargs...)

Plot a two-panel summary of skill-by-skill CBA->FIBA translation correlation (`r`) and
relative change (`delta_pct`) across High-Intensity (`Tier 1+2`), World (`Tier 1`),
and Qualifier (`Tier 3`) FIBA games.
"""
function plot_skill_translation_heatmap end

"""
    plot_counterfactual_roster_gap(cf_df; kwargs...)

Plot the counterfactual comparison between the actual selected CBA roster and the
model-optimal available CBA roster in predicted Tier-1 FIBA EFF/40 across competitions.
"""
function plot_counterfactual_roster_gap end

"""
    plot_coach_era_timeline(audit_res, fiba_games_df; kwargs...)

Plot the 2019–2026 chronological timeline across four head-coaching regimes showing China's
win rate, average opponent FIBA rank, median selected CBA rank, and roster age.
"""
function plot_coach_era_timeline end
