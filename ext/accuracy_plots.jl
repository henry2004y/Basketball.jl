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
            fontsize = 18,
            Axis = (
                titlesize = 18.5,
                subtitlesize = 13.5,
                xlabelsize = 15.5,
                ylabelsize = 15.5,
                xticklabelsize = 14.0,
                yticklabelsize = 14.0,
            ),
            Legend = (
                labelsize = 13.5,
                titlesize = 14.5,
                framevisible = true,
                framecolor = (:white, 0.0),
                backgroundcolor = (:white, 0.90),
                padding = (6, 6, 4, 4),
            ),
        ),
        basketball_theme(),
    )
end

function _fmt_comma_int(n::Real)::String
    s = string(round(Int, Float64(n)))
    parts = String[]
    while length(s) > 3
        pushfirst!(parts, s[(end - 2):end])
        s = s[1:(end - 3)]
    end
    pushfirst!(parts, s)
    return join(parts, ",")
end

function _clean_sensitivity_label(regime::AbstractString, param_name::AbstractString)::String
    regime == "i.i.d. Baseline" && return "i.i.d. Baseline"
    reg_clean = replace(regime, "Session Overdispersion" => "State Overdispersion")
    p_clean = replace(param_name, "sigma_logit" => "sigma", "delta_logit" => "delta")
    return "$(reg_clean)\n($(p_clean))"
end

"""
    plot_sample_size_and_stabilization(precision_df, stab_curve_df; size=(1240, 540)) -> Figure
"""
function Basketball.Accuracy.plot_sample_size_and_stabilization(
    precision_df::DataFrame,
    stab_curve_df::DataFrame;
    size::Tuple{Int, Int} = (1240, 540),
)
    with_theme(_accuracy_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 36)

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

        # Direct benchmark annotations replacing former Table 1
        for (pv, nv, dx, dy, col) in (
            (0.35, 20, 12.0, 1.2, PALETTE.cobalt),
            (0.35, 100, 12.0, 1.5, PALETTE.cobalt),
            (0.35, 400, 0.0, 1.8, PALETTE.cobalt),
        )
            hit = filter(r -> isapprox(r.target_p, pv; atol = 1e-6) && r.n_shots == nv, precision_df)
            if nrow(hit) > 0
                hw = 100.0 * Float64(hit.wilson_half_width[1])
                text!(
                    ax1,
                    Float64(nv) + dx,
                    hw + dy;
                    text = "N=$(nv): +/-$(round(hw; digits=1))%",
                    align = (:left, :center),
                    fontsize = 12.5,
                    font = :bold,
                    color = col,
                )
            end
        end

        max_n1 = maximum(Float64.(precision_df.n_shots))
        ylims!(ax1, 0.0, 34.0)
        xlims!(ax1, 0.0, max_n1 + 30.0)
        axislegend(ax1; position = :rt)

        ax2 = Axis(
            fig[1, 2];
            title = "B. Signal Reliability R(N) = N / (N + M0)",
            subtitle = "Wider true skill spread yields faster signal stabilization",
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
            sd_pct = round(100.0 * Float64(sub.prior_sd[1]); digits = 1)
            c = cols2[mod1(i, length(cols2))]
            lines!(ax2, xs, ys; color = c, linewidth = 3.0, label = "$pop (SD=$(sd_pct)%, M0=$m0)")
        end
        max_n2 = maximum(Float64.(stab_curve_df.n_shots))
        hlines!(ax2, [50.0, 80.0]; color = PALETTE.slate, linestyle = :dash, linewidth = 1.6)
        text!(ax2, 0.96 * max_n2, 52.0; text = "R = 50% (N_50)", align = (:right, :bottom), fontsize = 13.0, color = PALETTE.slate)
        text!(ax2, 0.96 * max_n2, 82.0; text = "R = 80% (N_80)", align = (:right, :bottom), fontsize = 13.0, color = PALETTE.slate)
        ylims!(ax2, 0.0, 102.0)
        xlims!(ax2, 0.0, max_n2 + 20.0)
        axislegend(ax2; position = :rb)

        return fig
    end
end

"""
    plot_bayesian_shrinkage_examples(lookup_3pt_df, lookup_ft_df; size=(1260, 560)) -> Figure
"""
function Basketball.Accuracy.plot_bayesian_shrinkage_examples(
    lookup_3pt_df::DataFrame,
    lookup_ft_df::DataFrame;
    size::Tuple{Int, Int} = (1260, 560),
)
    with_theme(_accuracy_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 36)

        function _draw_shrinkage_panel!(col_idx, df, title, subtitle, x_label, prior_pct, xlim_tup, x_ticks, leg_pos)
            ax = Axis(
                fig[1, col_idx];
                title = title,
                subtitle = subtitle,
                xlabel = x_label,
                xticks = x_ticks,
            )
            n = nrow(df)
            ys = collect(Float64(n):-1.0:1.0)
            obs = 100.0 .* Float64.(df.obs_pct)
            pm = 100.0 .* Float64.(df.post_mean)
            lo = 100.0 .* Float64.(df.ci95_low)
            hi = 100.0 .* Float64.(df.ci95_high)
            has_ci80 = (:ci80_low in propertynames(df)) && (:ci80_high in propertynames(df))
            has_w = :shrinkage_weight in propertynames(df)

            vlines!(ax, [prior_pct]; color = PALETTE.muted, linestyle = :dash, linewidth = 2.0, label = "Prior Mean ($(round(Int, prior_pct))%)")
            for i in 1:n
                lines!(ax, [lo[i], hi[i]], [ys[i], ys[i]]; color = (PALETTE.cobalt, 0.45), linewidth = 2.6)
                if has_ci80
                    lo80 = 100.0 * Float64(df.ci80_low[i])
                    hi80 = 100.0 * Float64(df.ci80_high[i])
                    lines!(ax, [lo80, hi80], [ys[i], ys[i]]; color = PALETTE.cobalt, linewidth = 5.4)
                end
                lines!(ax, [obs[i], pm[i]], [ys[i], ys[i]]; color = PALETTE.vermilion, linestyle = :dot, linewidth = 2.2)
            end
            scatter!(ax, obs, ys; color = :white, strokecolor = PALETTE.vermilion, strokewidth = 2.4, markersize = 11, label = "Observed k / N")
            scatter!(ax, pm, ys; color = PALETTE.cobalt, markersize = 11.5, label = "Post. Mean (80% & 95% CI)")
            for i in 1:n
                x_txt = max(hi[i], obs[i]) + 1.8
                lbl_txt = has_w ?
                    "$(round(pm[i]; digits=1))% (w=$(round(Int, 100 * Float64(df.shrinkage_weight[i])))%)" :
                    "$(round(pm[i]; digits=1))%"
                text!(
                    ax,
                    x_txt,
                    ys[i];
                    text = lbl_txt,
                    align = (:left, :center),
                    fontsize = 12.5,
                    font = :bold,
                    color = PALETTE.slate,
                )
            end
            ax.yticks = (ys, String.(df.label))
            xlims!(ax, xlim_tup[1], xlim_tup[2])
            ylims!(ax, 0.3, n + 1.0)
            axislegend(ax; position = leg_pos)
        end

        _draw_shrinkage_panel!(
            1,
            lookup_3pt_df,
            "A. 3-Point Counts: Raw vs. Shrunk",
            "Wide-spread 3PT prior (mean 35%, SD 12%, M0 = 15)",
            "3-Point Accuracy (%)",
            35.0,
            (10.0, 94.0),
            collect(15.0:15.0:75.0),
            :rb,
        )
        _draw_shrinkage_panel!(
            2,
            lookup_ft_df,
            "B. Free-Throw Counts: Raw vs. Shrunk",
            "Wide-spread FT prior (mean 68%, SD 14%, M0 = 10)",
            "Free-Throw Accuracy (%)",
            68.0,
            (36.0, 123.0),
            collect(40.0:15.0:100.0),
            :lt,
        )

        return fig
    end
end

"""
    plot_streak_forward_curves(surface_df; size=(1260, 880)) -> Figure
"""
function Basketball.Accuracy.plot_streak_forward_curves(
    surface_df::DataFrame;
    size::Tuple{Int, Int} = (1260, 880),
)
    with_theme(_accuracy_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 34)
        rowgap!(fig.layout, 28)

        cols = [PALETTE.muted, PALETTE.cobalt, PALETTE.teal, PALETTE.amber, PALETTE.vermilion, PALETTE.mauve]

        # Panel A: FT 10-streak forward probability
        ax1 = Axis(
            fig[1, 1];
            title = "A. Prob. of 10-Make FT Streak in N Shots",
            subtitle = "At 80% FT accuracy, 50 shots clear a 10-streak 72% of the time",
            xlabel = "True Free-Throw Accuracy p (%)",
            ylabel = "Probability P(L_N >= 10) (%)",
        )
        ft_sub = filter(r -> r.streak_k == 10 && r.true_p >= 0.55, surface_df)
        n_ft = sort(unique(ft_sub.n_shots))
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

        # Panel B: 3PT 5-streak forward probability
        ax2 = Axis(
            fig[1, 2];
            title = "B. Prob. of 5-Make 3PT Streak in N Shots",
            subtitle = "At 35% 3PT accuracy, 200 shots still give ~50% odds of a 5-streak",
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
        xlims!(ax2, 24.0, 66.0)
        ylims!(ax2, 0.0, 103.0)
        axislegend(ax2; position = :lt)

        # Helper to extract unique waiting times per true_p
        function _unique_wait(sub_df::DataFrame)
            u = combine(groupby(sub_df, :true_p), :expected_waiting_shots => first => :et)
            sort!(u, :true_p)
            return filter(r -> isfinite(r.et) && r.et < 1e7, u)
        end

        # Panel C: Expected waiting shots for FT 10-streak
        ft_wait_all = _unique_wait(filter(r -> r.streak_k == 10 && 0.64 <= r.true_p <= 0.91, surface_df))
        if nrow(ft_wait_all) < 2
            ft_wait_all = _unique_wait(filter(r -> r.streak_k == 10 && r.true_p >= 0.50, surface_df))
        end
        ax3 = Axis(
            fig[2, 1];
            title = "C. Expected Shots to First FT 10-Streak E[T_10 | p]",
            subtitle = "Right-skewed tail makes mean E[T_10] higher than the 50%-chance N",
            xlabel = "True Free-Throw Accuracy p (%)",
            ylabel = "Expected Waiting Shots (log scale)",
            yscale = log10,
            yticks = ([10, 20, 50, 100, 250, 500, 1000, 2500], ["10", "20", "50", "100", "250", "500", "1,000", "2,500"]),
        )
        if nrow(ft_wait_all) > 0
            x3 = 100.0 .* Float64.(ft_wait_all.true_p)
            y3 = Float64.(ft_wait_all.et)
            lines!(ax3, x3, y3; color = PALETTE.cobalt, linewidth = 3.2)
            scatter!(ax3, x3, y3; color = PALETTE.cobalt, markersize = 9.5)
            for i in eachindex(x3)
                txt = y3[i] >= 100.0 ? _fmt_comma_int(y3[i]) : string(round(y3[i]; digits = 1))
                text!(
                    ax3,
                    x3[i] + 0.5,
                    y3[i] * 1.12;
                    text = txt,
                    align = (:left, :bottom),
                    fontsize = 12.5,
                    font = :bold,
                    color = PALETTE.slate,
                )
            end
            xlims!(ax3, minimum(x3) - 2.0, maximum(x3) + 4.5)
            ylims!(ax3, max(8.0, minimum(y3) * 0.65), maximum(y3) * 1.75)
        end

        # Panel D: Expected waiting shots for 3PT 5-streak
        tp_wait_all = _unique_wait(filter(r -> r.streak_k == 5 && 0.29 <= r.true_p <= 0.61, surface_df))
        if nrow(tp_wait_all) < 2
            tp_wait_all = _unique_wait(filter(r -> r.streak_k == 5 && r.true_p <= 0.70, surface_df))
        end
        ax4 = Axis(
            fig[2, 2];
            title = "D. Expected Shots to First 3PT 5-Streak E[T_5 | p]",
            subtitle = "From 35% to 55% true accuracy, E[T_5] drops from 291 to 42 shots",
            xlabel = "True 3-Point Accuracy p (%)",
            ylabel = "Expected Waiting Shots (log scale)",
            yscale = log10,
            yticks = ([10, 25, 50, 100, 250, 500, 1000], ["10", "25", "50", "100", "250", "500", "1,000"]),
        )
        if nrow(tp_wait_all) > 0
            x4 = 100.0 .* Float64.(tp_wait_all.true_p)
            y4 = Float64.(tp_wait_all.et)
            lines!(ax4, x4, y4; color = PALETTE.vermilion, linewidth = 3.2)
            scatter!(ax4, x4, y4; color = PALETTE.vermilion, markersize = 9.5)
            for i in eachindex(x4)
                txt = y4[i] >= 100.0 ? _fmt_comma_int(y4[i]) : string(round(y4[i]; digits = 1))
                text!(
                    ax4,
                    x4[i] + 0.5,
                    y4[i] * 1.12;
                    text = txt,
                    align = (:left, :bottom),
                    fontsize = 12.5,
                    font = :bold,
                    color = PALETTE.slate,
                )
            end
            xlims!(ax4, minimum(x4) - 2.0, maximum(x4) + 4.5)
            ylims!(ax4, max(8.0, minimum(y4) * 0.65), maximum(y4) * 1.75)
        end

        return fig
    end
end

"""
    plot_streak_bayesian_inversion(ft_posts, tp_posts, stopping_posts; size=(1260, 920)) -> Figure
"""
function Basketball.Accuracy.plot_streak_bayesian_inversion(
    ft_posts::AbstractVector{StreakPosterior},
    tp_posts::AbstractVector{StreakPosterior},
    stopping_posts::AbstractVector{StreakPosterior};
    size::Tuple{Int, Int} = (1260, 920),
)
    with_theme(_accuracy_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 36)
        rowgap!(fig.layout, 28)

        cols = [PALETTE.vermilion, PALETTE.cobalt, PALETTE.teal, PALETTE.amber, PALETTE.mauve]

        ax1 = Axis(
            fig[1, 1];
            title = "A. FT 10-Streak Posterior Density vs. Window N",
            subtitle = "Larger denominator N shifts implied accuracy downward",
            xlabel = "True Free-Throw Accuracy p (%)",
            ylabel = "Posterior Density",
            xticks = collect(50.0:10.0:100.0),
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
        xlims!(ax1, 45.0, 100.0)
        ylims!(ax1, 0.0, max_d1 * 1.28)
        axislegend(ax1; position = :lt)

        ax2 = Axis(
            fig[1, 2];
            title = "B. 3PT 5-Streak Posterior Density vs. Window N",
            subtitle = "Observing a 5-streak in 200 shots centers near 43%",
            xlabel = "True 3-Point Accuracy p (%)",
            ylabel = "Posterior Density",
            xticks = collect(20.0:15.0:80.0),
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
        xlims!(ax2, 15.0, 90.0)
        ylims!(ax2, 0.0, max_d2 * 1.28)
        axislegend(ax2; position = :rt)

        function _draw_interval_panel!(row_idx, col_idx, posts, title, subtitle, xlab, xlim_tup, x_ticks)
            ax = Axis(
                fig[row_idx, col_idx];
                title = title,
                subtitle = subtitle,
                xlabel = xlab,
                xticks = x_ticks,
            )
            n = length(posts)
            ys = collect(Float64(n):-1.0:1.0)
            lbls = String[]
            for (i, sp) in enumerate(posts)
                pm = 100.0 * sp.post_mean
                lo95 = 100.0 * sp.ci95_low
                hi95 = 100.0 * sp.ci95_high
                lo80 = 100.0 * sp.ci80_low
                hi80 = 100.0 * sp.ci80_high
                c = sp.mode === :isolated ? PALETTE.vermilion : (sp.mode === :exact_first_hit ? PALETTE.slate : PALETTE.cobalt)
                lines!(ax, [lo95, hi95], [ys[i], ys[i]]; color = (c, 0.45), linewidth = 2.6)
                lines!(ax, [lo80, hi80], [ys[i], ys[i]]; color = c, linewidth = 5.4)
                scatter!(ax, [pm], [ys[i]]; color = c, markersize = 11.0)
                push!(lbls, sp.label)
                text!(
                    ax,
                    hi95 + 1.4,
                    ys[i];
                    text = "$(round(pm; digits=1))% [$(round(Int, lo95))–$(round(Int, hi95))%]",
                    align = (:left, :center),
                    fontsize = 12.0,
                    font = :bold,
                    color = PALETTE.slate,
                )
            end
            ax.yticks = (ys, lbls)
            xlims!(ax, xlim_tup[1], xlim_tup[2])
            ylims!(ax, 0.3, n + 0.7)
        end

        ft_all = vcat(collect(ft_posts), [s for s in stopping_posts if s.streak_k == 10])
        tp_all = vcat(collect(tp_posts), [s for s in stopping_posts if s.streak_k == 5])

        _draw_interval_panel!(
            2,
            1,
            ft_all,
            "C. FT 10-Streak Posterior Mean & 80% / 95% CIs",
            "Filled dot: mean; thick bar: 80% CI; thin bar: 95% CI",
            "Implied Free-Throw Accuracy (%)",
            (48.0, 121.0),
            collect(50.0:10.0:100.0),
        )
        _draw_interval_panel!(
            2,
            2,
            tp_all,
            "D. 3PT 5-Streak Posterior Mean & 80% / 95% CIs",
            "Stopping-rule censoring T_5 = 50 lowers posterior mean further",
            "Implied 3-Point Accuracy (%)",
            (18.0, 96.0),
            collect(20.0:15.0:80.0),
        )

        return fig
    end
end

"""
    plot_streak_sensitivity_analysis(sens_3pt_df, sens_ft_df; size=(1260, 860)) -> Figure
"""
function Basketball.Accuracy.plot_streak_sensitivity_analysis(
    sens_3pt_df::DataFrame,
    sens_ft_df::DataFrame;
    size::Tuple{Int, Int} = (1260, 860),
)
    with_theme(_accuracy_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 36)
        rowgap!(fig.layout, 28)

        function _draw_fwd_bar!(col_idx, df, title, subtitle, xlab)
            ax = Axis(
                fig[1, col_idx];
                title = title,
                subtitle = subtitle,
                xlabel = xlab,
                xticks = collect(0.0:20.0:100.0),
            )
            n = nrow(df)
            ys = collect(Float64(n):-1.0:1.0)
            probs = 100.0 .* Float64.(df.forward_prob_at_ref)
            lbls = [_clean_sensitivity_label(df.regime[i], df.param_name[i]) for i in 1:n]
            cols = [
                df.regime[i] == "i.i.d. Baseline" ? PALETTE.slate :
                (df.regime[i] == "Session Overdispersion" ? PALETTE.cobalt : PALETTE.vermilion)
                for i in 1:n
            ]
            barplot!(ax, ys, probs; direction = :x, width = 0.56, color = cols)
            vlines!(ax, [probs[1]]; color = PALETTE.slate, linestyle = :dash, linewidth = 1.8)
            for i in 1:n
                text!(
                    ax,
                    probs[i] + 1.8,
                    ys[i];
                    text = "$(round(probs[i]; digits=1))%",
                    align = (:left, :center),
                    fontsize = 13.0,
                    font = :bold,
                    color = PALETTE.slate,
                )
            end
            ax.yticks = (ys, lbls)
            xlims!(ax, 0.0, 115.0)
            ylims!(ax, 0.3, n + 0.7)
        end

        function _draw_sens_forest!(col_idx, df, title, subtitle, xlab, xlim_tup, x_ticks)
            ax = Axis(
                fig[2, col_idx];
                title = title,
                subtitle = subtitle,
                xlabel = xlab,
                xticks = x_ticks,
            )
            n = nrow(df)
            ys = collect(Float64(n):-1.0:1.0)
            pm = 100.0 .* Float64.(df.post_mean)
            lo = 100.0 .* Float64.(df.ci95_low)
            hi = 100.0 .* Float64.(df.ci95_high)
            lbls = [_clean_sensitivity_label(df.regime[i], df.param_name[i]) for i in 1:n]
            cols = [
                df.regime[i] == "i.i.d. Baseline" ? PALETTE.slate :
                (df.regime[i] == "Session Overdispersion" ? PALETTE.cobalt : PALETTE.vermilion)
                for i in 1:n
            ]
            vlines!(ax, [pm[1]]; color = PALETTE.slate, linestyle = :dash, linewidth = 1.8)
            for i in 1:n
                lines!(ax, [lo[i], hi[i]], [ys[i], ys[i]]; color = cols[i], linewidth = 3.2)
                scatter!(ax, [pm[i]], [ys[i]]; color = cols[i], markersize = 11.5)
                dval = round(Float64(df.delta_post_mean_pp[i]); digits = 2)
                dstr = i == 1 ? "$(round(pm[i]; digits=1))% (base)" :
                    "$(round(pm[i]; digits=1))% ($(dval > 0 ? "+" : "")$(dval)%)"
                text!(
                    ax,
                    hi[i] + 1.2,
                    ys[i];
                    text = dstr,
                    align = (:left, :center),
                    fontsize = 12.5,
                    font = :bold,
                    color = PALETTE.slate,
                )
            end
            ax.yticks = (ys, lbls)
            xlims!(ax, xlim_tup[1], xlim_tup[2])
            ylims!(ax, 0.3, n + 0.7)
        end

        ref3 = round(Int, 100 * Float64(sens_3pt_df.ref_p[1]))
        reff = round(Int, 100 * Float64(sens_ft_df.ref_p[1]))

        _draw_fwd_bar!(
            1,
            sens_3pt_df,
            "A. 3PT 5-Streak Prob. at p = $(ref3)% (N = 100)",
            "Positive variance & hot-hand clustering raise streak odds",
            "Forward Probability P(L_100 >= 5 | p = $(ref3)%) (%)",
        )
        _draw_fwd_bar!(
            2,
            sens_ft_df,
            "B. FT 10-Streak Prob. at p = $(reff)% (N = 50)",
            "Overdispersion & hot-hand effects inflate 10-streak incidence",
            "Forward Probability P(L_50 >= 10 | p = $(reff)%) (%)",
        )
        _draw_sens_forest!(
            1,
            sens_3pt_df,
            "C. 3PT 5-Streak Posterior Shift (N = 100)",
            "Implied baseline accuracy shifts downward relative to i.i.d.",
            "Posterior Mean & 95% CI (%)",
            (18.0, 96.0),
            collect(20.0:15.0:80.0),
        )
        _draw_sens_forest!(
            2,
            sens_ft_df,
            "D. FT 10-Streak Posterior Shift (N = 50)",
            "Hot-streak clustering implies lower long-run baseline FT%",
            "Posterior Mean & 95% CI (%)",
            (48.0, 123.0),
            collect(50.0:10.0:100.0),
        )

        return fig
    end
end

"""
    plot_nba_stabilization_and_streaks(stab_results, emp_streak_3pt_df, emp_streak_ft_df;
                                       size=(1240, 560)) -> Figure
"""
function Basketball.Accuracy.plot_nba_stabilization_and_streaks(
    stab_results::AbstractVector{StabilizationResult},
    emp_streak_3pt_df::DataFrame,
    emp_streak_ft_df::DataFrame;
    size::Tuple{Int, Int} = (1240, 560),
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
            text!(ax1, n50[i] + 0.015 * xmax1, ys[i] - 0.16; text = _fmt_comma_int(n50[i]), align = (:left, :center), fontsize = 12.5, color = PALETTE.cobalt, font = :bold)
            text!(ax1, n80[i] + 0.015 * xmax1, ys[i] + 0.16; text = _fmt_comma_int(n80[i]), align = (:left, :center), fontsize = 12.5, color = PALETTE.slate, font = :bold)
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
            for i in eachindex(x3)
                nb = Int(emp_streak_3pt_df.n_blocks[i])
                text!(ax2, x3[i], max(y3[i] - lo3[i] - 3.5, 2.0); text = "n=$nb", align = (:center, :top), fontsize = 11.0, color = PALETTE.cobalt)
            end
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
            for i in eachindex(xf)
                nb = Int(emp_streak_ft_df.n_blocks[i])
                text!(ax2, xf[i], min(yf[i] + hif[i] + 2.5, 102.0); text = "n=$nb", align = (:center, :bottom), fontsize = 11.0, color = PALETTE.vermilion)
            end
        end

        xlims!(ax2, 24.0, 96.0)
        ylims!(ax2, -2.0, 108.0)
        axislegend(ax2; position = :lt)

        return fig
    end
end

"""
    plot_nba_prediction_benchmark(bench_3pt, bench_ft; size=(1260, 900)) -> Figure
"""
function Basketball.Accuracy.plot_nba_prediction_benchmark(
    bench_3pt::PredictionBenchmarkResult,
    bench_ft::PredictionBenchmarkResult;
    size::Tuple{Int, Int} = (1260, 900),
)
    with_theme(_accuracy_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 36)
        rowgap!(fig.layout, 28)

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
            if ename in ("Raw MLE", "Empirical Bayes")
                for idx in unique([1, cld(length(xs), 2), length(xs)])
                    dy = ename == "Raw MLE" ? 0.35 : -0.45
                    va = ename == "Raw MLE" ? :bottom : :top
                    text!(ax1, xs[idx], ys[idx] + dy; text = "$(round(ys[idx]; digits=2))%", align = (:center, va), fontsize = 11.5, font = :bold, color = col)
                end
            end
        end
        ylims!(ax1, 2.2, max(6.0, ymax1 * 1.16))
        axislegend(ax1; position = :rt)

        # Panel B: Regression to the mean scatter
        ex = bench_3pt.player_examples
        ax2 = Axis(
            fig[1, 2];
            title = "B. Regression to the Mean & EB Shrinkage",
            subtitle = nrow(ex) > 0 ? "First $(ex.n_obs[1]) 3PA vs. Rest-of-Season 3PT%" : "Within-Season Shrinkage",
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

            jok = filter(r -> r.player_name == "Nikola Jokic", ex)
            if nrow(jok) > 0
                jx = 100.0 * Float64(jok.obs_pct[1])
                jy = 100.0 * Float64(jok.rem_pct[1])
                jeb = 100.0 * Float64(jok.eb_pred[1])
                scatter!(ax2, [jx], [jy]; color = PALETTE.vermilion, markersize = 12.0, strokecolor = :white, strokewidth = 1.8)
                text!(
                    ax2,
                    jx - 1.0,
                    jy - 1.5;
                    text = "Nikola Jokic\n($(round(jx; digits=0))% -> $(round(jy; digits=1))%, EB $(round(jeb; digits=1))%)",
                    align = (:right, :top),
                    fontsize = 11.5,
                    font = :bold,
                    color = PALETTE.slate,
                )
            end

            xlims!(ax2, lo_b, hi_b)
            ylims!(ax2, lo_b, hi_b)
            axislegend(ax2; position = :lt)
        end

        # Panel C: Cross-season 3PT benchmark (Year t -> t+1) with early-season talent fallback
        c3 = bench_3pt.cross_season_metrics
        if nrow(c3) > 0
            ax3 = Axis(
                fig[2, 1];
                title = "C. Cross-Season 3PT% Prediction (2015–2025)",
                subtitle = "Year t -> t+1 out-of-sample error ($(_fmt_comma_int(c3.n_pairs[1])) season pairs)",
                ylabel = "Prediction Error (%)",
            )
            order_est = ["Raw Year-t", "Empirical Bayes", "Multi-Signal EB"]
            disp_est = ["Raw Year t", "Empirical Bayes", "Multi-Signal EB"]
            xs3 = collect(1.0:Float64(length(order_est)))
            w_vals = Float64[]
            t_vals = Float64[]
            for en in order_est
                sub = filter(r -> r.estimator == en, c3)
                push!(w_vals, nrow(sub) > 0 ? 100.0 * Float64(sub.rmse_weighted[1]) : 0.0)
                push!(t_vals, nrow(sub) > 0 ? 100.0 * Float64(sub.talent_rmse[1]) : 0.0)
            end
            barplot!(ax3, xs3 .- 0.17, w_vals; width = 0.32, color = PALETTE.cobalt, label = "Weighted RMSE")
            barplot!(ax3, xs3 .+ 0.17, t_vals; width = 0.32, color = PALETTE.teal, label = "True-Talent RMSE")
            for i in eachindex(xs3)
                text!(ax3, xs3[i] - 0.17, w_vals[i] + 0.12; text = "$(round(w_vals[i]; digits=2))%", align = (:center, :bottom), fontsize = 12.0, font = :bold, color = PALETTE.cobalt)
                text!(ax3, xs3[i] + 0.17, t_vals[i] + 0.12; text = "$(round(t_vals[i]; digits=2))%", align = (:center, :bottom), fontsize = 12.0, font = :bold, color = PALETTE.teal)
            end
            ax3.xticks = (xs3, disp_est)
            ylims!(ax3, 0.0, max(5.5, maximum(w_vals) * 1.25))
            axislegend(ax3; position = :rt)
        else
            ax3 = Axis(
                fig[2, 1];
                title = "C. Early-Season 3PT% True-Talent RMSE",
                subtitle = "Debiased skill prediction error removing remainder sampling noise",
                xlabel = "Early-Season Observation Window (3PA)",
                ylabel = "True-Talent RMSE (%)",
            )
            ymax3 = 0.0
            for (ename, col, ls) in est_styles
                sub = sort(filter(r -> r.estimator == ename, m3), :n_obs)
                isempty(sub) && continue
                xs = Float64.(sub.n_obs)
                ys = 100.0 .* Float64.(sub.talent_rmse)
                ymax3 = max(ymax3, maximum(ys))
                lines!(ax3, xs, ys; color = col, linestyle = ls, linewidth = 3.0, label = ename)
                scatter!(ax3, xs, ys; color = col, markersize = 8.5)
            end
            ylims!(ax3, 0.0, max(5.0, ymax3 * 1.18))
            axislegend(ax3; position = :rt)
        end

        # Panel D: Early-season Free-Throw Prediction Error
        mft = bench_ft.early_season_metrics
        ax4 = Axis(
            fig[2, 2];
            title = "D. Out-of-Sample Rest-of-Season FT% Error",
            subtitle = "Shrinkage improves small-sample FT prediction up to ~100 attempts",
            xlabel = "Early-Season Observation Window (FTA)",
            ylabel = "Prediction RMSE (%)",
        )
        ymax4 = 0.0
        for (ename, col) in (("Raw MLE", PALETTE.vermilion), ("Empirical Bayes", PALETTE.cobalt))
            sub = sort(filter(r -> r.estimator == ename, mft), :n_obs)
            isempty(sub) && continue
            xs = Float64.(sub.n_obs)
            yw = 100.0 .* Float64.(sub.rmse_weighted)
            yt = 100.0 .* Float64.(sub.talent_rmse)
            ymax4 = max(ymax4, maximum(yw))
            lines!(ax4, xs, yw; color = col, linestyle = :solid, linewidth = 3.0, label = "$ename (Weighted)")
            scatter!(ax4, xs, yw; color = col, markersize = 8.5)
            lines!(ax4, xs, yt; color = col, linestyle = :dash, linewidth = 2.2, label = "$ename (Talent)")
            text!(ax4, xs[1], yw[1] + 0.30; text = "$(round(yw[1]; digits=2))%", align = (:center, :bottom), fontsize = 11.5, font = :bold, color = col)
            if length(xs) > 1
                text!(ax4, xs[end] + 1.4, yw[end]; text = "$(round(yw[end]; digits=2))%", align = (:left, :center), fontsize = 11.5, font = :bold, color = col)
            end
        end
        xlims!(ax4, 15.0, 111.0)
        ylims!(ax4, 3.0, max(8.0, ymax4 * 1.16))
        axislegend(ax4; position = :rt)

        return fig
    end
end

"""
    plot_context_and_scouting_protocols(ctx_res, proto_df; size=(1260, 900)) -> Figure
"""
function Basketball.Accuracy.plot_context_and_scouting_protocols(
    ctx_res::ContextTranslationResult,
    proto_df::DataFrame;
    size::Tuple{Int, Int} = (1260, 900),
)
    with_theme(_accuracy_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 36)
        rowgap!(fig.layout, 28)

        # Panel A: 2024-25 NBA Pre-Shot Context Accuracy Gradient
        ctx = sort(ctx_res.context_summary, :fg_pct)
        ax1 = Axis(
            fig[1, 1];
            title = "A. NBA 2024–25 Pre-Shot Context Accuracy",
            subtitle = "Shot conversion gradient with 95% Wilson CIs (no post-shot assist labels)",
            xlabel = "Observed Accuracy (%)",
            xticks = collect(30.0:15.0:90.0),
        )
        if nrow(ctx) > 0
            n_ctx = nrow(ctx)
            ys = collect(1.0:Float64(n_ctx))
            fg = 100.0 .* Float64.(ctx.fg_pct)
            lo = 100.0 .* Float64.(ctx.ci95_low)
            hi = 100.0 .* Float64.(ctx.ci95_high)
            for i in 1:n_ctx
                col = occursin("Free Throw", ctx.context[i]) ? PALETTE.teal :
                    (occursin("Restricted", ctx.context[i]) ? PALETTE.amber : PALETTE.cobalt)
                lines!(ax1, [lo[i], hi[i]], [ys[i], ys[i]]; color = col, linewidth = 3.4)
                scatter!(ax1, [fg[i]], [ys[i]]; color = col, markersize = 10.5)
                text!(
                    ax1,
                    hi[i] + 1.4,
                    ys[i];
                    text = "$(round(fg[i]; digits=1))% (n=$(_fmt_comma_int(ctx.attempts[i])))",
                    align = (:left, :center),
                    fontsize = 11.5,
                    font = :bold,
                    color = PALETTE.slate,
                )
            end
            ax1.yticks = (ys, String.(ctx.context))
            xlims!(ax1, 26.0, 108.0)
            ylims!(ax1, 0.3, n_ctx + 0.7)
        end

        # Panel B: Cross-Skill Correlation (Player FT% vs 3PT%)
        p_df = ctx_res.player_correlations
        r_val = round(ctx_res.ft_to_3pt_r; digits = 2)
        ax2 = Axis(
            fig[1, 2];
            title = "B. Cross-Skill Signal: Player FT% vs. 3PT%",
            subtitle = nrow(p_df) > 0 ? "r = $(r_val) across $(nrow(p_df)) high-volume shooters (attempt-weighted trend)" : "Player FT% vs. 3PT%",
            xlabel = "Free-Throw Accuracy (%)",
            ylabel = "3-Point Accuracy (%)",
        )
        if nrow(p_df) >= 2
            fx = 100.0 .* Float64.(p_df.ft_pct)
            ty = 100.0 .* Float64.(p_df.fg3_pct)
            msizes = clamp.(0.42 .* sqrt.(Float64.(p_df.fg3a)), 6.0, 14.0)
            scatter!(ax2, fx, ty; color = (PALETTE.cobalt, 0.55), markersize = msizes, label = "NBA Players (size ~ sqrt(3PA))")
            x_line = [minimum(fx), maximum(fx)]
            y_line = 100.0 .* (ctx_res.ft_to_3pt_intercept .+ ctx_res.ft_to_3pt_slope .* (x_line ./ 100.0))
            lines!(ax2, x_line, y_line; color = PALETTE.vermilion, linewidth = 3.0, label = "Weighted OLS Trend (r = $(r_val))")
            xlims!(ax2, max(40.0, minimum(fx) - 3.0), min(100.0, maximum(fx) + 3.0))
            ylims!(ax2, max(15.0, minimum(ty) - 3.0), min(60.0, maximum(ty) + 3.0))
            axislegend(ax2; position = :lt)
        end

        # Panel C: 100-Shot Observation Protocols — Estimation RMSE
        ax3 = Axis(
            fig[2, 1];
            title = "C. 100-Shot Observation Protocols: Estimation RMSE",
            subtitle = "Full counts (k / N) hold error near 4.0–5.5% across all skill levels",
            xlabel = "True 3-Point Accuracy p (%)",
            ylabel = "Posterior Mean RMSE (%)",
        )
        proto_styles = [
            ("Full Counts (makes / N)", PALETTE.teal, :solid),
            ("Waiting Time (T_k <= N)", PALETTE.cobalt, :solid),
            ("Binary Streak (L_N >= k)", PALETTE.vermilion, :dash),
        ]
        ymax3 = 0.0
        for (pname, col, ls) in proto_styles
            sub = sort(filter(r -> r.protocol == pname, proto_df), :true_p)
            isempty(sub) && continue
            xs = 100.0 .* Float64.(sub.true_p)
            ys = 100.0 .* Float64.(sub.rmse)
            ymax3 = max(ymax3, maximum(ys))
            lines!(ax3, xs, ys; color = col, linestyle = ls, linewidth = 3.2, label = pname)
            scatter!(ax3, xs, ys; color = col, markersize = 8.5)
        end
        ylims!(ax3, 0.0, max(18.0, ymax3 * 1.18))
        axislegend(ax3; position = :lt)

        # Panel D: 100-Shot Observation Protocols — Relative Information Efficiency
        ax4 = Axis(
            fig[2, 2];
            title = "D. 100-Shot Protocols: Information Efficiency",
            subtitle = "Streak-only protocols discard ~75–80% of statistical information",
            xlabel = "True 3-Point Accuracy p (%)",
            ylabel = "Relative Information Efficiency (%)",
            yticks = collect(0.0:25.0:100.0),
        )
        for (pname, col, ls) in proto_styles
            sub = sort(filter(r -> r.protocol == pname, proto_df), :true_p)
            isempty(sub) && continue
            xs = 100.0 .* Float64.(sub.true_p)
            ys = 100.0 .* Float64.(sub.relative_efficiency)
            lines!(ax4, xs, ys; color = col, linestyle = ls, linewidth = 3.2, label = pname)
            scatter!(ax4, xs, ys; color = col, markersize = 8.5)
            if pname == "Waiting Time (T_k <= N)"
                for i in eachindex(xs)
                    text!(ax4, xs[i], ys[i] + 3.5; text = "$(round(ys[i]; digits=1))%", align = (:center, :bottom), fontsize = 12.0, font = :bold, color = col)
                end
            elseif pname == "Binary Streak (L_N >= k)"
                for i in eachindex(xs)
                    text!(ax4, xs[i], max(ys[i] - 5.0, 4.0); text = "$(round(ys[i]; digits=1))%", align = (:center, :top), fontsize = 11.5, color = col)
                end
            end
        end
        ylims!(ax4, 0.0, 114.0)
        axislegend(ax4; position = :rc)

        return fig
    end
end
