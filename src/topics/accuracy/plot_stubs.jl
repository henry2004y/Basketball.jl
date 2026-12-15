# Makie plotting stub definitions for Basketball.Accuracy (implemented in ext/accuracy_plots.jl)

function _require_makie_acc(fname::Symbol)
    throw(
        ErrorException(
            "$fname requires Makie / CairoMakie. Load it first via `using CairoMakie` (or `using Makie`).",
        ),
    )
end

"""
    plot_sample_size_and_stabilization(precision_df, stab_curve_df; size=(1240, 540)) -> Figure

Two-panel precision & reliability chart: (A) binomial 95% confidence half-width as a
function of sample size `N` with annotated benchmark points, and (B) reliability
`R(N) = N / (N + M_0)` across shooter populations with different true skill spreads.
"""
plot_sample_size_and_stabilization(args...; kwargs...) =
    _require_makie_acc(:plot_sample_size_and_stabilization)

"""
    plot_bayesian_shrinkage_examples(lookup_3pt_df, lookup_ft_df; size=(1260, 560)) -> Figure

Two-panel Empirical Bayes shrinkage dumbbell chart showing observed sample percentage vs.
posterior mean, 80% / 95% credible intervals, and shrinkage weight across count scenarios.
"""
plot_bayesian_shrinkage_examples(args...; kwargs...) =
    _require_makie_acc(:plot_bayesian_shrinkage_examples)

"""
    plot_streak_forward_curves(surface_df; size=(1260, 880)) -> Figure

Four-panel forward streak chart: (A–B) `P(L_N >= k | p)` for FT 10-streaks and 3PT
5-streaks across shot windows `N`, and (C–D) expected waiting shots `E[T_k | p]` on a log
scale.
"""
plot_streak_forward_curves(args...; kwargs...) =
    _require_makie_acc(:plot_streak_forward_curves)

"""
    plot_streak_bayesian_inversion(ft_posts, tp_posts, stopping_posts; size=(1260, 920)) -> Figure

Four-panel Bayesian inverse problem visualization: (A–B) posterior densities over true
accuracy `p` across observation windows `N` and stopping-rule `T_k = 50`, and (C–D)
posterior mean with 80% and 95% credible intervals.
"""
plot_streak_bayesian_inversion(args...; kwargs...) =
    _require_makie_acc(:plot_streak_bayesian_inversion)

"""
    plot_streak_sensitivity_analysis(sens_3pt_df, sens_ft_df; size=(1260, 860)) -> Figure

Four-panel sensitivity chart linking to Topic 3: (A–B) forward streak probability at
reference true accuracy `p`, and (C–D) posterior mean and 95% credible interval shifts
under overdispersion (`sigma_logit`) and Markov hot-hand (`delta_logit`).
"""
plot_streak_sensitivity_analysis(args...; kwargs...) =
    _require_makie_acc(:plot_streak_sensitivity_analysis)

"""
    plot_nba_stabilization_and_streaks(stab_results, emp_streak_3pt_df, emp_streak_ft_df;
                                       size=(1240, 560)) -> Figure

Two-panel 2024–25 NBA empirical validation: (A) `N_50` and `N_80` stabilization thresholds
across 6 NBA shot types, and (B) empirical block-level streak frequencies (with block
counts and 95% Wilson CIs) vs. exact theoretical curves.
"""
plot_nba_stabilization_and_streaks(args...; kwargs...) =
    _require_makie_acc(:plot_nba_stabilization_and_streaks)

"""
    plot_nba_prediction_benchmark(bench_3pt, bench_ft; size=(1260, 900)) -> Figure

Four-panel out-of-sample NBA prediction benchmark: (A) rest-of-season 3PT% weighted RMSE,
(B) regression-to-mean shrinkage scatter after 100 3PA, (C) multi-season (`t -> t+1`) 3PT%
weighted and true-talent RMSE (or early-season talent RMSE fallback), and (D) rest-of-season
free-throw weighted and true-talent RMSE.
"""
plot_nba_prediction_benchmark(args...; kwargs...) =
    _require_makie_acc(:plot_nba_prediction_benchmark)

"""
    plot_context_and_scouting_protocols(ctx_res, proto_df; size=(1260, 900)) -> Figure

Four-panel NBA shot-context & observation-protocol chart: (A) pre-shot NBA conversion
gradient with 95% Wilson CIs, (B) player-level FT% vs. 3PT% cross-skill correlation,
(C) estimation RMSE across 100-shot observation rules, and (D) relative statistical
information efficiency (%).
"""
plot_context_and_scouting_protocols(args...; kwargs...) =
    _require_makie_acc(:plot_context_and_scouting_protocols)
