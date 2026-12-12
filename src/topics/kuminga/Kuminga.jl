module Kuminga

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

const KUMINGA_PLAYER_ID = "1630228"

export KUMINGA_PLAYER_ID,
    build_kuminga_stint_splits,
    build_playtype_evolution,
    build_kuminga_shot_gravity_profile,
    build_team_ecosystem_comparison,
    build_wowy_lineup_audit,
    fit_role_efficiency_models,
    fit_kuminga_game_decomposition,
    analyze_league_team_changers,
    build_salary_modeling_panel,
    fit_salary_valuation_models,
    find_salary_comparables,
    evaluate_kuminga_valuations,
    plot_kuminga_career_trajectory,
    plot_kuminga_role_playtypes,
    plot_kuminga_ecosystem_wowy,
    plot_team_changers_benchmark,
    plot_salary_market_curve,
    plot_kuminga_valuation_comps

include("career.jl")
include("context.jl")
include("valuation.jl")
include("plot_stubs.jl")

end # module Kuminga
