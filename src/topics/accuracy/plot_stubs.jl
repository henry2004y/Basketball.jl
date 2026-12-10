# Makie plotting stub definitions for Basketball.Accuracy (implemented in ext/accuracy_plots.jl)

function _require_makie_acc(fname::Symbol)
    throw(
        ErrorException(
            "$fname requires Makie / CairoMakie. Load it first via `using CairoMakie` (or `using Makie`).",
        ),
    )
end

"""
    plot_sample_size_and_stabilization(precision_df, stab_curve_df; size=(1180, 520)) -> Figure

Two-panel precision & reliability chart: (A) binomial 95% confidence half-width as a
function of sample size `N`, and (B) reliability `R(N) = N / (N + M_0)` comparing NBA vs.
Varsity vs. Pickup/Amateur shooter populations.
"""
plot_sample_size_and_stabilization(args...; kwargs...) =
    _require_makie_acc(:plot_sample_size_and_stabilization)

"""
    plot_bayesian_shrinkage_examples(lookup_3pt_df, lookup_ft_df; size=(1180, 540)) -> Figure

Two-panel Empirical Bayes shrinkage dumbbell chart showing observed sample percentage vs.
posterior mean and 95% credible intervals across realistic pickup and 1-hour practice scenarios.
"""
plot_bayesian_shrinkage_examples(args...; kwargs...) =
    _require_makie_acc(:plot_bayesian_shrinkage_examples)

"""
    plot_streak_forward_curves(surface_df; size=(1180, 520)) -> Figure

Two-panel forward probability chart: (A) `P(L_N >= 10 | p)` for free-throw streaks across
session volume `N`, and (B) `P(L_N >= 5 | p)` for 3-point streaks alongside expected
waiting shots `E[T_k | p]`.
"""
plot_streak_forward_curves(args...; kwargs...) =
    _require_makie_acc(:plot_streak_forward_curves)

"""
    plot_streak_bayesian_inversion(ft_posts, tp_posts, stopping_posts; size=(1180, 560)) -> Figure

Multi-panel Bayesian inverse problem visualization showing how posterior distributions over
true accuracy `p` shift with the hidden observation denominator `N` (for FT 10-streak and
3PT 5-streak) and stopping-rule vs. search-window bias.
"""
plot_streak_bayesian_inversion(args...; kwargs...) =
    _require_makie_acc(:plot_streak_bayesian_inversion)

"""
    plot_streak_sensitivity_analysis(sens_3pt_df, sens_ft_df; size=(1180, 520)) -> Figure

Two-panel sensitivity forest plot linking to Topic 3: posterior mean and 95% credible
interval shifts under session-to-session overdispersion (`sigma_logit`) and within-session
Markov hot-hand (`delta_logit`) for 3PT 5-streaks and FT 10-streaks.
"""
plot_streak_sensitivity_analysis(args...; kwargs...) =
    _require_makie_acc(:plot_streak_sensitivity_analysis)

"""
    plot_nba_stabilization_and_streaks(stab_results, emp_streak_3pt_df, emp_streak_ft_df;
                                       size=(1180, 540)) -> Figure

Two-panel 2024–25 NBA empirical validation: (A) `N_50` and `N_80` stabilization thresholds
across 6 NBA shot types, and (B) empirical block-level streak frequencies vs. exact
theoretical curves across leave-block-out accuracy bins.
"""
plot_nba_stabilization_and_streaks(args...; kwargs...) =
    _require_makie_acc(:plot_nba_stabilization_and_streaks)

"""
    plot_nba_prediction_benchmark(bench_3pt, bench_ft; size=(1180, 540)) -> Figure

Two-panel out-of-sample NBA prediction benchmark: (A) rest-of-season weighted & talent RMSE
across early-season windows (`Raw MLE` vs. `Empirical Bayes` vs. `Multi-Signal EB`), and
(B) multi-season (`t -> t+1`) comparison and early 50-shot shrinkage scatter.
"""
plot_nba_prediction_benchmark(args...; kwargs...) =
    _require_makie_acc(:plot_nba_prediction_benchmark)

"""
    plot_context_and_scouting_protocols(ctx_res, proto_df; size=(1180, 540)) -> Figure

Two-panel translation & scouting chart: (A) pre-shot NBA conversion gradient plus calibrated
practice-to-game translation curves, and (B) estimation RMSE across 1-hour scouting
protocols (`Full Counts`, `Waiting Time`, `Binary Streak`).
"""
plot_context_and_scouting_protocols(args...; kwargs...) =
    _require_makie_acc(:plot_context_and_scouting_protocols)
