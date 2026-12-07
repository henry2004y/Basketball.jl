# Publication-quality CairoMakie / Makie figures for Topic 2: Basketball.Possession

using Basketball.Possession:
    PossessionModelResult,
    ascii_fold,
    era_possession_trends,
    style_bin_summary,
    quadrant_summary,
    champion_profiles,
    playoff_dropoff_by_tier,
    hub_vs_heliocentric_summary,
    extract_case_studies,
    fit_offense_lmm,
    fixed_effects_table,
    marginal_top_curve

function _possession_theme()
    return merge(
        Theme(
            fontsize = 20,
            Axis = (
                titlesize = 20,
                subtitlesize = 15.5,
                xlabelsize = 18,
                ylabelsize = 18,
                xticklabelsize = 17,
                yticklabelsize = 17,
            ),
            Legend = (
                labelsize = 16.5,
                titlesize = 17,
                framevisible = true,
                framecolor = (:white, 0.0),
                backgroundcolor = (:white, 0.88),
                padding = (6, 6, 4, 4),
            ),
            Colorbar = (
                labelsize = 18.5,
                ticklabelsize = 17,
            ),
        ),
        basketball_theme(),
    )
end

function _format_pct_int(vals)
    return [string(round(Int, 100 * v), "%") for v in vals]
end

"""
    plot_era_possession_trends(rs_panel; size=(1180, 530)) -> Figure

Two-panel editorial chart tracing NBA regular-season ball dominance (`top1_top_pg` mean
and league maximum) alongside team ball movement (`team_passes_pg` and `team_avg_speed_off`)
across the tracking era.
"""
function Basketball.Possession.plot_era_possession_trends(
    rs_panel::DataFrame;
    size::Tuple{Int, Int} = (1180, 530),
)
    trends = era_possession_trends(rs_panel)
    with_theme(_possession_theme()) do
        fig = Figure(size = size, figure_padding = 22)
        colgap!(fig.layout, 30)

        ax1 = Axis(
            fig[1, 1];
            title = "A. Primary Handler TOP (2014–2026)",
            subtitle = "League mean (±1 SD) vs. season max (min/game)",
            xlabel = "Season (Ending Year)",
            ylabel = "Primary Handler TOP (min/game)",
        )
        if nrow(trends) > 0
            xs = Float64.(trends.season)
            lo = trends.top1_top_pg_mean .- trends.top1_top_pg_sd
            hi = trends.top1_top_pg_mean .+ trends.top1_top_pg_sd
            band!(ax1, xs, lo, hi; color = (PALETTE.cobalt, 0.18))
            lines!(ax1, xs, trends.top1_top_pg_mean; color = PALETTE.cobalt, linewidth = 3.0, label = "League mean")
            scatter!(ax1, xs, trends.top1_top_pg_mean; color = PALETTE.cobalt, markersize = 7.5)
            lines!(
                ax1,
                xs,
                trends.top1_top_pg_max;
                color = PALETTE.vermilion,
                linewidth = 2.6,
                linestyle = :dash,
                label = "League max",
            )
            scatter!(ax1, xs, trends.top1_top_pg_max; color = PALETTE.vermilion, markersize = 7)
            ymin = minimum(lo)
            ymax = maximum(trends.top1_top_pg_max)
            yspan = max(ymax - ymin, 1.0)
            ylims!(ax1, ymin - 0.08 * yspan, ymax + 0.24 * yspan)
            axislegend(ax1; position = :lt)
        end

        ax2 = Axis(
            fig[1, 2];
            title = "B. Team Passing & Offensive Speed",
            subtitle = "Passes/game (left) & avg. speed in mph (right)",
            xlabel = "Season (Ending Year)",
            ylabel = "Team Passes Made / Game",
        )
        ax2_r = Axis(
            fig[1, 2];
            yaxisposition = :right,
            ylabel = "Avg Offensive Speed (mph)",
            xticksvisible = false,
            xticklabelsvisible = false,
            xlabelvisible = false,
            xgridvisible = false,
            ygridvisible = false,
            leftspinevisible = false,
            topspinevisible = false,
            bottomspinevisible = false,
            rightspinevisible = true,
            rightspinecolor = PALETTE.teal,
            ytickcolor = PALETTE.teal,
            yticklabelcolor = PALETTE.teal,
            ylabelcolor = PALETTE.teal,
        )
        hidespines!(ax2, :r, :t)

        if nrow(trends) > 0
            xs = Float64.(trends.season)
            l1 = lines!(ax2, xs, trends.team_passes_pg_mean; color = PALETTE.slate, linewidth = 3.0)
            scatter!(ax2, xs, trends.team_passes_pg_mean; color = PALETTE.slate, markersize = 7.5)
            l2 = lines!(
                ax2_r,
                xs,
                trends.team_avg_speed_off_mean;
                color = PALETTE.teal,
                linewidth = 2.8,
                linestyle = :dash,
            )
            scatter!(ax2_r, xs, trends.team_avg_speed_off_mean; color = PALETTE.teal, markersize = 7)

            p_min, p_max = extrema(trends.team_passes_pg_mean)
            p_span = max(p_max - p_min, 1.0)
            ylims!(ax2, p_min - 0.10 * p_span, p_max + 0.34 * p_span)

            s_min, s_max = extrema(trends.team_avg_speed_off_mean)
            s_span = max(s_max - s_min, 0.05)
            ylims!(ax2_r, s_min - 0.10 * s_span, s_max + 0.34 * s_span)

            Legend(
                fig[1, 2],
                [l1, l2],
                ["Passes / game (L)", "Off. speed mph (R)"];
                tellwidth = false,
                tellheight = false,
                halign = :right,
                valign = :top,
                margin = (8, 8, 8, 8),
            )
        end

        return fig
    end
end

"""
    plot_dominance_vs_offense(rs_panel, quad_res; naive_quad_res=nothing, size=(1180, 540)) -> Figure

Two-panel comparison of the raw cross-sectional relationship between primary ball-handler
possession time and relative offensive rating (`r_ortg`) against the talent- and movement-
controlled quadratic curve from `quad_res`.
"""
function Basketball.Possession.plot_dominance_vs_offense(
    rs_panel::DataFrame,
    quad_res::PossessionModelResult;
    naive_quad_res::Union{Nothing, PossessionModelResult} = nothing,
    size::Tuple{Int, Int} = (1180, 540),
)
    nq = isnothing(naive_quad_res) ? fit_offense_lmm(rs_panel; outcome = :r_ortg, spec = :naive_quad) : naive_quad_res
    bins = style_bin_summary(rs_panel; by_col = :top1_top_pg, n_bins = 4)
    curve_naive = marginal_top_curve(nq, rs_panel)
    curve_ctrl = marginal_top_curve(quad_res, rs_panel)

    with_theme(_possession_theme()) do
        fig = Figure(size = size, figure_padding = 22)
        colgap!(fig.layout, 30)

        ax1 = Axis(
            fig[1, 1];
            title = "A. Raw Primary TOP vs. Team rORtg",
            subtitle = "Team-seasons, quartile means (±95% CI), naive fit",
            xlabel = "Primary Ball-Handler TOP (min/game)",
            ylabel = "Relative Offensive Rating (rORtg)",
        )
        hlines!(ax1, [0.0]; color = PALETTE.muted, linestyle = :dot, linewidth = 1.4)
        scatter!(ax1, rs_panel.top1_top_pg, rs_panel.r_ortg; color = (PALETTE.cobalt, 0.25), markersize = 7)
        band!(ax1, curve_naive.top1_top_pg, curve_naive.lower, curve_naive.upper; color = (PALETTE.vermilion, 0.16))
        lines!(ax1, curve_naive.top1_top_pg, curve_naive.pred; color = PALETTE.vermilion, linewidth = 3.0, label = "Naive LMM (uncontrolled)")
        if nrow(bins) > 0
            errorbars!(ax1, bins.metric_mean, bins.r_ortg_mean, 1.96 .* bins.r_ortg_se; color = PALETTE.slate, whiskerwidth = 8, linewidth = 2.0)
            scatter!(ax1, bins.metric_mean, bins.r_ortg_mean; color = PALETTE.slate, markersize = 10.5, label = "Quartile mean (±95% CI)")
        end
        axislegend(ax1; position = :rb)

        ax2 = Axis(
            fig[1, 2];
            title = "B. Controlling for Star Talent & Passing",
            subtitle = "Marginal rORtg at mean star PIE, core TS%, passes",
            xlabel = "Primary Ball-Handler TOP (min/game)",
            ylabel = "Predicted Relative Offensive Rating (rORtg)",
        )
        hlines!(ax2, [0.0]; color = PALETTE.muted, linestyle = :dot, linewidth = 1.4)
        lines!(ax2, curve_naive.top1_top_pg, curve_naive.pred; color = PALETTE.vermilion, linewidth = 2.4, linestyle = :dash, label = "Naive (confounded by star talent)")
        band!(ax2, curve_ctrl.top1_top_pg, curve_ctrl.lower, curve_ctrl.upper; color = (PALETTE.teal, 0.20))
        lines!(ax2, curve_ctrl.top1_top_pg, curve_ctrl.pred; color = PALETTE.teal, linewidth = 3.2, label = "Controlled LMM (95% CI)")
        axislegend(ax2; position = :rb)

        linkyaxes!(ax1, ax2)
        return fig
    end
end

"""
    plot_style_quadrant(rs_panel; paired_panel=nothing, size=(1080, 740)) -> Figure

2x2 offensive style quadrant map plotting primary ball-handler possession time (`top1_top_pg`)
against team passing volume (`team_passes_pg`), colored by relative offensive rating (`r_ortg`),
with NBA Champions and iconic teams highlighted.
"""
function Basketball.Possession.plot_style_quadrant(
    rs_panel::DataFrame;
    paired_panel::Union{Nothing, DataFrame} = nothing,
    size::Tuple{Int, Int} = (1080, 740),
)
    med_top = median(rs_panel.top1_top_pg)
    med_pass = median(rs_panel.team_passes_pg)

    champ_keys = Set{Tuple{String, Int}}()
    if !isnothing(paired_panel) && nrow(paired_panel) > 0
        for r in eachrow(filter(x -> x.won_title, paired_panel))
            push!(champ_keys, (String(r.team_id), Int(r.season)))
        end
    end

    with_theme(_possession_theme()) do
        fig = Figure(size = size, figure_padding = 22)
        ax = Axis(
            fig[1, 1];
            title = "Offensive Style Map: Ball Dominance vs. Ball Movement",
            subtitle = "Dashed medians divide four archetypes; colored by era-adjusted rORtg",
            xlabel = "Primary Ball-Handler Possession Time (min/game)",
            ylabel = "Team Passes Made per Game",
        )

        sc = scatter!(
            ax,
            rs_panel.top1_top_pg,
            rs_panel.team_passes_pg;
            color = rs_panel.r_ortg,
            colormap = :RdBu,
            colorrange = (-8.5, 8.5),
            markersize = 10,
            alpha = 0.85,
            strokewidth = 0.5,
            strokecolor = (PALETTE.slate, 0.45),
        )
        Colorbar(fig[1, 2], sc; label = "Relative Offensive Rating (rORtg)")

        vlines!(ax, [med_top]; color = PALETTE.slate, linestyle = :dash, linewidth = 1.6)
        hlines!(ax, [med_pass]; color = PALETTE.slate, linestyle = :dash, linewidth = 1.6)

        if !isempty(champ_keys)
            ch_df = filter(r -> (String(r.team_id), Int(r.season)) in champ_keys, rs_panel)
            if nrow(ch_df) > 0
                scatter!(
                    ax,
                    ch_df.top1_top_pg,
                    ch_df.team_passes_pg;
                    marker = :star5,
                    markersize = 18,
                    color = PALETTE.amber,
                    strokecolor = :black,
                    strokewidth = 1.2,
                    label = "NBA Champion",
                )
            end
        end

        xmin, xmax = extrema(rs_panel.top1_top_pg)
        ymin, ymax = extrema(rs_panel.team_passes_pg)
        xspan = max(xmax - xmin, 1.0)
        yspan = max(ymax - ymin, 10.0)
        xlo = xmin - 0.08 * xspan
        xhi = xmax + 0.08 * xspan
        ylo = ymin - 0.16 * yspan
        yhi = ymax + 0.16 * yspan
        xlims!(ax, xlo, xhi)
        ylims!(ax, ylo, yhi)

        targets = [
            (2014, "SAS", "14 SAS", 0.12, 3.2, (:left, :bottom)),
            (2016, "GSW", "16 GSW", -0.12, 3.8, (:right, :bottom)),
            (2019, "HOU", "19 HOU", -0.12, 5.0, (:right, :bottom)),
            (2023, "DEN", "23 DEN", -0.14, 3.8, (:right, :bottom)),
            (2024, "BOS", "24 BOS", 0.12, 3.2, (:left, :bottom)),
            (2024, "DAL", "24 DAL", 0.12, 3.2, (:left, :bottom)),
            (2026, "NYK", "26 NYK", 0.12, 3.8, (:left, :bottom)),
        ]
        labeled = 0
        for (yr, abbr, lbl, dx, dy, aln) in targets
            sub = filter(r -> r.season == yr && r.team_abbreviation == abbr, rs_panel)
            if nrow(sub) > 0
                r = sub[1, :]
                text!(
                    ax,
                    r.top1_top_pg + dx,
                    r.team_passes_pg + dy;
                    text = lbl,
                    fontsize = 17,
                    font = :bold,
                    color = PALETTE.slate,
                    align = aln,
                )
                labeled += 1
            end
        end
        if labeled == 0 && nrow(rs_panel) > 0
            top_k = first(sort(rs_panel, :r_ortg; rev = true), min(4, nrow(rs_panel)))
            for r in eachrow(top_k)
                text!(
                    ax,
                    r.top1_top_pg + 0.08,
                    r.team_passes_pg + 1.5;
                    text = "$(r.season) $(r.team_abbreviation)",
                    fontsize = 16,
                    color = PALETTE.slate,
                )
            end
        end

        xpad = 0.025 * xspan
        ypad = 0.025 * yspan
        text!(ax, xlo + xpad, yhi - ypad; text = "Balanced Motion\n(Low TOP / High Pass)", fontsize = 18, font = :bold, color = PALETTE.teal, align = (:left, :top))
        text!(ax, xhi - xpad, yhi - ypad; text = "Hybrid Motion-Star\n(High TOP / High Pass)", fontsize = 18, font = :bold, color = PALETTE.cobalt, align = (:right, :top))
        text!(ax, xlo + xpad, ylo + ypad; text = "Low-Pass Dispersed\n(Low TOP / Low Pass)", fontsize = 18, font = :bold, color = PALETTE.muted, align = (:left, :bottom))
        text!(ax, xhi - xpad, ylo + ypad; text = "Heliocentric Iso\n(High TOP / Low Pass)", fontsize = 18, font = :bold, color = PALETTE.vermilion, align = (:right, :bottom))

        !isempty(champ_keys) && axislegend(ax; position = :rc)
        return fig
    end
end

"""
    plot_hub_vs_heliocentric(player_panel, rs_panel; min_touches_pg=65.0, size=(1180, 540)) -> Figure

Compare high-touch offensive engines (`touches_pg >= min_touches_pg`) by touch duration
(`avg_sec_per_touch`): Quick-Touch Hubs (<3.5s) vs. Balanced Creators (3.5–5.0s) vs.
Heliocentric Stars (>=5.0s).
"""
function Basketball.Possession.plot_hub_vs_heliocentric(
    player_panel::DataFrame,
    rs_panel::DataFrame;
    min_touches_pg::Real = 65.0,
    size::Tuple{Int, Int} = (1180, 540),
)
    hv = hub_vs_heliocentric_summary(player_panel, rs_panel; min_touches_pg = min_touches_pg)
    pl = hv.players
    sm = hv.summary

    arch_colors = Dict(
        "Quick-Touch Hub" => PALETTE.teal,
        "Balanced Creator" => PALETTE.cobalt,
        "Heliocentric" => PALETTE.vermilion,
    )

    with_theme(_possession_theme()) do
        fig = Figure(size = size, figure_padding = 22)
        colgap!(fig.layout, 30)

        ax1 = Axis(
            fig[1, 1];
            title = "A. High-Touch Engines: Touch Time vs. rORtg",
            subtitle = "≥$(round(Int, min_touches_pg)) touches/g; dashed lines at 3.5s & 5.0s",
            xlabel = "Average Seconds per Touch",
            ylabel = "Team Relative Offensive Rating (rORtg)",
        )
        hlines!(ax1, [0.0]; color = PALETTE.muted, linestyle = :dot, linewidth = 1.4)
        vlines!(ax1, [3.5, 5.0]; color = PALETTE.slate, linestyle = :dash, linewidth = 1.5)

        for arch in ("Quick-Touch Hub", "Balanced Creator", "Heliocentric")
            sub = filter(r -> r.archetype == arch, pl)
            nrow(sub) == 0 && continue
            scatter!(
                ax1,
                sub.avg_sec_per_touch,
                sub.team_r_ortg;
                color = (arch_colors[arch], 0.72),
                markersize = 9,
                label = arch,
            )
        end

        if nrow(pl) > 0
            xmin, xmax = extrema(pl.avg_sec_per_touch)
            ymin, ymax = extrema(pl.team_r_ortg)
            xlims!(ax1, xmin - 0.25, xmax + 0.42)
            ylims!(ax1, ymin - 1.0, ymax + 1.8)
        end

        star_targets = ["Nikola Jokic", "Domantas Sabonis", "Stephen Curry", "Luka Doncic", "James Harden", "Trae Young"]
        star_offsets = Dict(
            "Domantas Sabonis" => (0.0, 0.30, (:center, :bottom)),
            "Luka Doncic" => (-0.12, 0.05, (:right, :center)),
            "James Harden" => (-0.08, 0.32, (:right, :bottom)),
            "Trae Young" => (-0.08, -0.28, (:right, :top)),
        )
        pl_names = Set(pl.player_name_ascii)
        for nm in star_targets
            if nm in pl_names
                sub = sort(filter(r -> r.player_name_ascii == nm, pl), :team_r_ortg; rev = true)
                r = sub[1, :]
                short_nm = split(nm)[end]
                on_right = r.avg_sec_per_touch > 5.4
                default_dx = on_right ? -0.09 : 0.08
                default_aln = on_right ? (:right, :bottom) : (:left, :bottom)
                dx, dy, aln = get(star_offsets, nm, (default_dx, 0.28, default_aln))
                text!(
                    ax1,
                    r.avg_sec_per_touch + dx,
                    r.team_r_ortg + dy;
                    text = "$(short_nm) '$(lpad(mod(r.season, 100), 2, '0'))",
                    fontsize = 16.5,
                    font = :bold,
                    color = PALETTE.slate,
                    align = aln,
                )
            end
        end
        axislegend(ax1; position = :lb)

        ax2 = Axis(
            fig[1, 2];
            title = "B. Archetype Offense & Win% Summary",
            subtitle = "Mean team rORtg (±95% CI) and win%",
            xlabel = "Creator Archetype",
            ylabel = "Mean Team rORtg",
        )
        hlines!(ax2, [0.0]; color = PALETTE.muted, linestyle = :dot, linewidth = 1.4)
        if nrow(sm) > 0
            xs = collect(1:nrow(sm))
            cs = [(arch_colors[a], 0.80) for a in sm.archetype]
            barplot!(ax2, xs, sm.team_r_ortg_mean; color = cs, width = 0.50)
            errorbars!(ax2, xs, sm.team_r_ortg_mean, 1.96 .* sm.team_r_ortg_se; color = PALETTE.slate, whiskerwidth = 10, linewidth = 2.2)

            y_lo = minimum(sm.team_r_ortg_mean .- 1.96 .* sm.team_r_ortg_se)
            y_hi = maximum(sm.team_r_ortg_mean .+ 1.96 .* sm.team_r_ortg_se)
            ylims!(ax2, min(y_lo - 0.90, -1.35), max(y_hi + 1.10, 1.85))

            for (i, r) in enumerate(eachrow(sm))
                is_pos = r.team_r_ortg_mean >= 0
                yp = is_pos ? r.team_r_ortg_mean + 1.96 * r.team_r_ortg_se + 0.14 : r.team_r_ortg_mean - 1.96 * r.team_r_ortg_se - 0.14
                aln = is_pos ? (:center, :bottom) : (:center, :top)
                text!(
                    ax2,
                    Float64(i),
                    yp;
                    text = "W%: $(round(100 * r.team_w_pct_mean; digits=1))%\n(n=$(r.n_player_seasons))",
                    align = aln,
                    fontsize = 17,
                    color = PALETTE.slate,
                )
            end
            tick_lbls = [replace(a, " " => "\n") for a in sm.archetype]
            ax2.xticks = (xs, tick_lbls)
        end

        return fig
    end
end

"""
    plot_four_factors_forest(ff_table; size=(1220, 700)) -> Figure

Standardized fixed-effects forest plot (1-SD predictor change with 95% CIs) across
offensive efficiency, Four Factors, assist rate, and winning percentage.
"""
function Basketball.Possession.plot_four_factors_forest(
    ff_table::DataFrame;
    size::Tuple{Int, Int} = (1220, 700),
)
    term_labels = [
        ("z_top1_top_pg", "Primary TOP (1 SD)", PALETTE.vermilion),
        ("z_top1_sec_per_touch", "Sec / Touch (1 SD)", PALETTE.amber),
        ("z_team_passes_pg", "Team Passes (1 SD)", PALETTE.cobalt),
        ("z_team_dist_off_pg", "Off. Distance (1 SD)", PALETTE.teal),
    ]
    outcome_specs = [
        ("r_ortg", "rORtg (pts/100)"),
        ("r_efg", "Rel. eFG (%)"),
        ("r_tov", "Rel. TOV (%, lower=better)"),
        ("r_fta_rate", "Rel. FTA Rate (%)"),
        ("r_ast_pct", "Rel. AST (%)"),
        ("w_pct_100", "Win Pct (%)"),
    ]

    with_theme(_possession_theme()) do
        fig = Figure(size = size, figure_padding = 22)
        colgap!(fig.layout, 28)
        rowgap!(fig.layout, 24)
        Label(
            fig[0, 1:3],
            "Standardized Effects of Possession & Ball-Movement (Controlling for Star Talent)";
            fontsize = 21,
            font = :bold,
            halign = :left,
        )

        for (idx, (out_col, out_title)) in enumerate(outcome_specs)
            row_i = cld(idx, 3)
            col_i = mod1(idx, 3)
            ax = Axis(
                fig[row_i, col_i];
                title = out_title,
                xlabel = "Std. Effect (95% CI)",
            )
            vlines!(ax, [0.0]; color = PALETTE.slate, linestyle = :dash, linewidth = 1.5)

            sub = filter(r -> r.outcome == out_col, ff_table)
            y_positions = Float64[]
            y_names = String[]
            n_terms = length(term_labels)
            for (t_i, (t_key, t_lbl, t_col)) in enumerate(term_labels)
                y = Float64(n_terms - t_i + 1)
                push!(y_positions, y)
                push!(y_names, t_lbl)
                row = filter(r -> r.term == t_key, sub)
                if nrow(row) > 0
                    est = row.estimate[1]
                    lo = row.ci_low[1]
                    hi = row.ci_high[1]
                    lines!(ax, [lo, hi], [y, y]; color = t_col, linewidth = 3.2)
                    scatter!(ax, [est], [y]; color = t_col, markersize = 11)
                end
            end
            ax.yticks = (y_positions, y_names)
            if col_i > 1
                ax.yticklabelsvisible = false
            end
        end

        return fig
    end
end

"""
    plot_playoff_translation(paired_panel; size=(1180, 540)) -> Figure

Two-panel playoff translation analysis: (A) Regular Season `top1_top_pg` vs. Playoff
relative offensive retention (`po_r_ortg_delta`), and (B) paired Regular Season vs.
Playoffs rORtg across dominance tiers with Conf Finals and Championship rates.
"""
function Basketball.Possession.plot_playoff_translation(
    paired_panel::DataFrame;
    size::Tuple{Int, Int} = (1180, 540),
)
    tiers = playoff_dropoff_by_tier(paired_panel; n_bins = 3)

    with_theme(_possession_theme()) do
        fig = Figure(size = size, figure_padding = 22)
        colgap!(fig.layout, 30)

        ax1 = Axis(
            fig[1, 1];
            title = "A. RS Dominance vs. Playoff Retention",
            subtitle = "Change in rORtg from Regular Season to Playoffs",
            xlabel = "Regular Season Primary Handler TOP (min/game)",
            ylabel = "Playoff rORtg Delta (pts/100)",
        )
        hlines!(ax1, [0.0]; color = PALETTE.muted, linestyle = :dot, linewidth = 1.4)

        others = filter(r -> !r.made_conf_finals, paired_panel)
        cf = filter(r -> r.made_conf_finals && !r.won_title, paired_panel)
        ch = filter(r -> r.won_title, paired_panel)

        nrow(others) > 0 && scatter!(ax1, others.rs_top1_top_pg, others.po_r_ortg_delta; color = (PALETTE.muted, 0.55), markersize = 8, label = "1st/2nd Round")
        nrow(cf) > 0 && scatter!(ax1, cf.rs_top1_top_pg, cf.po_r_ortg_delta; color = (PALETTE.cobalt, 0.85), markersize = 9.5, label = "Conf Finals / Finals")
        nrow(ch) > 0 && scatter!(ax1, ch.rs_top1_top_pg, ch.po_r_ortg_delta; marker = :star5, color = PALETTE.amber, strokecolor = :black, strokewidth = 1.1, markersize = 16.5, label = "Champion")

        if nrow(paired_panel) >= 6
            xs = Float64.(paired_panel.rs_top1_top_pg)
            ys = Float64.(paired_panel.po_r_ortg_delta)
            X = hcat(ones(length(xs)), xs)
            b = X \ ys
            xgrid = collect(range(minimum(xs), maximum(xs); length = 50))
            lines!(ax1, xgrid, b[1] .+ b[2] .* xgrid; color = PALETTE.vermilion, linewidth = 2.8, linestyle = :dash, label = "Linear trend")
        end
        axislegend(ax1; position = :lb)

        ax2 = Axis(
            fig[1, 2];
            title = "B. RS vs. Playoff rORtg by Dominance Tier",
            subtitle = "RS-to-Playoff shift & advancement rates",
            xlabel = "Regular-Season Dominance Tertile",
            ylabel = "Relative Offensive Rating (rORtg)",
        )
        hlines!(ax2, [0.0]; color = PALETTE.muted, linestyle = :dot, linewidth = 1.4)
        if nrow(tiers) > 0
            xs = collect(1:nrow(tiers))
            for (i, r) in enumerate(eachrow(tiers))
                lines!(ax2, [Float64(i), Float64(i)], [r.rs_r_ortg_mean, r.po_r_ortg_mean]; color = PALETTE.slate, linewidth = 2.8)
            end
            scatter!(ax2, Float64.(xs), tiers.rs_r_ortg_mean; color = PALETTE.cobalt, markersize = 13, label = "Regular Season rORtg")
            scatter!(ax2, Float64.(xs), tiers.po_r_ortg_mean; color = PALETTE.vermilion, markersize = 13, label = "Playoff rORtg")

            y_min = min(minimum(tiers.rs_r_ortg_mean), minimum(tiers.po_r_ortg_mean))
            y_max = max(maximum(tiers.rs_r_ortg_mean), maximum(tiers.po_r_ortg_mean))
            xlims!(ax2, 0.42, nrow(tiers) + 0.58)
            ylims!(ax2, y_min - 0.65, y_max + 1.40)

            for (i, r) in enumerate(eachrow(tiers))
                top_y = max(r.rs_r_ortg_mean, r.po_r_ortg_mean) + 0.18
                text!(
                    ax2,
                    Float64(i),
                    top_y;
                    text = "CF: $(round(Int, 100 * r.conf_finals_rate))%\nTitles: $(round(Int, 100 * r.champion_rate))%",
                    align = (:center, :bottom),
                    fontsize = 17,
                    color = PALETTE.slate,
                )
            end
            short_ticks = nrow(tiers) == 3 ? ["Low\nDominance", "Moderate\nDominance", "High Dominance\n(Heliocentric)"] : tiers.tier_label
            ax2.xticks = (xs, short_ticks)
            axislegend(ax2; position = :rb)
        end

        return fig
    end
end

"""
    plot_within_star_trajectories(player_panel, rs_panel, within_res; size=(1180, 540)) -> Figure

Two-panel longitudinal view: (A) Franchise style transitions (Warriors, Mavericks, Nuggets)
tracing `top1_top_pg` vs. `r_ortg`, and (B) Mundlak within-player effect (`top_within`)
showing whether year-to-year changes in the same star's possession time shift team `r_ortg`.
"""
function Basketball.Possession.plot_within_star_trajectories(
    player_panel::DataFrame,
    rs_panel::DataFrame,
    within_res::PossessionModelResult;
    size::Tuple{Int, Int} = (1180, 540),
)
    cases = extract_case_studies(rs_panel, DataFrame(), player_panel)

    with_theme(_possession_theme()) do
        fig = Figure(size = size, figure_padding = 22)
        colgap!(fig.layout, 30)

        ax1 = Axis(
            fig[1, 1];
            title = "A. Franchise Style Transitions Over Time",
            subtitle = "Warriors (14–19), Mavericks (20–26), Nuggets (18–26)",
            xlabel = "Primary Handler TOP (min/game)",
            ylabel = "Team Relative Offensive Rating (rORtg)",
        )
        hlines!(ax1, [0.0]; color = PALETTE.muted, linestyle = :dot, linewidth = 1.4)

        series_specs = [
            (cases.warriors_transition, "GSW (14–19)", PALETTE.cobalt, (0.14, -0.15), (:left, :top), (-0.12, 0.28), (:right, :bottom)),
            (cases.mavs_transition, "DAL (20–26)", PALETTE.vermilion, (0.14, 0.14), (:left, :bottom), (0.16, 0.0), (:left, :center)),
            (cases.nuggets_transition, "DEN (18–26)", PALETTE.teal, (-0.14, 0.25), (:right, :bottom), (0.12, 0.28), (:left, :bottom)),
        ]
        plotted_any = false
        xs_all = Float64[]
        ys_all = Float64[]
        for (sub, lbl, col, s_off, s_aln, e_off, e_aln) in series_specs
            if nrow(sub) >= 2
                plotted_any = true
                append!(xs_all, sub.top1_top_pg)
                append!(ys_all, sub.r_ortg)
                lines!(ax1, sub.top1_top_pg, sub.r_ortg; color = col, linewidth = 2.8, label = lbl)
                scatter!(ax1, sub.top1_top_pg, sub.r_ortg; color = col, markersize = 9)
                text!(
                    ax1,
                    sub.top1_top_pg[1] + s_off[1],
                    sub.r_ortg[1] + s_off[2];
                    text = "'$(lpad(mod(sub.season[1], 100), 2, '0'))",
                    fontsize = 17.5,
                    font = :bold,
                    color = col,
                    align = s_aln,
                )
                text!(
                    ax1,
                    sub.top1_top_pg[end] + e_off[1],
                    sub.r_ortg[end] + e_off[2];
                    text = "'$(lpad(mod(sub.season[end], 100), 2, '0'))",
                    fontsize = 17.5,
                    font = :bold,
                    color = col,
                    align = e_aln,
                )
            end
        end
        if !plotted_any
            top_teams = first(unique(rs_panel.team_abbreviation), min(3, length(unique(rs_panel.team_abbreviation))))
            for (idx, abbr) in enumerate(top_teams)
                sub = sort(filter(r -> r.team_abbreviation == abbr, rs_panel), :season)
                col = PALETTE_LIST[mod1(idx, length(PALETTE_LIST))]
                lines!(ax1, sub.top1_top_pg, sub.r_ortg; color = col, linewidth = 2.6, label = abbr)
                scatter!(ax1, sub.top1_top_pg, sub.r_ortg; color = col, markersize = 8)
            end
        elseif !isempty(xs_all)
            xmin, xmax = extrema(xs_all)
            ymin, ymax = extrema(ys_all)
            xlims!(ax1, xmin - 0.65, xmax + 0.65)
            ylims!(ax1, ymin - 1.0, ymax + 1.1)
        end
        axislegend(ax1; position = :rb)

        ax2 = Axis(
            fig[1, 2];
            title = "B. Within-Player Slope (Mundlak LMM)",
            subtitle = "Year-to-year change in same star's TOP vs. rORtg",
            xlabel = "Within-Star TOP Deviation (min/game vs. career mean)",
            ylabel = "Team rORtg Deviation (vs. player mean)",
        )
        hlines!(ax2, [0.0]; color = PALETTE.muted, linestyle = :dot, linewidth = 1.4)
        vlines!(ax2, [0.0]; color = PALETTE.muted, linestyle = :dot, linewidth = 1.4)

        wp = DataFrame(within_res.panel; copycols = true)
        if nrow(wp) > 0
            pm = combine(groupby(wp, :player_id), :team_r_ortg => mean => :mean_ortg)
            wp = leftjoin(wp, pm; on = :player_id)
            y_dev = wp.team_r_ortg .- wp.mean_ortg
            scatter!(ax2, wp.top_within, y_dev; color = (PALETTE.cobalt, 0.35), markersize = 7.5, label = "Player-seasons")

            fe = fixed_effects_table(within_res)
            row_w = filter(r -> r.term == "top_within", fe)
            if nrow(row_w) > 0
                b = row_w.estimate[1]
                lo = row_w.ci_low[1]
                hi = row_w.ci_high[1]
                pv = row_w.p_value[1]
                p_str = pv < 0.001 ? "p < 0.001" : "p = $(round(pv; digits=3))"
                xgrid = collect(range(minimum(wp.top_within), maximum(wp.top_within); length = 50))
                band!(ax2, xgrid, lo .* xgrid, hi .* xgrid; color = (PALETTE.vermilion, 0.18))
                lines!(
                    ax2,
                    xgrid,
                    b .* xgrid;
                    color = PALETTE.vermilion,
                    linewidth = 3.0,
                    label = "Within slope = $(round(b; digits=2)) ($p_str)",
                )
            end
            axislegend(ax2; position = :lt)
        end

        return fig
    end
end

"""
    plot_concentration_vs_winning(rs_panel, paired_panel; size=(1180, 540)) -> Figure

Two-panel figure examining team-wide ball-handler diversity (`eff_handlers = 1 / HHI`)
against Regular Season win% (left) and possession concentration (`top_hhi`) by Playoff
Round reached (right).
"""
function Basketball.Possession.plot_concentration_vs_winning(
    rs_panel::DataFrame,
    paired_panel::DataFrame;
    size::Tuple{Int, Int} = (1180, 540),
)
    bins = style_bin_summary(rs_panel; by_col = :eff_handlers, n_bins = 4)

    with_theme(_possession_theme()) do
        fig = Figure(size = size, figure_padding = 22)
        colgap!(fig.layout, 30)

        ax1 = Axis(
            fig[1, 1];
            title = "A. Effective Ball-Handlers vs. Win%",
            subtitle = "Effective handlers = 1 / HHI across roster TOP",
            xlabel = "Effective Number of Ball-Handlers (1 / HHI)",
            ylabel = "Regular Season Win%",
            ytickformat = _format_pct_int,
        )
        hlines!(ax1, [0.5]; color = PALETTE.muted, linestyle = :dot, linewidth = 1.4)
        scatter!(ax1, rs_panel.eff_handlers, rs_panel.w_pct; color = (PALETTE.cobalt, 0.28), markersize = 7.5)
        if nrow(bins) > 0
            lines!(ax1, bins.metric_mean, bins.w_pct_mean; color = PALETTE.vermilion, linewidth = 3.0, label = "Quartile mean")
            scatter!(ax1, bins.metric_mean, bins.w_pct_mean; color = PALETTE.vermilion, markersize = 11.5)
            axislegend(ax1; position = :rt)
        end

        ax2 = Axis(
            fig[1, 2];
            title = "B. Possession HHI by Playoff Round",
            subtitle = "Mean (±95% CI) & teams by playoff round",
            xlabel = "Playoff Round Reached",
            ylabel = "RS Possession HHI (higher = concentrated)",
        )
        round_order = [
            ("1st Round", "1st\nRound"),
            ("2nd Round", "2nd\nRound"),
            ("Conf Finals", "Conf\nFinals"),
            ("Finals", "Finals"),
            ("Champion", "Champion"),
        ]
        xs_ticks = Int[]
        lbls_ticks = String[]
        for (i, (rlbl, short_lbl)) in enumerate(round_order)
            sub = filter(r -> r.po_round == rlbl, paired_panel)
            nrow(sub) == 0 && continue
            push!(xs_ticks, i)
            push!(lbls_ticks, short_lbl)
            jitter = [(mod(j * 37, 11) - 5) * 0.025 for j in 1:nrow(sub)]
            col = rlbl == "Champion" ? PALETTE.amber : (rlbl in ("Finals", "Conf Finals") ? PALETTE.cobalt : PALETTE.muted)
            scatter!(ax2, Float64(i) .+ jitter, sub.rs_top_hhi; color = (col, 0.65), markersize = 8)
            mu = mean(sub.rs_top_hhi)
            se = nrow(sub) > 1 ? std(sub.rs_top_hhi) / sqrt(nrow(sub)) : 0.0
            errorbars!(ax2, [Float64(i)], [mu], [1.96 * se]; color = PALETTE.slate, whiskerwidth = 10, linewidth = 2.4)
            scatter!(ax2, [Float64(i)], [mu]; color = PALETTE.slate, markersize = 11)
        end
        if !isempty(xs_ticks)
            ax2.xticks = (xs_ticks, lbls_ticks)
        end

        return fig
    end
end
