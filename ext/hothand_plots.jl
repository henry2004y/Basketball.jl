# Publication-quality CairoMakie / Makie figures for Topic 3: Basketball.HotHand

using Basketball.HotHand:
    XFGModelResult,
    FTHotHandResult,
    FGStreakResult,
    OverdispersionResult,
    ZoneHMMResult,
    PlayerCaseResult
using Distributions: Normal, pdf

function _hothand_theme()
    return merge(
        Theme(
            fontsize = 20,
            Axis = (
                titlesize = 20,
                subtitlesize = 15.5,
                xlabelsize = 18,
                ylabelsize = 18,
                xticklabelsize = 16.5,
                yticklabelsize = 16.5,
            ),
            Legend = (
                labelsize = 15.5,
                titlesize = 16.5,
                framevisible = true,
                framecolor = (:white, 0.0),
                backgroundcolor = (:white, 0.90),
                padding = (6, 6, 4, 4),
            ),
        ),
        basketball_theme(),
    )
end

function _signed_pp_str(v::Real; digits::Int = 2)
    x = round(Float64(v); digits = digits)
    pref = x > 0 ? "+" : ""
    return string(pref, x, "%")
end

"""
    plot_miller_sanjurjo_bias(ms_sim, streak_probs; size=(1180, 520)) -> Figure
"""
function Basketball.HotHand.plot_miller_sanjurjo_bias(
    ms_sim::DataFrame,
    streak_probs::DataFrame;
    size::Tuple{Int, Int} = (1180, 520),
)
    with_theme(_hothand_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 32)

        # Panel A: Random streak probability by game shot volume
        ax1 = Axis(
            fig[1, 1];
            title = "A. Streaks Under Pure Randomness",
            subtitle = "Prob. of >= s consecutive makes (i.i.d. p = 47%)",
            xlabel = "Consecutive Makes Threshold (s)",
            ylabel = "Probability in One Game (%)",
        )
        n_vals = sort(unique(streak_probs.n_shots))
        colors = [PALETTE.muted, PALETTE.cobalt, PALETTE.teal, PALETTE.vermilion]
        for (idx, nv) in enumerate(n_vals)
            sub = sort(filter(r -> r.n_shots == nv, streak_probs), :streak_len)
            xs = Float64.(sub.streak_len)
            ys = 100.0 .* Float64.(sub.prob_make_streak)
            c = colors[mod1(idx, length(colors))]
            lines!(ax1, xs, ys; color = c, linewidth = 3.0, label = "$(nv) FGA/game")
            scatter!(ax1, xs, ys; color = c, markersize = 8.5)
        end
        s_ticks = sort(unique(streak_probs.streak_len))
        ax1.xticks = (Float64.(s_ticks), string.(s_ticks))
        ylims!(ax1, 0.0, 105.0)
        axislegend(ax1; position = :rt)

        # Panel B: Miller-Sanjurjo downward bias of naive conditional difference
        ax2 = Axis(
            fig[1, 2];
            title = "B. Miller–Sanjurjo Selection Bias",
            subtitle = "Expected naive P(Hit|+k) - P(Hit|-k) under i.i.d. null",
            xlabel = "Shots in Sequence (n)",
            ylabel = "Naive Contrast Bias (%)",
        )
        hlines!(ax2, [0.0]; color = PALETTE.slate, linestyle = :dash, linewidth = 2.0, label = "Unbiased / Permuted Null")
        k_vals = sort(unique(ms_sim.streak_k))
        k_colors = [PALETTE.cobalt, PALETTE.vermilion, PALETTE.amber]
        for (idx, kv) in enumerate(k_vals)
            sub = sort(filter(r -> r.streak_k == kv && !isnan(r.naive_hit_minus_miss), ms_sim), :n_shots)
            isempty(sub) && continue
            xs = Float64.(sub.n_shots)
            ys = 100.0 .* Float64.(sub.naive_hit_minus_miss)
            c = k_colors[mod1(idx, length(k_colors))]
            lines!(ax2, xs, ys; color = c, linewidth = 3.0, label = "Naive k = $(kv)")
            scatter!(ax2, xs, ys; color = c, markersize = 8.5)
        end
        sub_k1 = sort(filter(r -> r.streak_k == 1 && !isnan(r.perm_debiased_diff), ms_sim), :n_shots)
        if nrow(sub_k1) > 0
            lines!(
                ax2,
                Float64.(sub_k1.n_shots),
                100.0 .* Float64.(sub_k1.perm_debiased_diff);
                color = PALETTE.teal,
                linewidth = 2.5,
                linestyle = :dot,
                label = "Perm-debiased (k=1)",
            )
        end
        ymin = min(-30.0, minimum(100.0 .* filter(!isnan, ms_sim.naive_hit_minus_miss)) - 4.0)
        ylims!(ax2, ymin, 8.0)
        axislegend(ax2; position = :rb)

        return fig
    end
end

"""
    plot_free_throw_hothand(ft_res; size=(1180, 520)) -> Figure
"""
function Basketball.HotHand.plot_free_throw_hothand(
    ft_res::FTHotHandResult;
    size::Tuple{Int, Int} = (1180, 520),
)
    with_theme(_hothand_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 32)

        # Panel A: Shot 1 vs Shot 2 & naive vs conditional FT2
        ax1 = Axis(
            fig[1, 1];
            title = "A. Two-Shot Free-Throw Trips",
            subtitle = "Calibration jump (Shot 1 -> 2) vs. conditional FT2%",
            ylabel = "Free Throw Percentage (%)",
        )
        cats = ["Shot 1\n(1 of 2)", "Shot 2\n(2 of 2)", "FT2 |\nFT1 Miss", "FT2 |\nFT1 Make"]
        vals = [
            100.0 * ft_res.pct_shot1,
            100.0 * ft_res.pct_shot2,
            100.0 * ft_res.naive_p2_given_miss,
            100.0 * ft_res.naive_p2_given_make,
        ]
        bar_cols = [PALETTE.muted, PALETTE.cobalt, PALETTE.vermilion, PALETTE.teal]
        xs = collect(1.0:4.0)
        barplot!(ax1, xs, vals; color = bar_cols, width = 0.56)
        ax1.xticks = (xs, cats)
        ymin = max(40.0, minimum(vals) - 10.0)
        ymax = min(100.0, maximum(vals) + 8.0)
        ylims!(ax1, ymin, ymax)
        for i in 1:4
            text!(
                ax1,
                xs[i],
                vals[i] + 0.03 * (ymax - ymin);
                text = "$(round(vals[i]; digits=1))%",
                align = (:center, :bottom),
                fontsize = 15,
                font = :bold,
                color = PALETTE.slate,
            )
        end

        # Panel B: Paired & Permutation Contrasts (%)
        ax2 = Axis(
            fig[1, 2];
            title = "B. Free-Throw Hot-Hand Effect",
            subtitle = "Naive pooled bias vs. within-player & permuted tests",
            ylabel = "Effect Size (%)",
        )
        hlines!(ax2, [0.0]; color = PALETTE.slate, linestyle = :dash, linewidth = 2.0)

        labels = String["Naive\nPooled", "CMH\nWithin-Player"]
        effs = Float64[ft_res.naive_pair_diff_pp, ft_res.cmh_diff_pp]
        ses = Float64[0.0, ft_res.cmh_se_pp]
        cols = [PALETTE.muted, PALETTE.cobalt]

        for r in eachrow(ft_res.seq_table)
            isnan(r.debiased_diff_pp) && continue
            push!(labels, "Within-Game\nPerm (k=$(r.streak_k))")
            push!(effs, r.debiased_diff_pp)
            push!(ses, r.perm_se_pp)
            push!(cols, PALETTE.teal)
        end

        x2 = collect(1.0:length(labels))
        barplot!(ax2, x2, effs; color = cols, width = 0.52)
        for i in 1:length(labels)
            if ses[i] > 0.0
                errorbars!(ax2, [x2[i]], [effs[i]], [1.96 * ses[i]]; color = PALETTE.slate, linewidth = 2.2, whiskerwidth = 10)
            end
        end
        ax2.xticks = (x2, labels)
        hi_v = maximum(effs .+ 1.96 .* ses)
        lo_v = minimum(effs .- 1.96 .* ses)
        span = max(hi_v - lo_v, 4.0)
        ylims!(ax2, min(-2.5, lo_v - 0.25 * span), max(5.0, hi_v + 0.30 * span))
        for i in 1:length(labels)
            y_pos = effs[i] >= 0 ? effs[i] + 1.96 * ses[i] + 0.04 * span : effs[i] - 1.96 * ses[i] - 0.04 * span
            va = effs[i] >= 0 ? :bottom : :top
            text!(
                ax2,
                x2[i],
                y_pos;
                text = _signed_pp_str(effs[i]),
                align = (:center, va),
                fontsize = 14.5,
                font = :bold,
                color = PALETTE.slate,
            )
        end

        return fig
    end
end

"""
    plot_xfg_calibration_and_zones(xfg_res; size=(1180, 520)) -> Figure
"""
function Basketball.HotHand.plot_xfg_calibration_and_zones(
    xfg_res::XFGModelResult;
    size::Tuple{Int, Int} = (1180, 520),
)
    with_theme(_hothand_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 32)

        cal = xfg_res.calibration_table
        ax1 = Axis(
            fig[1, 1];
            title = "A. Pre-Shot xFG Calibration",
            subtitle = "Brier = $(round(xfg_res.brier_score; digits=4)) vs. Null $(round(xfg_res.baseline_brier; digits=4))",
            xlabel = "Predicted Shot Difficulty xFG (%)",
            ylabel = "Observed FG% (%)",
        )
        xs = 100.0 .* Float64.(cal.mean_pred_xfg)
        ys = 100.0 .* Float64.(cal.mean_obs_fg)
        lo_lim = max(15.0, min(minimum(xs), minimum(ys)) - 5.0)
        hi_lim = min(85.0, max(maximum(xs), maximum(ys)) + 5.0)
        lines!(ax1, [lo_lim, hi_lim], [lo_lim, hi_lim]; color = PALETTE.slate, linestyle = :dash, linewidth = 2.0, label = "Perfect calibration")
        lines!(ax1, xs, ys; color = PALETTE.cobalt, linewidth = 3.0, label = "Observed deciles")
        scatter!(ax1, xs, ys; color = PALETTE.cobalt, markersize = 9)
        xlims!(ax1, lo_lim, hi_lim)
        ylims!(ax1, lo_lim, hi_lim)
        axislegend(ax1; position = :lt)

        # Panel B: Zone summary
        zdf = sort(filter(r -> r.shot_zone != "Backcourt/Heave", xfg_res.zone_summary), :obs_fg_pct)
        ax2 = Axis(
            fig[1, 2];
            title = "B. FG% vs. xFG% by Court Zone",
            subtitle = "Pre-shot model tracks spatial shot difficulty across zones",
            xlabel = "Conversion Rate (%)",
        )
        nz = nrow(zdf)
        y_pos = collect(1.0:nz)
        obs_z = 100.0 .* Float64.(zdf.obs_fg_pct)
        pred_z = 100.0 .* Float64.(zdf.mean_xfg)
        barplot!(ax2, y_pos .- 0.16, obs_z; direction = :x, width = 0.30, color = PALETTE.cobalt, label = "Observed FG%")
        barplot!(ax2, y_pos .+ 0.16, pred_z; direction = :x, width = 0.30, color = PALETTE.amber, label = "Mean xFG%")
        ax2.yticks = (y_pos, String.(zdf.shot_zone))
        xmax = max(maximum(obs_z), maximum(pred_z))
        xlims!(ax2, 0.0, max(102.0, xmax + 34.0))
        for i in 1:nz
            text!(
                ax2,
                max(obs_z[i], pred_z[i]) + 1.2,
                y_pos[i];
                text = "$(round(obs_z[i]; digits=1))% ($(round(100 * zdf.share[i]; digits=0))% vol)",
                align = (:left, :center),
                fontsize = 13.5,
                color = PALETTE.slate,
            )
        end
        axislegend(ax2; position = :rb)

        return fig
    end
end

"""
    plot_heat_check_vs_hothand(fg_streaks; size=(1180, 540)) -> Figure
"""
function Basketball.HotHand.plot_heat_check_vs_hothand(
    fg_streaks::FGStreakResult;
    size::Tuple{Int, Int} = (1180, 540),
)
    prof = fg_streaks.streak_profile
    with_theme(_hothand_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 32)

        xs = collect(1.0:nrow(prof))
        lbls = String.(prof.streak_bucket)
        raw_p = 100.0 .* Float64.(prof.raw_fg_pct)
        xfg_p = 100.0 .* Float64.(prof.mean_xfg)
        res_p = 100.0 .* Float64.(prof.mean_resid)
        res_se = 100.0 .* Float64.(prof.resid_se)

        ax1 = Axis(
            fig[1, 1];
            title = "A. Raw FG% vs. Shot Difficulty (xFG%)",
            subtitle = "After consecutive makes, shooters take noticeably harder shots",
            xlabel = "Prior Within-Game Streak",
            ylabel = "Percentage (%)",
        )
        lines!(ax1, xs, raw_p; color = PALETTE.cobalt, linewidth = 3.2, label = "Observed FG%")
        scatter!(ax1, xs, raw_p; color = PALETTE.cobalt, markersize = 9)
        lines!(ax1, xs, xfg_p; color = PALETTE.vermilion, linewidth = 3.0, linestyle = :dash, label = "Expected xFG% (Difficulty)")
        scatter!(ax1, xs, xfg_p; color = PALETTE.vermilion, markersize = 9, marker = :diamond)
        ax1.xticks = (xs, lbls)
        ymin = min(minimum(raw_p), minimum(xfg_p)) - 2.5
        ymax = max(maximum(raw_p), maximum(xfg_p)) + 3.0
        ylims!(ax1, ymin, ymax)
        axislegend(ax1; position = :rt)

        ax2 = Axis(
            fig[1, 2];
            title = "B. Difficulty-Adjusted Residual (FG% - xFG%)",
            subtitle = "Excess conversion over pre-shot expectation (+/- 1.96 SE)",
            xlabel = "Prior Within-Game Streak",
            ylabel = "Excess FG% Residual (%)",
        )
        hlines!(ax2, [0.0]; color = PALETTE.slate, linestyle = :dash, linewidth = 2.0)
        bar_cols = [startswith(b, "+") || startswith(b, ">=") ? PALETTE.teal : PALETTE.muted for b in lbls]
        barplot!(ax2, xs, res_p; color = bar_cols, width = 0.56)
        errorbars!(ax2, xs, res_p, 1.96 .* res_se; color = PALETTE.slate, linewidth = 2.2, whiskerwidth = 10)
        ax2.xticks = (xs, lbls)
        r_hi = maximum(res_p .+ 1.96 .* res_se)
        r_lo = minimum(res_p .- 1.96 .* res_se)
        r_span = max(r_hi - r_lo, 2.0)
        ylims!(ax2, r_lo - 0.25 * r_span, r_hi + 0.30 * r_span)
        for i in 1:length(xs)
            y_pos = res_p[i] >= 0 ? res_p[i] + 1.96 * res_se[i] + 0.04 * r_span : res_p[i] - 1.96 * res_se[i] - 0.04 * r_span
            va = res_p[i] >= 0 ? :bottom : :top
            text!(
                ax2,
                xs[i],
                y_pos;
                text = _signed_pp_str(res_p[i]),
                align = (:center, va),
                fontsize = 13.5,
                font = :bold,
                color = PALETTE.slate,
            )
        end

        return fig
    end
end

"""
    plot_shot_type_and_decay(subgroups_df; size=(1180, 520)) -> Figure
"""
function Basketball.HotHand.plot_shot_type_and_decay(
    subgroups_df::DataFrame;
    size::Tuple{Int, Int} = (1180, 520),
)
    with_theme(_hothand_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 34)

        st = filter(r -> r.group_type == "Shot Type" && !isnan(r.prev_make_logit), subgroups_df)
        ax1 = Axis(
            fig[1, 1];
            title = "A. Hot-Hand Effect by Shot Type",
            subtitle = "xFG-offset logistic slope after prior make (+/- 95% CI)",
            xlabel = "Effect on Next Shot (log-odds)",
        )
        vlines!(ax1, [0.0]; color = PALETTE.slate, linestyle = :dash, linewidth = 2.0)
        if nrow(st) > 0
            ys = collect(Float64(nrow(st)):-1.0:1.0)
            est = Float64.(st.prev_make_logit)
            ci = 1.96 .* Float64.(st.prev_make_se)
            errorbars!(ax1, est, ys, ci; direction = :x, color = PALETTE.cobalt, linewidth = 2.6, whiskerwidth = 10)
            scatter!(ax1, est, ys; color = PALETTE.cobalt, markersize = 10)
            ax1.yticks = (ys, String.(st.subgroup))
            xmin = min(-0.15, minimum(est .- ci) - 0.07)
            xmax = max(0.16, maximum(est .+ ci) + 0.08)
            xlims!(ax1, xmin, xmax)
            ylims!(ax1, 0.4, nrow(st) + 0.6)
            for i in 1:nrow(st)
                if est[i] + ci[i] < 0.0
                    text!(
                        ax1,
                        est[i] - ci[i] - 0.008,
                        ys[i];
                        text = _signed_pp_str(st.prev_make_pp[i]),
                        align = (:right, :center),
                        fontsize = 14,
                        color = PALETTE.slate,
                    )
                else
                    text!(
                        ax1,
                        est[i] + ci[i] + 0.008,
                        ys[i];
                        text = _signed_pp_str(st.prev_make_pp[i]),
                        align = (:left, :center),
                        fontsize = 14,
                        color = PALETTE.slate,
                    )
                end
            end
        end

        tg = filter(r -> r.group_type == "Time Gap" && !isnan(r.prev_make_logit), subgroups_df)
        ax2 = Axis(
            fig[1, 2];
            title = "B. Decay by Time Since Previous Shot",
            subtitle = "Does a prior make fade over minutes of game clock?",
            xlabel = "Time Elapsed Since Prior Attempt",
            ylabel = "Log-Odds Shift After Make (+/- 95% CI)",
        )
        hlines!(ax2, [0.0]; color = PALETTE.slate, linestyle = :dash, linewidth = 2.0)
        if nrow(tg) > 0
            xs = collect(1.0:nrow(tg))
            est = Float64.(tg.prev_make_logit)
            ci = 1.96 .* Float64.(tg.prev_make_se)
            lines!(ax2, xs, est; color = PALETTE.teal, linewidth = 2.8)
            errorbars!(ax2, xs, est, ci; color = PALETTE.teal, linewidth = 2.4, whiskerwidth = 10)
            scatter!(ax2, xs, est; color = PALETTE.teal, markersize = 10)
            ax2.xticks = (xs, String.(tg.subgroup))
            xlims!(ax2, 0.45, length(xs) + 0.55)
            ymin = min(-0.08, minimum(est .- ci) - 0.04)
            ymax = max(0.10, maximum(est .+ ci) + 0.05)
            ylims!(ax2, ymin, ymax)
            for i in 1:nrow(tg)
                text!(
                    ax2,
                    xs[i],
                    est[i] + ci[i] + 0.012;
                    text = _signed_pp_str(tg.prev_make_pp[i]),
                    align = (:center, :bottom),
                    fontsize = 14,
                    font = :bold,
                    color = PALETTE.slate,
                )
            end
        end

        return fig
    end
end

"""
    plot_game_overdispersion_and_hmm(overdisp_all, overdisp_3p, overdisp_ft, hmm_all;
                                     size=(1180, 520)) -> Figure
"""
function Basketball.HotHand.plot_game_overdispersion_and_hmm(
    overdisp_all::OverdispersionResult,
    overdisp_3p::OverdispersionResult,
    overdisp_ft::OverdispersionResult,
    hmm_all::ZoneHMMResult;
    size::Tuple{Int, Int} = (1180, 520),
)
    with_theme(_hothand_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 32)

        ax1 = Axis(
            fig[1, 1];
            title = "A. Game-Level Shooting Z-Scores",
            subtitle = "Dispersion ratio phi = $(round(overdisp_all.dispersion_ratio; digits=3)) (Null = 1.000)",
            xlabel = "Standardized Game Residual Z = (Makes - sum xFG) / SD",
            ylabel = "Density",
        )
        z_clip = clamp.(overdisp_all.game_z_values, -4.2, 4.2)
        hist!(ax1, z_clip; bins = 36, normalization = :pdf, color = (PALETTE.cobalt, 0.38), strokecolor = PALETTE.cobalt, strokewidth = 1.0, label = "Observed games")
        z_grid = collect(-4.0:0.05:4.0)
        lines!(ax1, z_grid, pdf.(Normal(0.0, 1.0), z_grid); color = PALETTE.vermilion, linewidth = 3.0, linestyle = :dash, label = "Pure Binomial N(0,1) Null")
        xlims!(ax1, -4.0, 4.0)
        ylims!(ax1, 0.0, 0.48)
        axislegend(ax1; position = :rt)

        ax2 = Axis(
            fig[1, 2];
            title = "B. Latent Game Volatility & Zone State",
            subtitle = "Gauss-Hermite sigma_game (95% CI) across shot domains",
            ylabel = "Game-Level Log-Odds SD (sigma_game)",
        )
        ods = [overdisp_all, overdisp_3p, overdisp_ft]
        xs = [1.0, 2.0, 3.0]
        sigs = [o.sigma_game for o in ods]
        lo_err = [max(0.0, o.sigma_game - o.sigma_ci_low) for o in ods]
        hi_err = [max(0.0, o.sigma_ci_high - o.sigma_game) for o in ods]
        cols = [PALETTE.cobalt, PALETTE.teal, PALETTE.amber]
        barplot!(ax2, xs, sigs; color = cols, width = 0.50)
        errorbars!(ax2, xs, sigs, lo_err, hi_err; color = PALETTE.slate, linewidth = 2.4, whiskerwidth = 10)
        ax2.xticks = (xs, ["All FG\n(>=6 FGA)", "3-Pointers\n(>=4 3PA)", "Free Throws\n(>=4 FTA)"])
        ymax = max(0.18, maximum(sigs .+ hi_err) * 1.35)
        ylims!(ax2, 0.0, ymax)
        for i in 1:3
            pp_val = round(abs(ods[i].plus_1sd_pp); digits = 1)
            text!(
                ax2,
                xs[i],
                sigs[i] + hi_err[i] + 0.03 * ymax;
                text = "sigma=$(round(sigs[i]; digits=3))\n(+/-$(pp_val)%)",
                align = (:center, :bottom),
                fontsize = 13.5,
                color = PALETTE.slate,
            )
        end

        return fig
    end
end

"""
    plot_curry_vs_giannis_profile(curry_case, giannis_case, league_df; size=(1180, 540)) -> Figure
"""
function Basketball.HotHand.plot_curry_vs_giannis_profile(
    curry_case::PlayerCaseResult,
    giannis_case::PlayerCaseResult,
    league_df::DataFrame;
    size::Tuple{Int, Int} = (1180, 540),
)
    with_theme(_hothand_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 32)

        ax1 = Axis(
            fig[1, 1];
            title = "A. Curry vs. Giannis: Contrast Decomposition",
            subtitle = "After 1+ Make vs. 1+ Miss (%)",
            ylabel = "Effect Size (%)",
        )
        hlines!(ax1, [0.0]; color = PALETTE.slate, linestyle = :dash, linewidth = 2.0)
        metrics_c = [
            curry_case.raw_k1_diff_pp,
            curry_case.heat_check_k1_pp,
            curry_case.debiased_resid_k1_pp,
            curry_case.ft_pair_diff_pp,
        ]
        metrics_g = [
            giannis_case.raw_k1_diff_pp,
            giannis_case.heat_check_k1_pp,
            giannis_case.debiased_resid_k1_pp,
            giannis_case.ft_pair_diff_pp,
        ]
        x1 = collect(1.0:4.0)
        barplot!(ax1, x1 .- 0.18, metrics_c; width = 0.34, color = PALETTE.cobalt, label = "Stephen Curry")
        barplot!(ax1, x1 .+ 0.18, metrics_g; width = 0.34, color = PALETTE.teal, label = "Giannis Antetokounmpo")
        ax1.xticks = (x1, ["Raw FG%\n(k=1)", "Heat Check\n(Delta xFG)", "Residual\nHot Hand", "FT Pair\n(FT2|FT1)"])
        all_v = filter(!isnan, vcat(metrics_c, metrics_g))
        ymin = isempty(all_v) ? -6.0 : min(-4.0, minimum(all_v) - 3.5)
        ymax = isempty(all_v) ? 6.0 : max(4.0, maximum(all_v) + 4.5)
        ylims!(ax1, ymin, ymax)
        for i in 1:4
            if !isnan(metrics_c[i])
                yc = metrics_c[i]
                text!(ax1, x1[i] - 0.18, yc >= 0 ? yc + 0.35 : yc - 0.35; text = "$(round(yc; digits=1))", align = (:center, yc >= 0 ? :bottom : :top), fontsize = 12.5, color = PALETTE.cobalt, font = :bold)
            end
            if !isnan(metrics_g[i])
                yg = metrics_g[i]
                text!(ax1, x1[i] + 0.18, yg >= 0 ? yg + 0.35 : yg - 0.35; text = "$(round(yg; digits=1))", align = (:center, yg >= 0 ? :bottom : :top), fontsize = 12.5, color = PALETTE.teal, font = :bold)
            end
        end
        axislegend(ax1; position = :rt)

        ax2 = Axis(
            fig[1, 2];
            title = "B. High-Volume Scorers: Heat Check vs. Volatility",
            subtitle = "High-volume scorers (colored by 3PT attempt rate)",
            xlabel = "Heat Check Shift After Make: Delta xFG (%)",
            ylabel = "Game-Level Volatility (sigma_game)",
        )
        vlines!(ax2, [0.0]; color = PALETTE.grid, linewidth = 1.8)
        if nrow(league_df) > 0
            hc = Float64.(league_df.heat_check_k1_pp)
            sg = Float64.(league_df.sigma_game)
            tpr = 100.0 .* Float64.(league_df.three_pt_rate)
            sc = scatter!(ax2, hc, sg; color = tpr, colormap = :viridis, markersize = 11, strokecolor = :white, strokewidth = 1.0)
            Colorbar(fig[1, 3], sc; label = "3PT Attempt Rate (%)", width = 16)
            for r in eachrow(league_df)
                nm = String(r.player_name)
                if nm == "Stephen Curry" || nm == "Giannis Antetokounmpo"
                    short = nm == "Stephen Curry" ? "Curry" : "Giannis"
                    col = nm == "Stephen Curry" ? PALETTE.vermilion : PALETTE.cobalt
                    scatter!(ax2, [r.heat_check_k1_pp], [r.sigma_game]; color = col, markersize = 16, marker = :star5, strokecolor = :black, strokewidth = 1.0)
                    text!(ax2, r.heat_check_k1_pp, r.sigma_game + 0.016; text = short, align = (:center, :bottom), fontsize = 15, font = :bold, color = col)
                end
            end
            xlo = minimum(hc) - 0.8
            xhi = maximum(hc) + 1.1
            ylo = -0.025
            yhi = max(0.15, maximum(sg) + 0.05)
            xlims!(ax2, xlo, xhi)
            ylims!(ax2, ylo, yhi)
        end

        return fig
    end
end

"""
    plot_zone_game_timelines(curry_case, giannis_case; size=(1180, 540)) -> Figure
"""
function Basketball.HotHand.plot_zone_game_timelines(
    curry_case::PlayerCaseResult,
    giannis_case::PlayerCaseResult;
    size::Tuple{Int, Int} = (1180, 540),
)
    with_theme(_hothand_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 36)

        for (col_idx, (case_obj, accent)) in enumerate(((curry_case, PALETTE.cobalt), (giannis_case, PALETTE.teal)))
            gdf = case_obj.hottest_game
            gs = case_obj.hottest_summary
            lbl = col_idx == 1 ? "A" : "B"
            ax = Axis(
                fig[1, col_idx];
                title = "$(lbl). $(case_obj.player_name) vs. $(gs.opp_team_abbrev) ($(gs.game_date))",
                subtitle = "$(gs.fgm)/$(gs.fga) FG ($(round(100 * gs.fg_pct; digits=1))%), Excess = +$(round(gs.excess_makes; digits=1)) makes, Max streak = $(gs.max_make_streak)",
                xlabel = "Shot Number in Game",
                ylabel = "Cumulative Excess Makes: sum(Made - xFG)",
            )
            ax_r = Axis(
                fig[1, col_idx];
                yaxisposition = :right,
                ylabel = "HMM Posterior P(Zone) (%)",
                xticksvisible = false,
                xticklabelsvisible = false,
                xlabelvisible = false,
                xgridvisible = false,
                ygridvisible = false,
                leftspinevisible = false,
                topspinevisible = false,
                bottomspinevisible = false,
                rightspinevisible = true,
                rightspinecolor = PALETTE.vermilion,
                ytickcolor = PALETTE.vermilion,
                yticklabelcolor = PALETTE.vermilion,
                ylabelcolor = PALETTE.vermilion,
            )

            xs = collect(1.0:nrow(gdf))
            ce = Float64.(gdf.cum_excess)
            zp = 100.0 .* Float64.(gdf.zone_prob)
            hlines!(ax, [0.0]; color = PALETTE.grid, linewidth = 1.8)
            lines!(ax, xs, ce; color = accent, linewidth = 3.2, label = "Cum. excess makes")
            mk_idx = findall(gdf.made)
            ms_idx = findall(.!gdf.made)
            scatter!(ax, xs[mk_idx], ce[mk_idx]; color = accent, markersize = 9, marker = :circle, label = "Make")
            scatter!(ax, xs[ms_idx], ce[ms_idx]; color = :white, strokecolor = accent, strokewidth = 2.0, markersize = 8.5, marker = :circle, label = "Miss")

            lines!(ax_r, xs, zp; color = (PALETTE.vermilion, 0.85), linewidth = 2.4, linestyle = :dash)
            # Proxy entry on primary axis so legend shows both curve and P(Zone)
            lines!(ax, [NaN], [NaN]; color = (PALETTE.vermilion, 0.85), linewidth = 2.4, linestyle = :dash, label = "P(Zone) % (right)")
            ylims!(ax_r, 0.0, 105.0)
            ce_lo = min(-0.5, minimum(ce) - 0.8)
            ce_hi = max(1.0, maximum(ce) + 2.2)
            ylims!(ax, ce_lo, ce_hi)
            axislegend(ax; position = :lt)
        end

        return fig
    end
end
