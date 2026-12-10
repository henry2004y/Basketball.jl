# Publication-quality CairoMakie / Makie figures for Topic 4: Basketball.Accuracy

using Basketball.Accuracy:
    BetaPrior,
    AccuracyPosterior,
    StreakPosterior,
    StabilizationResult,
    PredictionBenchmarkResult,
    ContextTranslationResult
using LogExpFunctions: logit, logistic

function _accuracy_theme()
    return merge(
        Theme(
            fontsize = 19,
            Axis = (
                titlesize = 19.5,
                subtitlesize = 14.5,
                xlabelsize = 17,
                ylabelsize = 17,
                xticklabelsize = 15.5,
                yticklabelsize = 15.5,
            ),
            Legend = (
                labelsize = 14.5,
                titlesize = 15.5,
                framevisible = true,
                framecolor = (:white, 0.0),
                backgroundcolor = (:white, 0.90),
                padding = (6, 6, 4, 4),
            ),
        ),
        basketball_theme(),
    )
end

"""
    plot_sample_size_and_stabilization(precision_df, stab_curve_df; size=(1200, 520)) -> Figure
"""
function Basketball.Accuracy.plot_sample_size_and_stabilization(
    precision_df::DataFrame,
    stab_curve_df::DataFrame;
    size::Tuple{Int, Int} = (1200, 520),
)
    with_theme(_accuracy_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 34)

        ax1 = Axis(
            fig[1, 1];
            title = "A. Binomial 95% CI Half-Width vs. Sample Size",
            subtitle = "Even 100 shots leave roughly +/- 7% to 10% uncertainty",
            xlabel = "Observed Shots (N)",
            ylabel = "95% Wilson CI Half-Width (+/- %)",
        )
        p_vals = sort(unique(precision_df.target_p))
        cols1 = [PALETTE.cobalt, PALETTE.vermilion, PALETTE.teal, PALETTE.amber]
        for (i, pv) in enumerate(p_vals)
            sub = sort(filter(r -> r.target_p == pv, precision_df), :n_shots)
            xs = Float64.(sub.n_shots)
            ys = 100.0 .* Float64.(sub.wilson_half_width)
            c = cols1[mod1(i, length(cols1))]
            lines!(ax1, xs, ys; color = c, linewidth = 3.0, label = "p = $(round(Int, 100 * pv))%")
            scatter!(ax1, xs, ys; color = c, markersize = 7.5)
        end
        hlines!(ax1, [5.0]; color = PALETTE.slate, linestyle = :dash, linewidth = 1.8, label = "+/- 5% precision")
        hlines!(ax1, [3.0]; color = PALETTE.muted, linestyle = :dot, linewidth = 1.8, label = "+/- 3% precision")
        ylims!(ax1, 0.0, 34.0)
        xlims!(ax1, 0.0, maximum(Float64.(precision_df.n_shots)) + 20.0)
        axislegend(ax1; position = :rt)

        ax2 = Axis(
            fig[1, 2];
            title = "B. Signal Reliability R(N) = N / (N + M0)",
            subtitle = "Pickup shooters separate faster because skill spread is wider",
            xlabel = "Observed Shots (N)",
            ylabel = "Reliability R(N) (%)",
        )
        pops = unique(String.(stab_curve_df.population))
        cols2 = [PALETTE.cobalt, PALETTE.teal, PALETTE.vermilion, PALETTE.amber, PALETTE.mauve]
        for (i, pop) in enumerate(pops)
            sub = sort(filter(r -> r.population == pop, stab_curve_df), :n_shots)
            xs = Float64.(sub.n_shots)
            ys = 100.0 .* Float64.(sub.reliability)
            m0 = round(Int, sub.effective_n[1])
            c = cols2[mod1(i, length(cols2))]
            lines!(ax2, xs, ys; color = c, linewidth = 3.0, label = "$pop (M0=$m0)")
        end
        hlines!(ax2, [50.0, 80.0]; color = PALETTE.slate, linestyle = :dash, linewidth = 1.6)
        text!(ax2, 960.0, 52.0; text = "R = 50% (N_50)", align = (:right, :bottom), fontsize = 13.5, color = PALETTE.slate)
        text!(ax2, 960.0, 82.0; text = "R = 80% (N_80)", align = (:right, :bottom), fontsize = 13.5, color = PALETTE.slate)
        ylims!(ax2, 0.0, 102.0)
        xlims!(ax2, 0.0, maximum(Float64.(stab_curve_df.n_shots)) + 20.0)
        axislegend(ax2; position = :rb)

        return fig
    end
end

"""
    plot_bayesian_shrinkage_examples(lookup_3pt_df, lookup_ft_df; size=(1220, 560)) -> Figure
"""
function Basketball.Accuracy.plot_bayesian_shrinkage_examples(
    lookup_3pt_df::DataFrame,
    lookup_ft_df::DataFrame;
    size::Tuple{Int, Int} = (1220, 560),
)
    with_theme(_accuracy_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 36)

        function _draw_shrinkage_panel!(col_idx, df, title, subtitle, x_label, prior_pct, xlim_tup, leg_pos)
            ax = Axis(
                fig[1, col_idx];
                title = title,
                subtitle = subtitle,
                xlabel = x_label,
            )
            n = nrow(df)
            ys = collect(Float64(n):-1.0:1.0)
            obs = 100.0 .* Float64.(df.obs_pct)
            pm = 100.0 .* Float64.(df.post_mean)
            lo = 100.0 .* Float64.(df.ci95_low)
            hi = 100.0 .* Float64.(df.ci95_high)

            vlines!(ax, [prior_pct]; color = PALETTE.muted, linestyle = :dash, linewidth = 2.0, label = "Prior Mean ($(round(Int, prior_pct))%)")
            for i in 1:n
                lines!(ax, [lo[i], hi[i]], [ys[i], ys[i]]; color = PALETTE.cobalt, linewidth = 3.2)
                lines!(ax, [obs[i], pm[i]], [ys[i], ys[i]]; color = PALETTE.vermilion, linestyle = :dot, linewidth = 2.0)
            end
            scatter!(ax, obs, ys; color = :white, strokecolor = PALETTE.vermilion, strokewidth = 2.4, markersize = 11, label = "Observed k / N")
            scatter!(ax, pm, ys; color = PALETTE.cobalt, markersize = 11, label = "Posterior Mean & 95% CI")
            for i in 1:n
                x_txt = max(hi[i], obs[i]) + 2.2
                text!(
                    ax,
                    x_txt,
                    ys[i];
                    text = "$(round(pm[i]; digits=1))%",
                    align = (:left, :center),
                    fontsize = 13.5,
                    font = :bold,
                    color = PALETTE.slate,
                )
            end
            ax.yticks = (ys, String.(df.label))
            xlims!(ax, xlim_tup[1], xlim_tup[2])
            ylims!(ax, 0.3, n + 0.9)
            axislegend(ax; position = leg_pos)
        end

        _draw_shrinkage_panel!(
            1,
            lookup_3pt_df,
            "A. 3-Point Observations: Raw vs. Shrunk",
            "Pickup / Open-Gym prior (mean 35%, M0 = 15)",
            "3-Point Accuracy (%)",
            35.0,
            (10.0, 86.0),
            :rb,
        )
        _draw_shrinkage_panel!(
            2,
            lookup_ft_df,
            "B. Free-Throw Observations: Raw vs. Shrunk",
            "Pickup / Amateur FT prior (mean 68%, M0 = 10)",
            "Free-Throw Accuracy (%)",
            68.0,
            (32.0, 114.0),
            :lt,
        )

        return fig
    end
end

"""
    plot_streak_forward_curves(surface_df; size=(1200, 530)) -> Figure
"""
function Basketball.Accuracy.plot_streak_forward_curves(
    surface_df::DataFrame;
    size::Tuple{Int, Int} = (1200, 530),
)
    with_theme(_accuracy_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 34)

        # Panel A: FT 10-streak
        ax1 = Axis(
            fig[1, 1];
            title = "A. Prob. of 10-Make FT Streak in N Shots",
            subtitle = "An 80% FT shooter clears 10-in-a-row 72% of the time in 50 shots",
            xlabel = "True Free-Throw Accuracy p (%)",
            ylabel = "Probability P(L_N >= 10) (%)",
        )
        ft_sub = filter(r -> r.streak_k == 10 && r.true_p >= 0.55, surface_df)
        n_ft = sort(unique(ft_sub.n_shots))
        cols = [PALETTE.muted, PALETTE.cobalt, PALETTE.teal, PALETTE.amber, PALETTE.vermilion, PALETTE.mauve]
        for (i, nv) in enumerate(n_ft)
            s = sort(filter(r -> r.n_shots == nv, ft_sub), :true_p)
            xs = 100.0 .* Float64.(s.true_p)
            ys = 100.0 .* Float64.(s.prob_ge_k)
            c = cols[mod1(i, length(cols))]
            lines!(ax1, xs, ys; color = c, linewidth = 3.0, label = "N = $nv shots")
        end
        hlines!(ax1, [50.0]; color = PALETTE.slate, linestyle = :dash, linewidth = 1.6)
        xlims!(ax1, 55.0, 96.0)
        ylims!(ax1, 0.0, 103.0)
        axislegend(ax1; position = :lt)

        # Panel B: 3PT 5-streak
        ax2 = Axis(
            fig[1, 2];
            title = "B. Prob. of 5-Make 3PT Streak in N Shots",
            subtitle = "In a 200-shot session, even a 35% shooter hits 5-in-a-row ~50% of the time",
            xlabel = "True 3-Point Accuracy p (%)",
            ylabel = "Probability P(L_N >= 5) (%)",
        )
        tp_sub = filter(r -> r.streak_k == 5 && r.true_p <= 0.65, surface_df)
        n_tp = sort(unique(tp_sub.n_shots))
        for (i, nv) in enumerate(n_tp)
            s = sort(filter(r -> r.n_shots == nv, tp_sub), :true_p)
            xs = 100.0 .* Float64.(s.true_p)
            ys = 100.0 .* Float64.(s.prob_ge_k)
            c = cols[mod1(i, length(cols))]
            lines!(ax2, xs, ys; color = c, linewidth = 3.0, label = "N = $nv shots")
        end
        hlines!(ax2, [50.0]; color = PALETTE.slate, linestyle = :dash, linewidth = 1.6)
        xlims!(ax2, 20.0, 66.0)
        ylims!(ax2, 0.0, 103.0)
        axislegend(ax2; position = :lt)

        return fig
    end
end

"""
    plot_streak_bayesian_inversion(ft_posts, tp_posts, stopping_posts; size=(1240, 560)) -> Figure
"""
function Basketball.Accuracy.plot_streak_bayesian_inversion(
    ft_posts::AbstractVector{StreakPosterior},
    tp_posts::AbstractVector{StreakPosterior},
    stopping_posts::AbstractVector{StreakPosterior};
    size::Tuple{Int, Int} = (1240, 560),
)
    with_theme(_accuracy_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 34)

        cols = [PALETTE.vermilion, PALETTE.cobalt, PALETTE.teal, PALETTE.amber, PALETTE.mauve]

        ax1 = Axis(
            fig[1, 1];
            title = "A. FT 10-Streak Posterior vs. Hidden Window N",
            subtitle = "Same 10-streak shifts posterior mean downward as session length N grows",
            xlabel = "True Free-Throw Accuracy p (%)",
            ylabel = "Posterior Density",
        )
        max_d1 = 0.0
        for (i, sp) in enumerate(ft_posts)
            xs = 100.0 .* sp.grid_p
            ys = sp.grid_density ./ 100.0
            max_d1 = max(max_d1, maximum(ys))
            c = cols[mod1(i, length(cols))]
            lbl = "$(sp.label) (mean $(round(100*sp.post_mean; digits=1))%)"
            lines!(ax1, xs, ys; color = c, linewidth = 2.8, label = lbl)
        end
        for sp in stopping_posts
            sp.streak_k == 10 || continue
            xs = 100.0 .* sp.grid_p
            ys = sp.grid_density ./ 100.0
            max_d1 = max(max_d1, maximum(ys))
            lines!(ax1, xs, ys; color = PALETTE.slate, linestyle = :dash, linewidth = 2.6, label = "$(sp.label) ($(round(100*sp.post_mean; digits=1))%)")
        end
        xlims!(ax1, 45.0, 99.0)
        ylims!(ax1, 0.0, max_d1 * 1.25)
        axislegend(ax1; position = :lt)

        ax2 = Axis(
            fig[1, 2];
            title = "B. 3PT 5-Streak Posterior vs. Hidden Window N",
            subtitle = "Seeing a 5-streak in 200 shots barely moves true accuracy above ~42%",
            xlabel = "True 3-Point Accuracy p (%)",
            ylabel = "Posterior Density",
        )
        max_d2 = 0.0
        for (i, sp) in enumerate(tp_posts)
            xs = 100.0 .* sp.grid_p
            ys = sp.grid_density ./ 100.0
            max_d2 = max(max_d2, maximum(ys))
            c = cols[mod1(i, length(cols))]
            lbl = "$(sp.label) (mean $(round(100*sp.post_mean; digits=1))%)"
            lines!(ax2, xs, ys; color = c, linewidth = 2.8, label = lbl)
        end
        for sp in stopping_posts
            sp.streak_k == 5 || continue
            xs = 100.0 .* sp.grid_p
            ys = sp.grid_density ./ 100.0
            max_d2 = max(max_d2, maximum(ys))
            lines!(ax2, xs, ys; color = PALETTE.slate, linestyle = :dash, linewidth = 2.6, label = "$(sp.label) ($(round(100*sp.post_mean; digits=1))%)")
        end
        xlims!(ax2, 15.0, 92.0)
        ylims!(ax2, 0.0, max_d2 * 1.25)
        axislegend(ax2; position = :rt)

        return fig
    end
end

"""
    plot_streak_sensitivity_analysis(sens_3pt_df, sens_ft_df; size=(1220, 530)) -> Figure
"""
function Basketball.Accuracy.plot_streak_sensitivity_analysis(
    sens_3pt_df::DataFrame,
    sens_ft_df::DataFrame;
    size::Tuple{Int, Int} = (1220, 530),
)
    with_theme(_accuracy_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 36)

        function _draw_sens!(col_idx, df, title, subtitle, xlab, xlim_tup)
            ax = Axis(
                fig[1, col_idx];
                title = title,
                subtitle = subtitle,
                xlabel = xlab,
            )
            n = nrow(df)
            ys = collect(Float64(n):-1.0:1.0)
            pm = 100.0 .* Float64.(df.post_mean)
            lo = 100.0 .* Float64.(df.ci95_low)
            hi = 100.0 .* Float64.(df.ci95_high)
            lbls = [
                df.regime[i] == "i.i.d. Baseline" ? "i.i.d. Baseline" : "$(df.regime[i])\n($(df.param_name[i]))"
                for i in 1:n
            ]
            cols = [
                df.regime[i] == "i.i.d. Baseline" ? PALETTE.slate :
                (df.regime[i] == "Session Overdispersion" ? PALETTE.cobalt : PALETTE.vermilion)
                for i in 1:n
            ]
            vlines!(ax, [pm[1]]; color = PALETTE.slate, linestyle = :dash, linewidth = 1.8)
            for i in 1:n
                lines!(ax, [lo[i], hi[i]], [ys[i], ys[i]]; color = cols[i], linewidth = 3.2)
                scatter!(ax, [pm[i]], [ys[i]]; color = cols[i], markersize = 11.5)
                dstr = i == 1 ? "$(round(pm[i]; digits=1))%" :
                    "$(round(pm[i]; digits=1))% ($(round(df.delta_post_mean_pp[i]; digits=1))%)"
                text!(
                    ax,
                    hi[i] + 1.0,
                    ys[i];
                    text = dstr,
                    align = (:left, :center),
                    fontsize = 13.0,
                    color = PALETTE.slate,
                )
            end
            ax.yticks = (ys, lbls)
            xlims!(ax, xlim_tup[1], xlim_tup[2])
            ylims!(ax, 0.3, n + 0.7)
        end

        _draw_sens!(
            1,
            sens_3pt_df,
            "A. 3PT 5-Streak Sensitivity (N = 100)",
            "Session volatility & hot-hand clusters lower implied baseline p",
            "Posterior Mean & 95% CI (%)",
            (15.0, 92.0),
        )
        _draw_sens!(
            2,
            sens_ft_df,
            "B. FT 10-Streak Sensitivity (N = 50)",
            "Volatility lowers posterior p because hot days generate streaks",
            "Posterior Mean & 95% CI (%)",
            (40.0, 122.0),
        )

        return fig
    end
end

"""
    plot_nba_stabilization_and_streaks(stab_results, emp_streak_3pt_df, emp_streak_ft_df;
                                       size=(1220, 540)) -> Figure
"""
function Basketball.Accuracy.plot_nba_stabilization_and_streaks(
    stab_results::AbstractVector{StabilizationResult},
    emp_streak_3pt_df::DataFrame,
    emp_streak_ft_df::DataFrame;
    size::Tuple{Int, Int} = (1220, 540),
)
    with_theme(_accuracy_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 36)

        sorted_stab = sort(collect(stab_results), by = r -> r.n_50)
        n_st = length(sorted_stab)
        ys = collect(1.0:Float64(n_st))
        n50 = [r.n_50 for r in sorted_stab]
        n80 = [r.n_80 for r in sorted_stab]
        lbls = [r.shot_type for r in sorted_stab]

        ax1 = Axis(
            fig[1, 1];
            title = "A. NBA 2024–25 Stabilization Thresholds",
            subtitle = "Attempts needed for 50% (N_50) and 80% (N_80) skill reliability",
            xlabel = "Required Attempts (Shots)",
        )
        barplot!(ax1, ys .- 0.16, n50; direction = :x, width = 0.30, color = PALETTE.cobalt, label = "N_50 (50% signal)")
        barplot!(ax1, ys .+ 0.16, n80; direction = :x, width = 0.30, color = PALETTE.amber, label = "N_80 (80% signal)")
        ax1.yticks = (ys, lbls)
        xmax1 = isempty(n80) ? 1000.0 : maximum(n80) * 1.28
        xlims!(ax1, 0.0, xmax1)
        for i in 1:n_st
            text!(ax1, n50[i] + 0.015 * xmax1, ys[i] - 0.16; text = "$(round(Int, n50[i]))", align = (:left, :center), fontsize = 12.5, color = PALETTE.cobalt, font = :bold)
            text!(ax1, n80[i] + 0.015 * xmax1, ys[i] + 0.16; text = "$(round(Int, n80[i]))", align = (:left, :center), fontsize = 12.5, color = PALETTE.slate, font = :bold)
        end
        axislegend(ax1; position = :rb)

        ax2 = Axis(
            fig[1, 2];
            title = "B. Observed NBA Streaks vs. Theory",
            subtitle = "Leave-block-out player % vs. block streak rate (95% Wilson CI)",
            xlabel = "Leave-Block-Out Player Accuracy (%)",
            ylabel = "Blocks With Streak (%)",
        )

        if nrow(emp_streak_3pt_df) > 0
            x3 = 100.0 .* Float64.(emp_streak_3pt_df.mean_p_lbo)
            y3 = 100.0 .* Float64.(emp_streak_3pt_df.observed_streak_rate)
            lo3 = y3 .- 100.0 .* Float64.(emp_streak_3pt_df.ci95_low)
            hi3 = 100.0 .* Float64.(emp_streak_3pt_df.ci95_high) .- y3
            t3 = 100.0 .* Float64.(emp_streak_3pt_df.theory_iid_rate)
            lines!(ax2, x3, t3; color = PALETTE.cobalt, linestyle = :dash, linewidth = 2.4, label = "Theory i.i.d. (3PT 5/100)")
            errorbars!(ax2, x3, y3, lo3, hi3; color = PALETTE.cobalt, linewidth = 2.0, whiskerwidth = 8)
            scatter!(ax2, x3, y3; color = PALETTE.cobalt, markersize = 10, label = "NBA 3PT (5+ in 100)")
        end

        if nrow(emp_streak_ft_df) > 0
            xf = 100.0 .* Float64.(emp_streak_ft_df.mean_p_lbo)
            yf = 100.0 .* Float64.(emp_streak_ft_df.observed_streak_rate)
            lof = yf .- 100.0 .* Float64.(emp_streak_ft_df.ci95_low)
            hif = 100.0 .* Float64.(emp_streak_ft_df.ci95_high) .- yf
            tf = 100.0 .* Float64.(emp_streak_ft_df.theory_iid_rate)
            tod = 100.0 .* Float64.(emp_streak_ft_df.theory_od_rate)
            lines!(ax2, xf, tf; color = PALETTE.vermilion, linestyle = :dash, linewidth = 2.4, label = "Theory i.i.d. (FT 10/50)")
            lines!(ax2, xf, tod; color = PALETTE.teal, linestyle = :dot, linewidth = 2.6, label = "Theory sigma=0.23 (FT 10/50)")
            errorbars!(ax2, xf, yf, lof, hif; color = PALETTE.vermilion, linewidth = 2.0, whiskerwidth = 8)
            scatter!(ax2, xf, yf; color = PALETTE.vermilion, marker = :diamond, markersize = 10.5, label = "NBA FT (10+ in 50)")
        end

        xlims!(ax2, 24.0, 96.0)
        ylims!(ax2, 0.0, 105.0)
        axislegend(ax2; position = :lt)

        return fig
    end
end

"""
    plot_nba_prediction_benchmark(bench_3pt, bench_ft; size=(1220, 540)) -> Figure
"""
function Basketball.Accuracy.plot_nba_prediction_benchmark(
    bench_3pt::PredictionBenchmarkResult,
    bench_ft::PredictionBenchmarkResult;
    size::Tuple{Int, Int} = (1220, 540),
)
    with_theme(_accuracy_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 34)

        m3 = bench_3pt.early_season_metrics
        ax1 = Axis(
            fig[1, 1];
            title = "A. Out-of-Sample Rest-of-Season 3PT% Error",
            subtitle = "Early-season shrinkage dramatically beats Raw MLE on small samples",
            xlabel = "Early-Season Observation Window (3PA)",
            ylabel = "Weighted Prediction RMSE (%)",
        )
        est_styles = [
            ("Raw MLE", PALETTE.vermilion, :dash),
            ("Empirical Bayes", PALETTE.cobalt, :solid),
            ("Multi-Signal EB", PALETTE.teal, :solid),
        ]
        ymax1 = 0.0
        for (ename, col, ls) in est_styles
            sub = sort(filter(r -> r.estimator == ename, m3), :n_obs)
            isempty(sub) && continue
            xs = Float64.(sub.n_obs)
            ys = 100.0 .* Float64.(sub.rmse_weighted)
            ymax1 = max(ymax1, maximum(ys))
            lines!(ax1, xs, ys; color = col, linestyle = ls, linewidth = 3.0, label = ename)
            scatter!(ax1, xs, ys; color = col, markersize = 8.5)
        end
        ylims!(ax1, 2.0, max(6.0, ymax1 * 1.15))
        axislegend(ax1; position = :rt)

        # Panel B: Regression to the mean in mid-window player examples
        ex = bench_3pt.player_examples
        ax2 = Axis(
            fig[1, 2];
            title = "B. Regression to the Mean & EB Shrinkage",
            subtitle = nrow(ex) > 0 ? "First $(ex.n_obs[1]) 3PA vs. Rest-of-Season 3PT%" : "Multi-Season Validation",
            xlabel = "Observed Early 3PT% (%)",
            ylabel = "Rest-of-Season 3PT% (%)",
        )
        if nrow(ex) > 0
            x_raw = 100.0 .* Float64.(ex.obs_pct)
            y_rem = 100.0 .* Float64.(ex.rem_pct)
            y_eb = 100.0 .* Float64.(ex.eb_pred)
            lo_b = max(10.0, min(minimum(x_raw), minimum(y_rem)) - 3.0)
            hi_b = min(65.0, max(maximum(x_raw), maximum(y_rem)) + 3.0)
            lines!(ax2, [lo_b, hi_b], [lo_b, hi_b]; color = PALETTE.vermilion, linestyle = :dash, linewidth = 2.2, label = "Naive y = x (No Shrinkage)")
            scatter!(ax2, x_raw, y_rem; color = (PALETTE.muted, 0.55), markersize = 8.0, label = "Individual NBA Players")
            ord = sortperm(x_raw)
            lines!(ax2, x_raw[ord], y_eb[ord]; color = PALETTE.cobalt, linewidth = 3.2, label = "Empirical Bayes Shrinkage")
            xlims!(ax2, lo_b, hi_b)
            ylims!(ax2, lo_b, hi_b)
            axislegend(ax2; position = :lt)
        end

        return fig
    end
end

"""
    plot_context_and_scouting_protocols(ctx_res, proto_df; size=(1220, 540)) -> Figure
"""
function Basketball.Accuracy.plot_context_and_scouting_protocols(
    ctx_res::ContextTranslationResult,
    proto_df::DataFrame;
    size::Tuple{Int, Int} = (1220, 540),
)
    with_theme(_accuracy_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 34)

        tr = ctx_res.practice_translation
        ax1 = Axis(
            fig[1, 1];
            title = "A. Practice-to-Game 3PT% Translation",
            subtitle = "Defense & fatigue discount uncontested gym shooting on the logit scale",
            xlabel = "Uncontested Practice 3PT% (%)",
            ylabel = "Expected Game 3PT% (%)",
        )
        xp = 100.0 .* Float64.(tr.practice_3pt_pct)
        yp_pick = 100.0 .* Float64.(tr.pickup_game_3pt_pct)
        yp_comp = 100.0 .* Float64.(tr.competitive_game_3pt_pct)
        lines!(ax1, xp, xp; color = PALETTE.muted, linestyle = :dot, linewidth = 2.0, label = "1:1 Reference (No Discount)")
        lines!(ax1, xp, yp_pick; color = PALETTE.teal, linewidth = 3.2, label = "Pickup Game (-0.40 logit)")
        scatter!(ax1, xp, yp_pick; color = PALETTE.teal, markersize = 7.5)
        lines!(ax1, xp, yp_comp; color = PALETTE.cobalt, linewidth = 3.2, label = "Competitive / NBA (-0.78 logit)")
        scatter!(ax1, xp, yp_comp; color = PALETTE.cobalt, markersize = 7.5)

        # Annotate empirical NBA Catch-and-Shoot vs Pullup benchmarks
        ctx = ctx_res.context_summary
        js_row = filter(r -> r.context == "Corner 3 (Catch / Jump Shot)", ctx)
        pu_row = filter(r -> r.context == "3PT Pullup / Stepback", ctx)
        if nrow(js_row) > 0
            hlines!(ax1, [100.0 * js_row.fg_pct[1]]; color = PALETTE.amber, linestyle = :dash, linewidth = 1.6)
            text!(ax1, 74.5, 100.0 * js_row.fg_pct[1] + 0.8; text = "NBA Corner Jump 3 ($(round(100*js_row.fg_pct[1]; digits=1))%)", align = (:right, :bottom), fontsize = 12.5, color = PALETTE.slate)
        end
        if nrow(pu_row) > 0
            hlines!(ax1, [100.0 * pu_row.fg_pct[1]]; color = PALETTE.vermilion, linestyle = :dash, linewidth = 1.6)
            text!(ax1, 74.5, 100.0 * pu_row.fg_pct[1] - 0.8; text = "NBA Pullup 3 ($(round(100*pu_row.fg_pct[1]; digits=1))%)", align = (:right, :top), fontsize = 12.5, color = PALETTE.slate)
        end

        xlims!(ax1, 34.0, 76.0)
        ylims!(ax1, 18.0, 78.0)
        axislegend(ax1; position = :lt)

        ax2 = Axis(
            fig[1, 2];
            title = "B. Information Efficiency of 1-Hour Protocols",
            subtitle = "Estimation RMSE across 100-shot scouting rules (k = 5 streak)",
            xlabel = "True Shooter 3PT Accuracy (%)",
            ylabel = "Posterior Mean RMSE (%)",
        )
        proto_styles = [
            ("Full Counts (makes / N)", PALETTE.teal, :solid),
            ("Waiting Time (T_k <= N)", PALETTE.cobalt, :solid),
            ("Binary Streak (L_N >= k)", PALETTE.vermilion, :dash),
        ]
        ymax2 = 0.0
        for (pname, col, ls) in proto_styles
            sub = sort(filter(r -> r.protocol == pname, proto_df), :true_p)
            isempty(sub) && continue
            xs = 100.0 .* Float64.(sub.true_p)
            ys = 100.0 .* Float64.(sub.rmse)
            ymax2 = max(ymax2, maximum(ys))
            lines!(ax2, xs, ys; color = col, linestyle = ls, linewidth = 3.2, label = pname)
            scatter!(ax2, xs, ys; color = col, markersize = 8.5)
        end
        ylims!(ax2, 0.0, max(18.0, ymax2 * 1.18))
        axislegend(ax2; position = :lt)

        return fig
    end
end
