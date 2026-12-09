module HotHand

using DataFrames
using Distributions
using GLM
using LinearAlgebra
using LogExpFunctions
using Random
using Statistics
using StatsBase
using StatsModels
import ..Basketball: fixed_effects_table

export XFGModelResult,
    FTHotHandResult,
    FGStreakResult,
    OverdispersionResult,
    ZoneHMMResult,
    PlayerCaseResult,
    build_fg_sequences,
    build_ft_sequences,
    miller_sanjurjo_simulation,
    random_streak_probabilities,
    fit_xfg_model!,
    analyze_ft_hothand,
    analyze_fg_streaks,
    analyze_subgroup_hothand,
    analyze_game_overdispersion,
    fit_zone_hmm,
    zone_posterior_trajectory,
    analyze_player_case,
    league_star_comparison,
    fixed_effects_table,
    plot_miller_sanjurjo_bias,
    plot_free_throw_hothand,
    plot_xfg_calibration_and_zones,
    plot_heat_check_vs_hothand,
    plot_shot_type_and_decay,
    plot_game_overdispersion_and_hmm,
    plot_curry_vs_giannis_profile,
    plot_zone_game_timelines

include("sequences.jl")
include("bias.jl")
include("xfg.jl")
include("models.jl")
include("cases.jl")
include("plot_stubs.jl")

end # module HotHand
