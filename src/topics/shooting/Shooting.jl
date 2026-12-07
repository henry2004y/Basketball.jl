module Shooting

using DataFrames
using Distributions
using GLM
using LinearAlgebra
using LogExpFunctions
using MixedModels
using Statistics
using StatsBase
using StatsModels
import ..Basketball: fixed_effects_table

export ShootingModelResult,
    metric_columns,
    metric_label,
    prepare_shooting_panel,
    naive_career_curve,
    survivorship_strata,
    paired_career_change,
    era_summary,
    dispersion_check,
    fit_null_glmm,
    fit_experience_glmm,
    fit_random_slope_glmm,
    fit_age_experience_glmm,
    fit_position_glmm,
    fit_volume_glmm,
    fit_three_par_glmm,
    compare_models,
    fixed_effects_table,
    random_effects_summary,
    marginal_trajectory,
    position_trajectories,
    experience_gain_table,
    player_improvement_blups,
    top_improvers,
    plot_survivorship_illusion,
    plot_aging_curve,
    plot_improvement_heterogeneity,
    plot_player_trajectories,
    plot_position_comparison,
    plot_era_drift

include("panel.jl")
include("diagnostics.jl")
include("models.jl")
include("effects.jl")
include("plot_stubs.jl")

end # module Shooting
