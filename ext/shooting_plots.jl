# Publication-quality CairoMakie / Makie figures for Topic 1: Basketball.Shooting

using Basketball.Shooting:
    ShootingModelResult,
    metric_columns,
    metric_label,
    prepare_shooting_panel,
    naive_career_curve,
    survivorship_strata,
    era_summary,
    marginal_trajectory,
    position_trajectories,
    player_improvement_blups

function _pct_formatter(vals)
    return [string(round(100 * v; digits = 1), "%") for v in vals]
end

"""
    plot_survivorship_illusion(df; metric=:ft, min_attempts=20, max_experience=14,
                               complete_careers_only=false, size=(1040, 440)) -> Figure

Two-panel editorial figure contrasting the naive cross-sectional career curve (left)
against trajectories stratified by total career longevity (right), revealing how
survivorship bias exaggerates apparent late-career shooting improvement.
"""
function Basketball.Shooting.plot_survivorship_illusion(
    df::AbstractDataFrame;
    metric::Symbol = :ft,
    min_attempts::Int = 20,
    max_experience::Int = 14,
    complete_careers_only::Bool = false,
    size::Tuple{Int, Int} = (1040, 440),
)
    mlbl = metric_label(metric)
    naive = naive_career_curve(
        df;
        metric = metric,
        min_attempts = min_attempts,
        max_experience = max_experience,
    )
    strata = survivorship_strata(
        df;
        metric = metric,
        min_attempts = min_attempts,
        max_experience = max_experience,
        complete_careers_only = complete_careers_only,
    )

    with_theme(basketball_theme()) do
        fig = Figure(size = size, figure_padding = 18)

        ax1 = Axis(
            fig[1, 1];
            title = "A. Naive Cross-Sectional $mlbl by Experience",
            subtitle = "Mixes within-player growth with player survival selection",
            xlabel = "NBA Experience (Season)",
            ylabel = mlbl,
            ytickformat = _pct_formatter,
        )

        if nrow(naive) > 0
            xs = Float64.(naive.experience)
            lo = naive.agg_pct .- 1.96 .* naive.agg_se
            hi = naive.agg_pct .+ 1.96 .* naive.agg_se
            band!(ax1, xs, lo, hi; color = (PALETTE.cobalt, 0.20))
            lines!(ax1, xs, naive.agg_pct; color = PALETTE.cobalt, linewidth = 2.6, label = "Attempt-weighted")
            scatter!(ax1, xs, naive.agg_pct; color = PALETTE.cobalt, markersize = 6)
            lines!(
                ax1,
                xs,
                naive.mean_pct;
                color = PALETTE.slate,
                linestyle = :dash,
                linewidth = 1.8,
                label = "Unweighted player mean",
            )
            axislegend(ax1; position = :rb)
        end

        ax2 = Axis(
            fig[1, 2];
            title = "B. Stratified by Career Longevity",
            subtitle = "Every career-length cohort still climbs sharply after Year 1",
            xlabel = "NBA Experience (Season)",
            ylabel = mlbl,
            ytickformat = _pct_formatter,
        )

        tier_colors = [PALETTE.muted, PALETTE.amber, PALETTE.teal, PALETTE.vermilion]
        if nrow(strata) > 0
            tiers = unique(strata.tier)
            for (idx, tlabel) in enumerate(tiers)
                sub = filter(r -> r.tier == tlabel, strata)
                sort!(sub, :experience)
                c = tier_colors[mod1(idx, length(tier_colors))]
                lines!(ax2, Float64.(sub.experience), sub.agg_pct; color = c, linewidth = 2.4, label = tlabel)
                scatter!(ax2, Float64.(sub.experience), sub.agg_pct; color = c, markersize = 5.5)
            end
            axislegend(ax2, "Career Length"; position = :rb)
        end

        return fig
    end
end

"""
    plot_aging_curve(res::ShootingModelResult; factor_res=nothing,
                     baseline_probs=nothing, max_experience=15, size=(780, 480)) -> Figure

Plot fitted within-player shooting trajectories from a Binomial GLMM across representative
rookie skill baselines with 95% confidence ribbons. Optionally overlays non-parametric
year-by-year factor estimates (`factor_res`) anchored to the middle baseline.
"""
function Basketball.Shooting.plot_aging_curve(
    res::ShootingModelResult;
    factor_res::Union{Nothing, ShootingModelResult} = nothing,
    baseline_probs::Union{Nothing, AbstractVector{<:Real}} = nothing,
    max_experience::Int = 15,
    size::Tuple{Int, Int} = (780, 480),
)
    mlbl = metric_label(res.metric)
    probs = if isnothing(baseline_probs)
        res.metric == :ft ? [0.65, 0.75, 0.85] : [0.30, 0.35, 0.40]
    else
        Float64.(baseline_probs)
    end

    traj = marginal_trajectory(res; experiences = 1:max_experience, baseline_probs = probs)
    labels = [string(round(Int, 100 * p), "% Rookie") for p in probs]
    colors = [PALETTE.vermilion, PALETTE.cobalt, PALETTE.teal, PALETTE.mauve]

    with_theme(basketball_theme()) do
        fig = Figure(size = size, figure_padding = 18)
        ax = Axis(
            fig[1, 1];
            title = "Within-Player $mlbl Trajectory (Binomial GLMM)",
            subtitle = "Model-predicted growth for 3 hypothetical Yr-1 baselines (not binned groups); 95% CI",
            xlabel = "NBA Experience (Season)",
            ylabel = "Predicted $mlbl",
            ytickformat = _pct_formatter,
        )

        for (i, lbl) in enumerate(labels)
            sub = filter(r -> r.baseline_label == lbl, traj)
            sort!(sub, :experience)
            c = colors[mod1(i, length(colors))]
            xs = Float64.(sub.experience)
            band!(ax, xs, sub.lower, sub.upper; color = (c, 0.18))
            lines!(ax, xs, sub.prob; color = c, linewidth = 2.6, label = replace(lbl, "Rookie" => "Yr-1 baseline"))
        end

        if !isnothing(factor_res) && factor_res.shape == :factor
            mid_p = probs[cld(length(probs), 2)]
            mid_lbl = string(round(Int, 100 * mid_p), "% Rookie")
            ftraj = marginal_trajectory(factor_res; experiences = 1:max_experience, baseline_probs = [mid_p])
            fsub = filter(r -> r.baseline_label == mid_lbl, ftraj)
            sort!(fsub, :experience)
            scatter!(
                ax,
                Float64.(fsub.experience),
                fsub.prob;
                color = PALETTE.slate,
                markersize = 6.5,
                label = "Yearly factor GLMM (at $(round(Int, 100 * mid_p))%)",
            )
        end

        Legend(fig[1, 2], ax, "Hypothetical Starting Level"; framevisible = false)
        return fig
    end
end

function _delta_pct_formatter(vals)
    return [
        begin
            r = round(v; digits = 0)
            r > 0 ? string("+", Int(r), "%") : string(Int(r), "%")
        end for v in vals
    ]
end

"""
    plot_improvement_heterogeneity(res::ShootingModelResult; highlight_players=String[],
                                   min_career_attempts=400, min_seasons=5,
                                   compare_exp=8, size=(1060, 450)) -> Figure

Two-panel figure quantifying individual heterogeneity from a random-slope Binomial GLMM:
- Panel A: Distribution of Empirical Bayes shrunk Year-1 -> Year-`compare_exp` percentage gains.
- Panel B: Rookie baseline talent vs. career gain scatter colored by position, with notable
  NBA improvers labeled.
"""
function Basketball.Shooting.plot_improvement_heterogeneity(
    res::ShootingModelResult;
    highlight_players::AbstractVector{<:AbstractString} = String[],
    min_career_attempts::Int = 400,
    min_seasons::Int = 5,
    compare_exp::Int = 8,
    size::Tuple{Int, Int} = (1060, 450),
)
    mlbl = metric_label(res.metric)
    blups = player_improvement_blups(res; compare_exp = compare_exp)
    sub = filter(r -> r.total_attempts >= min_career_attempts && r.panel_seasons >= min_seasons, blups)
    if nrow(sub) < 10
        sub = blups
    end

    with_theme(basketball_theme()) do
        fig = Figure(size = size, figure_padding = 18)

        ax1 = Axis(
            fig[1, 1];
            title = "A. Distribution of Career $mlbl Gains",
            subtitle = "Empirical Bayes shrunk change (Year 1 to Year $compare_exp)",
            xlabel = "Implied Career Gain (%)",
            ylabel = "Number of Players",
            xtickformat = _delta_pct_formatter,
        )

        if nrow(sub) > 0
            hist!(ax1, sub.implied_gain_pp; bins = 24, color = (PALETTE.cobalt, 0.72), strokecolor = :white, strokewidth = 0.8)
            vlines!(ax1, [0.0]; color = PALETTE.slate, linestyle = :dash, linewidth = 1.6, label = "No change (0%)")
            mu_gain = mean(sub.implied_gain_pp)
            mu_str = mu_gain > 0 ? "+$(round(mu_gain; digits=1))%" : "$(round(mu_gain; digits=1))%"
            vlines!(ax1, [mu_gain]; color = PALETTE.vermilion, linewidth = 2.2, label = "Mean ($mu_str)")
            axislegend(ax1; position = :rt)
        end

        ax2 = Axis(
            fig[1, 2];
            title = "B. Rookie Baseline vs. Career Gain",
            subtitle = "Shrinkage-adjusted relationship (free of naive regression-to-mean)",
            xlabel = "Implied Rookie $mlbl",
            ylabel = "Implied Career Gain (%)",
            xtickformat = _pct_formatter,
            ytickformat = _delta_pct_formatter,
        )

        pos_colors = Dict(
            "Guard" => PALETTE.cobalt,
            "Forward" => PALETTE.teal,
            "Center" => PALETTE.vermilion,
            "Unknown" => PALETTE.muted,
        )

        if nrow(sub) > 0
            hlines!(ax2, [0.0]; color = PALETTE.grid, linestyle = :dash, linewidth = 1.4)
            for grp in ("Guard", "Forward", "Center", "Unknown")
                gdf = filter(r -> r.position_group == grp, sub)
                nrow(gdf) == 0 && continue
                scatter!(
                    ax2,
                    gdf.implied_y1_pct,
                    gdf.implied_gain_pp;
                    color = (pos_colors[grp], 0.65),
                    markersize = 6.5,
                    label = grp,
                )
            end

            # Annotate highlighted players or top 5 improvers automatically
            to_label = if !isempty(highlight_players)
                hl = Set(String.(highlight_players))
                filter(r -> r.player_name in hl, sub)
            else
                sorted = sort(sub, :implied_gain_pp; rev = true)
                first(sorted, min(5, nrow(sorted)))
            end

            # Sort highlighted players and apply simple repulsion offsets to prevent label overlap
            to_label = sort(to_label, :implied_gain_pp; rev = true)
            y_span = max(maximum(sub.implied_gain_pp) - minimum(sub.implied_gain_pp), 10.0)
            x_span = max(maximum(sub.implied_y1_pct) - minimum(sub.implied_y1_pct), 0.2)
            placed = Tuple{Float64, Float64}[]

            for r in eachrow(to_label)
                px = r.implied_y1_pct
                py = r.implied_gain_pp
                scatter!(
                    ax2,
                    [px],
                    [py];
                    color = PALETTE.slate,
                    markersize = 8.5,
                    strokecolor = :white,
                    strokewidth = 1.2,
                )

                tx = px + 0.015 * x_span
                ty = py
                for _ in 1:6
                    clashed = false
                    for (ox, oy) in placed
                        if abs(tx - ox) < 0.24 * x_span && abs(ty - oy) < 0.055 * y_span
                            ty -= 0.058 * y_span
                            clashed = true
                        end
                    end
                    clashed || break
                end
                push!(placed, (tx, ty))

                if abs(ty - py) > 0.01 * y_span
                    lines!(ax2, [px, tx], [py, ty]; color = (PALETTE.muted, 0.7), linewidth = 0.9)
                end
                text!(
                    ax2,
                    tx,
                    ty;
                    text = r.player_name,
                    align = (:left, :center),
                    fontsize = 9.5,
                    color = PALETTE.slate,
                )
            end
            axislegend(ax2; position = :rt)
        end

        return fig
    end
end

"""
    plot_player_trajectories(df::AbstractDataFrame, res::ShootingModelResult,
                             players::AbstractVector{<:AbstractString};
                             metric=res.metric, max_experience=15, size=(1040, 620)) -> Figure

Small-multiples grid of individual player careers showing raw seasonal shooting percentages
(markers sized by seasonal attempts, with binomial ±1 SE bars) overlaid with the GLMM
shrunk career trajectory.
"""
function Basketball.Shooting.plot_player_trajectories(
    df::AbstractDataFrame,
    res::ShootingModelResult,
    players::AbstractVector{<:AbstractString};
    metric::Symbol = res.metric,
    max_experience::Int = 15,
    size::Tuple{Int, Int} = (1040, 620),
    title::Union{Nothing, AbstractString} = nothing,
)
    mlbl = metric_label(metric)
    panel = prepare_shooting_panel(df; metric = metric, min_attempts = 1, max_experience = max_experience)
    blups = player_improvement_blups(res)
    b0_pop = Basketball.Shooting._grand_intercept(res.model)

    n_p = length(players)
    ncols = min(3, max(1, n_p))
    nrows = cld(max(1, n_p), ncols)
    plot_title = isnothing(title) ?
        "Individual NBA Career $mlbl Trajectories (Raw Seasons vs. GLMM True-Skill Curve)" :
        String(title)

    with_theme(basketball_theme()) do
        fig = Figure(size = size, figure_padding = 18)
        Label(
            fig[0, 1:ncols],
            plot_title;
            fontsize = 16,
            font = :bold,
            halign = :left,
            padding = (0, 0, 6, 0),
        )

        for (idx, pname) in enumerate(players)
            r_idx = cld(idx, ncols)
            c_idx = mod1(idx, ncols)
            sub = filter(r -> r.player_name == pname, panel)
            sort!(sub, :experience)

            ax = Axis(
                fig[r_idx, c_idx];
                title = String(pname),
                xlabel = r_idx == nrows ? "NBA Experience" : "",
                ylabel = c_idx == 1 ? mlbl : "",
                ytickformat = _pct_formatter,
            )

            if nrow(sub) > 0
                xs = Float64.(sub.experience)
                ys = sub.pct
                ses = sqrt.(max.(ys .* (1.0 .- ys) ./ sub.attempts_f, 0.0))
                sizes = clamp.(5.0 .+ 0.7 .* sqrt.(sub.attempts_f), 5.0, 18.0)

                errorbars!(ax, xs, ys, ses; color = (PALETTE.muted, 0.65), linewidth = 1.2)
                scatter!(ax, xs, ys; color = (PALETTE.cobalt, 0.75), markersize = sizes)

                # Overlay GLMM player-specific shrunk trajectory if available
                b_row = filter(r -> r.player_name == pname, blups)
                if nrow(b_row) > 0
                    b0_i = b_row.blup_intercept[1]
                    tot_slope = b_row.total_slope[1]
                    ex_grid = range(minimum(xs), maximum(xs); length = 60)
                    eta_grid = if res.shape == :log
                        (b0_pop + b0_i) .+ tot_slope .* log.(ex_grid)
                    else
                        (b0_pop + b0_i) .+ tot_slope .* (ex_grid .- 1.0)
                    end
                    lines!(ax, collect(ex_grid), logistic.(eta_grid); color = PALETTE.vermilion, linewidth = 2.5)
                end
            end
        end

        return fig
    end
end

"""
    plot_position_comparison(res_ft::ShootingModelResult, res_3p::ShootingModelResult;
                             max_experience=12, size=(1040, 440)) -> Figure

Side-by-side comparison of fitted within-player FT% and 3P% improvement trajectories
across NBA position groups (`Guard`, `Wing`, `Big`).
"""
function Basketball.Shooting.plot_position_comparison(
    res_ft::ShootingModelResult,
    res_3p::ShootingModelResult;
    max_experience::Int = 12,
    size::Tuple{Int, Int} = (1040, 440),
)
    pt_ft = position_trajectories(res_ft; experiences = 1:max_experience)
    pt_3p = position_trajectories(res_3p; experiences = 1:max_experience)

    pos_colors = Dict("Guard" => PALETTE.cobalt, "Forward" => PALETTE.teal, "Center" => PALETTE.vermilion)

    with_theme(basketball_theme()) do
        fig = Figure(size = size, figure_padding = 18)

        ax1 = Axis(
            fig[1, 1];
            title = "A. Free Throw % by Position",
            subtitle = "Pure mechanics trajectory (95% CI)",
            xlabel = "NBA Experience (Season)",
            ylabel = "Predicted FT%",
            ytickformat = _pct_formatter,
        )
        ax2 = Axis(
            fig[1, 2];
            title = "B. Three-Point % by Position",
            subtitle = "Perimeter accuracy trajectory (95% CI)",
            xlabel = "NBA Experience (Season)",
            ylabel = "Predicted 3P%",
            ytickformat = _pct_formatter,
        )

        for (ax, pt) in ((ax1, pt_ft), (ax2, pt_3p))
            for grp in ("Guard", "Forward", "Center")
                sub = filter(r -> r.position_group == grp, pt)
                nrow(sub) == 0 && continue
                sort!(sub, :experience)
                c = pos_colors[grp]
                xs = Float64.(sub.experience)
                band!(ax, xs, sub.lower, sub.upper; color = (c, 0.16))
                lines!(ax, xs, sub.prob; color = c, linewidth = 2.6, label = grp)
            end
            axislegend(ax; position = :rb)
        end

        return fig
    end
end

"""
    plot_era_drift(df::AbstractDataFrame; size=(920, 560)) -> Figure

Two-panel historical trend of NBA league-wide shooting accuracy (`FT%` and `3P%`) and
three-point attempt share (`3PAr`), illustrating why era controls are essential in
longitudinal shooting models.
"""
function Basketball.Shooting.plot_era_drift(
    df::AbstractDataFrame;
    size::Tuple{Int, Int} = (920, 560),
)
    es = era_summary(df)

    with_theme(basketball_theme()) do
        fig = Figure(size = size, figure_padding = 18)

        ax1 = Axis(
            fig[1, 1];
            title = "A. NBA League-Wide Shooting Accuracy Over Time",
            subtitle = "Aggregate regular-season FT% and 3P%",
            ylabel = "Shooting %",
            ytickformat = _pct_formatter,
        )
        if nrow(es) > 0
            xs = Float64.(es.season)
            lines!(ax1, xs, es.ft_pct; color = PALETTE.cobalt, linewidth = 2.6, label = "League FT%")
            scatter!(ax1, xs, es.ft_pct; color = PALETTE.cobalt, markersize = 5)
            lines!(ax1, xs, es.fg3_pct; color = PALETTE.vermilion, linewidth = 2.6, label = "League 3P%")
            scatter!(ax1, xs, es.fg3_pct; color = PALETTE.vermilion, markersize = 5)
            axislegend(ax1; position = :rc)
        end

        ax2 = Axis(
            fig[2, 1];
            title = "B. The Three-Point Revolution (League 3PAr = 3PA / FGA)",
            subtitle = "Share of all NBA field goal attempts taken from beyond the arc",
            xlabel = "NBA Season (Ending Year)",
            ylabel = "3P Attempt Rate",
            ytickformat = _pct_formatter,
        )
        if nrow(es) > 0
            xs = Float64.(es.season)
            band!(ax2, xs, zeros(length(xs)), es.three_par; color = (PALETTE.teal, 0.22))
            lines!(ax2, xs, es.three_par; color = PALETTE.teal, linewidth = 2.6)
            scatter!(ax2, xs, es.three_par; color = PALETTE.teal, markersize = 5)
        end

        return fig
    end
end
