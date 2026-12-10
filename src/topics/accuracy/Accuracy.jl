module Accuracy

using DataFrames
using Distributions
using GLM
using LinearAlgebra
using LogExpFunctions
using Random
using Statistics
using StatsBase
using StatsModels

export BetaPrior,
    AccuracyPosterior,
    StreakPosterior,
    StabilizationResult,
    PredictionBenchmarkResult,
    ContextTranslationResult,
    preset_prior,
    fit_beta_binomial_prior,
    infer_true_accuracy,
    posterior_predictive_prob,
    sample_size_precision_table,
    stabilization_curve,
    posterior_lookup_table,
    prob_longest_run_ge,
    prob_first_run_at,
    expected_shots_to_streak,
    prob_longest_run_ge_overdispersed,
    prob_longest_run_ge_markov,
    infer_accuracy_from_streak,
    streak_probability_surface,
    streak_sensitivity_analysis,
    compare_observation_protocols,
    empirical_stabilization_analysis,
    early_season_prediction_benchmark,
    empirical_nba_streak_validation,
    analyze_context_translation,
    plot_sample_size_and_stabilization,
    plot_bayesian_shrinkage_examples,
    plot_streak_forward_curves,
    plot_streak_bayesian_inversion,
    plot_streak_sensitivity_analysis,
    plot_nba_stabilization_and_streaks,
    plot_nba_prediction_benchmark,
    plot_context_and_scouting_protocols

include("bayesian.jl")
include("streaks.jl")
include("prediction.jl")
include("plot_stubs.jl")

end # module Accuracy
