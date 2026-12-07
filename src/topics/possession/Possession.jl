module Possession

using DataFrames
using Distributions
using GLM
using LinearAlgebra
using MixedModels
using Statistics
using StatsBase
using StatsModels
import ..Basketball: fixed_effects_table

export PossessionModelResult,
    ascii_fold,
    build_player_possession_panel,
    build_team_possession_panel,
    build_playoff_paired_panel,
    era_possession_trends,
    style_bin_summary,
    quadrant_summary,
    champion_profiles,
    playoff_dropoff_by_tier,
    hub_vs_heliocentric_summary,
    extract_case_studies,
    fit_offense_lmm,
    fit_four_factors_suite,
    fit_playoff_dropoff_lmm,
    fit_within_player_lmm,
    compare_possession_models,
    fixed_effects_table,
    marginal_top_curve,
    plot_era_possession_trends,
    plot_dominance_vs_offense,
    plot_style_quadrant,
    plot_hub_vs_heliocentric,
    plot_four_factors_forest,
    plot_playoff_translation,
    plot_within_star_trajectories,
    plot_concentration_vs_winning

include("panel.jl")
include("diagnostics.jl")
include("models.jl")
include("plot_stubs.jl")

end # module Possession
