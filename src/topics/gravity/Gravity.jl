module Gravity

using Basketball
using DataFrames
using Distributions
using GLM
using LinearAlgebra
using MixedModels
using Random
using Statistics
using StatsBase
using StatsModels

export CoverageGameParams,
    build_player_gravity_panel,
    fit_gravity_imputation_model,
    enrich_imputed_gravity!,
    build_playoff_gravity_shift,
    build_lineup_gravity_panel,
    build_duo_splits,
    build_star_game_panel,
    fit_shot_quality_pressure_models,
    fit_lineup_gravity_models,
    fit_game_strategy_models,
    evaluate_coverage_ppp,
    solve_optimal_coverage,
    compute_coverage_phase_diagram,
    compute_fatigue_ceiling_curve,
    simulate_coverage_winprob,
    plot_gravity_quadrant,
    plot_playoff_gravity_shift,
    plot_shot_quality_pressure,
    plot_lineup_gravity_paradox,
    plot_game_solo_vs_pass,
    plot_coverage_phase_diagram,
    plot_winprob_variance_mc

include("panel.jl")
include("models.jl")
include("game_theory.jl")
include("plot_stubs.jl")

end # module Gravity
