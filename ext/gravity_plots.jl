# Publication-quality CairoMakie / Makie figures for Topic 6: Basketball.Gravity

function _gravity_theme()
    return merge(
        Theme(
            fontsize = 16.5,
            Axis = (
                titlesize = 18.0,
                subtitlesize = 13.0,
                xlabelsize = 15.0,
                ylabelsize = 15.0,
                xticklabelsize = 13.5,
                yticklabelsize = 13.5,
            ),
            Legend = (
                labelsize = 12.5,
                titlesize = 13.5,
                framevisible = true,
                framecolor = (:white, 0.0),
                backgroundcolor = (:white, 0.90),
                padding = (6, 6, 4, 4),
            ),
        ),
        basketball_theme(),
    )
end

function _grav_arch_color(arch::AbstractString)
    arch == "Dual-Threat High-Gravity Hub" && return PALETTE.vermilion
    arch == "Off-Ball Shooter Gravity" && return PALETTE.amber
    arch == "4v3 Playmaking Void" && return PALETTE.teal
    arch == "Rim-Running/Defensive Void" && return PALETTE.cobalt
    return PALETTE.muted
end

"""
    plot_gravity_quadrant(player_panel; size=(1240, 560)) -> Figure
"""
function Basketball.Gravity.plot_gravity_quadrant(
    player_panel::DataFrame;
    size::Tuple{Int, Int} = (1240, 560),
)
    with_theme(_gravity_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 30)

        reg = player_panel[player_panel.season_type .== "regular", :]
        obs = reg[reg.gravity_observed .== true, :]

        # Panel A: On-Ball vs Off-Ball Perimeter Gravity Quadrant (2025-26 & 2026-27)
        ax1 = Axis(
            fig[1, 1];
            title = "A. On-Ball vs. Off-Ball Perimeter Gravity (League Avg = 0)",
            subtitle = "Official NBA×AWS Gravity — Qualified Regular-Season Players (2025–26 & 2026–27)",
            xlabel = "On-Ball Perimeter Gravity Score",
            ylabel = "Off-Ball Perimeter Gravity Score",
        )
        hlines!(ax1, [0.0]; color = PALETTE.muted, linestyle = :dash, linewidth = 1.4)
        vlines!(ax1, [0.0]; color = PALETTE.muted, linestyle = :dash, linewidth = 1.4)

        arch_order = (
            "Dual-Threat High-Gravity Hub",
            "Off-Ball Shooter Gravity",
            "Neutral Spacer",
            "4v3 Playmaking Void",
            "Rim-Running/Defensive Void",
        )
        for arch in arch_order
            sub = obs[obs.archetype .== arch, :]
            isempty(sub) && continue
            col = _grav_arch_color(arch)
            alpha = arch == "Neutral Spacer" ? 0.35 : 0.78
            ms = arch == "Neutral Spacer" ? 7.5 : 10.5
            scatter!(
                ax1,
                sub.on_ball_perim_eff,
                sub.off_ball_perim_eff;
                color = (col, alpha),
                markersize = ms,
                label = arch,
            )
        end

        # Label representative stars/voids (one row per player_id, preferring 2026)
        label_targets = [
            ("1628983", "SGA", (:left, :bottom), (0.6, 0.6)),
            ("1629029", "Luka", (:left, :top), (0.7, -0.6)),
            ("201142", "KD", (:right, :bottom), (-0.7, 0.5)),
            ("1630162", "Edwards", (:right, :bottom), (-0.6, 0.6)),
            ("202691", "Klay", (:right, :bottom), (-0.8, 0.5)),
            ("1629130", "D. Robinson", (:right, :top), (-0.6, -0.6)),
            ("203110", "Draymond", (:right, :bottom), (-0.6, 0.5)),
            ("203497", "Gobert", (:left, :top), (0.6, -0.5)),
            ("1641708", "Amen T.", (:left, :top), (0.6, -0.6)),
        ]
        for (pid, lbl, aln, off) in label_targets
            cand = obs[obs.player_id .== pid, :]
            isempty(cand) && continue
            sort!(cand, :season)
            r = cand[1, :]
            text!(
                ax1,
                r.on_ball_perim_eff + off[1],
                r.off_ball_perim_eff + off[2];
                text = lbl,
                align = aln,
                fontsize = 11.5,
                color = PALETTE.slate,
            )
        end
        axislegend(ax1; position = :lt)

        # Panel B: Negative Gravity Dichotomy — 4v3 Playmaking Void vs Rim/Defensive Void
        ax2 = Axis(
            fig[1, 2];
            title = "B. The Negative-Gravity Dichotomy (Gravity < 0)",
            subtitle = "Negative-gravity players split into 4v3 playmaking hubs (Draymond) vs. rim specialists",
            xlabel = "Potential Assists per 36 Minutes",
            ylabel = "Official Total Gravity Score",
        )
        hlines!(ax2, [0.0]; color = PALETTE.muted, linestyle = :dash, linewidth = 1.4)
        neg = obs[obs.gravity_eff .< 0.0, :]
        if nrow(neg) > 0
            pm = neg[neg.potential_ast_per36 .>= 6.0, :]
            nonpm = neg[neg.potential_ast_per36 .< 6.0, :]
            !isempty(nonpm) && scatter!(
                ax2,
                nonpm.potential_ast_per36,
                nonpm.gravity_eff;
                color = (PALETTE.cobalt, 0.72),
                markersize = 10.5,
                label = "Rim / Defensive Void (Pot. AST < 6)",
            )
            !isempty(pm) && scatter!(
                ax2,
                pm.potential_ast_per36,
                pm.gravity_eff;
                color = (PALETTE.teal, 0.88),
                markersize = 13.0,
                strokecolor = :black,
                strokewidth = 0.8,
                label = "4v3 Playmaking Void (Pot. AST >= 6)",
            )
            vlines!(ax2, [6.0]; color = PALETTE.teal, linestyle = :dot, linewidth = 1.6)
            for (pid, lbl) in (("203110", "Draymond"), ("203497", "Gobert"), ("1641708", "Amen T."), ("1641709", "Ausar T."))
                cand = neg[neg.player_id .== pid, :]
                isempty(cand) && continue
                sort!(cand, :season)
                r = cand[1, :]
                text!(
                    ax2,
                    r.potential_ast_per36 + 0.25,
                    r.gravity_eff + 0.35;
                    text = lbl,
                    align = (:left, :bottom),
                    fontsize = 12.0,
                    font = :bold,
                    color = PALETTE.slate,
                )
            end
        end
        axislegend(ax2; position = :rb)

        return fig
    end
end

"""
    plot_playoff_gravity_shift(shift_df; size=(1140, 520)) -> Figure
"""
function Basketball.Gravity.plot_playoff_gravity_shift(
    shift_df::DataFrame;
    size::Tuple{Int, Int} = (1140, 520),
)
    with_theme(_gravity_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 28)

        ax1 = Axis(
            fig[1, 1];
            title = "A. Regular Season vs. Playoffs Total Gravity (2025–26)",
            subtitle = "Points above the 45° diagonal draw heightened defensive distortion in playoffs",
            xlabel = "Regular Season Gravity Score",
            ylabel = "Playoffs Gravity Score",
        )
        if nrow(shift_df) > 0
            lo = min(minimum(shift_df.grav_reg), minimum(shift_df.grav_po)) - 2.0
            hi = max(maximum(shift_df.grav_reg), maximum(shift_df.grav_po)) + 2.0
            lines!(ax1, [lo, hi], [lo, hi]; color = PALETTE.muted, linestyle = :dash, linewidth = 1.6, label = "No Shift (y = x)")
            hlines!(ax1, [0.0]; color = PALETTE.grid, linewidth = 1.2)
            vlines!(ax1, [0.0]; color = PALETTE.grid, linewidth = 1.2)
            cols = [(d >= 0 ? PALETTE.vermilion : PALETTE.cobalt, 0.80) for d in shift_df.delta_total]
            scatter!(ax1, shift_df.grav_reg, shift_df.grav_po; color = cols, markersize = 11.5)

            playoff_labels = [
                ("1628983", "SGA", (:right, :bottom), (-0.5, 0.4)),
                ("1630162", "Edwards", (:left, :bottom), (0.5, 0.3)),
                ("1629130", "D. Robinson", (:right, :bottom), (-0.6, 0.5)),
                ("1626164", "Booker", (:left, :top), (0.6, -0.4)),
                ("1628379", "Kennard", (:right, :bottom), (-0.5, 0.4)),
                ("203497", "Gobert", (:left, :center), (0.5, 0.0)),
            ]
            for (pid, lbl, aln, off) in playoff_labels
                cand = shift_df[shift_df.player_id .== pid, :]
                isempty(cand) && continue
                r = cand[1, :]
                text!(
                    ax1,
                    r.grav_reg + off[1],
                    r.grav_po + off[2];
                    text = lbl,
                    align = aln,
                    fontsize = 11.5,
                    color = PALETTE.slate,
                )
            end
            xlims!(ax1, lo, hi + 1.5)
            ylims!(ax1, lo, hi + 1.5)
        end

        # Panel B: Top Playoff Gravity Risers (Regular -> Playoffs dumbbell)
        ax2 = Axis(
            fig[1, 2];
            title = "B. Largest Regular-to-Playoffs Gravity Shifts",
            subtitle = "Top qualified playoff performers ranked by playoff gravity score",
            xlabel = "Official NBA×AWS Gravity Score",
            ylabel = "",
        )
        if nrow(shift_df) > 0
            sub = first(sort(shift_df, :grav_po; rev = true), min(10, nrow(shift_df)))
            k = nrow(sub)
            ys = collect(k:-1:1)
            for (idx, r) in enumerate(eachrow(sub))
                y = ys[idx]
                lines!(ax2, [r.grav_reg, r.grav_po], [y, y]; color = PALETTE.muted, linewidth = 2.6)
            end
            scatter!(ax2, sub.grav_reg, ys; color = PALETTE.cobalt, markersize = 11.0, label = "Regular Season")
            scatter!(ax2, sub.grav_po, ys; color = PALETTE.vermilion, markersize = 12.0, label = "Playoffs")
            ax2.yticks = (ys, [String(r.player_name) * " (" * String(r.team_abbreviation) * ")" for r in eachrow(sub)])
            axislegend(ax2; position = :rb)
        end

        return fig
    end
end

"""
    plot_shot_quality_pressure(sq_res; size=(1200, 540)) -> Figure
"""
function Basketball.Gravity.plot_shot_quality_pressure(
    sq_res;
    size::Tuple{Int, Int} = (1200, 540),
)
    with_theme(_gravity_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 28)
        df = sq_res.data
        df3 = sq_res.data_3pt

        # Panel A: Defender Pressure Score vs 3PT Expected Shot Quality (eliminates rim-dunk confounding)
        ax1 = Axis(
            fig[1, 1];
            title = "A. Defender Pressure Compresses 3PT Shot Quality",
            subtitle = "Within 3-pointers, higher NBA×AWS defender pressure lowers expected x3P%",
            xlabel = "Average Defender Pressure Score",
            ylabel = "Expected 3PT Shot Quality (x3P%)",
        )
        if nrow(df3) > 0
            sz = clamp.(sqrt.(df3.sq_fg3a) .* 0.65, 6.0, 20.0)
            scatter!(
                ax1,
                df3.avg_defender_pressure_score,
                100.0 .* df3.avg_shot_quality_3pt;
                color = (PALETTE.cobalt, 0.55),
                markersize = sz,
                label = "NBA Qualified 3PT Shooters",
            )
            xs = range(minimum(df3.avg_defender_pressure_score), maximum(df3.avg_defender_pressure_score); length = 50)
            ys = 100.0 .* (sq_res.biv_3pt_intercept .+ sq_res.biv_3pt_slope .* xs)
            lines!(ax1, xs, ys; color = PALETTE.vermilion, linewidth = 2.8, label = "3PA-Weighted Fit")

            curry = df3[df3.player_id .== "201939", :]
            if nrow(curry) > 0
                c = curry[1, :]
                scatter!(
                    ax1,
                    [c.avg_defender_pressure_score],
                    [100.0 * c.avg_shot_quality_3pt];
                    color = PALETTE.vermilion,
                    marker = :star5,
                    markersize = 20,
                    strokecolor = :black,
                    strokewidth = 1.2,
                    label = "Stephen Curry (2025–26)",
                )
                text!(
                    ax1,
                    c.avg_defender_pressure_score - 0.005,
                    100.0 * c.avg_shot_quality_3pt - 0.5;
                    text = "Curry (2025–26)",
                    align = (:right, :top),
                    fontsize = 12.0,
                    font = :bold,
                    color = PALETTE.vermilion,
                )
            end
            axislegend(ax1; position = :rt)
        end

        # Panel B: Tough-Shot Resilience (Defender Pressure vs FG% Above Expected)
        ax2 = Axis(
            fig[1, 2];
            title = "B. Tough-Shot Resilience Under Heavy Pressure",
            subtitle = "FG% above expected vs. defender pressure (color = Effective Gravity)",
            xlabel = "Average Defender Pressure Score",
            ylabel = "FG% Above Expected (percentage points)",
        )
        hlines!(ax2, [0.0]; color = PALETTE.muted, linestyle = :dash, linewidth = 1.4)
        if nrow(df) > 0
            sc = scatter!(
                ax2,
                df.avg_defender_pressure_score,
                100.0 .* df.fg_pct_above_expected;
                color = df.gravity_eff,
                colormap = :RdBu,
                colorrange = (-12.0, 18.0),
                markersize = 10.5,
            )
            Colorbar(fig[1, 3], sc; label = "Effective Gravity Score", width = 14)

            curry = df[df.player_id .== "201939", :]
            if nrow(curry) > 0
                c = curry[1, :]
                scatter!(
                    ax2,
                    [c.avg_defender_pressure_score],
                    [100.0 * c.fg_pct_above_expected];
                    color = PALETTE.vermilion,
                    marker = :star5,
                    markersize = 20,
                    strokecolor = :black,
                    strokewidth = 1.2,
                )
                text!(
                    ax2,
                    c.avg_defender_pressure_score - 0.004,
                    100.0 * c.fg_pct_above_expected + 0.6;
                    text = "Curry",
                    align = (:right, :bottom),
                    fontsize = 12.5,
                    font = :bold,
                    color = PALETTE.vermilion,
                )
            end
            # Annotate top 3 high-gravity stars
            top_stars = first(sort(df[df.gravity_eff .> 12.0, :], :gravity_eff; rev = true), 3)
            for r in eachrow(top_stars)
                r.player_id == "201939" && continue
                text!(
                    ax2,
                    r.avg_defender_pressure_score + 0.003,
                    100.0 * r.fg_pct_above_expected + 0.4;
                    text = split(String(r.player_name))[end],
                    align = (:left, :bottom),
                    fontsize = 11.5,
                    color = PALETTE.slate,
                )
            end
        end

        return fig
    end
end

"""
    plot_lineup_gravity_paradox(lineup_res, duo_df; size=(1220, 540)) -> Figure
"""
function Basketball.Gravity.plot_lineup_gravity_paradox(
    lineup_res,
    duo_df::DataFrame;
    size::Tuple{Int, Int} = (1220, 540),
)
    with_theme(_gravity_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 30)

        # Panel A: 5-Man Lineup Offensive Rating across Gravity × Negative-Void Regimes
        ax1 = Axis(
            fig[1, 1];
            title = "A. 5-Man Lineup ORtg by Gravity × Playmaking Void",
            subtitle = "Possession-weighted offensive rating across 2025–26 & 2026–27 5-man units",
            xlabel = "Offensive Rating (pts / 100 poss)",
            ylabel = "",
        )
        reg_tbl = lineup_res.regime_summary
        if nrow(reg_tbl) > 0
            k = nrow(reg_tbl)
            ys = collect(k:-1:1)
            cols = [
                occursin("4v3 Playmaking", String(r.regime)) ? PALETTE.teal :
                (occursin("Rim", String(r.regime)) ? PALETTE.cobalt :
                 (occursin("5-Out", String(r.regime)) ? PALETTE.vermilion : PALETTE.muted))
                for r in eachrow(reg_tbl)
            ]
            barplot!(ax1, ys, reg_tbl.mean_ortg; direction = :x, width = 0.56, color = cols)
            lo_x = min(98.0, minimum(reg_tbl.mean_ortg) - 4.0)
            hi_x = maximum(reg_tbl.mean_ortg) + 8.0
            xlims!(ax1, lo_x, hi_x)
            for (idx, r) in enumerate(eachrow(reg_tbl))
                text!(
                    ax1,
                    r.mean_ortg + 0.4,
                    ys[idx];
                    text = "$(round(r.mean_ortg; digits=1)) (n=$(r.n_lineups))",
                    align = (:left, :center),
                    fontsize = 12.0,
                    color = PALETTE.slate,
                )
            end
            ax1.yticks = (ys, String.(reg_tbl.regime))
        end

        # Panel B: Key 2-Man Pairings (Curry+Draymond, Draymond top pairs, Edwards+Gobert, KD+Amen)
        ax2 = Axis(
            fig[1, 2];
            title = "B. Key 2-Man Pairings (Off Rating)",
            subtitle = "Curry + Draymond vs. non-Curry Draymond & star-void duos",
            xlabel = "2-Man Lineup Offensive Rating (pts / 100 poss)",
            ylabel = "",
        )
        if nrow(duo_df) > 0
            # Select featured duos: GSW top 4 by poss (with Curry+Draymond included), MIN Edwards-Gobert, HOU KD-Amen, OKC SGA top duo
            picks = DataFrame[]
            gsw_c_d = duo_df[occursin.("Curry", duo_df.group_name) .& occursin.("Green", duo_df.group_name), :]
            gsw_d_noc = duo_df[(duo_df.team_abbreviation .== "GSW") .& occursin.("Green", duo_df.group_name) .& .!occursin.("Curry", duo_df.group_name), :]
            min_eg = duo_df[occursin.("Edwards", duo_df.group_name) .& occursin.("Gobert", duo_df.group_name), :]
            hou_ka = duo_df[occursin.("Durant", duo_df.group_name) .& occursin.("Thompson", duo_df.group_name), :]
            okc_top = duo_df[(duo_df.team_abbreviation .== "OKC") .& occursin.("Gilgeous", duo_df.group_name), :]

            !isempty(gsw_c_d) && push!(picks, first(gsw_c_d, 1))
            !isempty(gsw_d_noc) && push!(picks, first(gsw_d_noc, min(2, nrow(gsw_d_noc))))
            !isempty(min_eg) && push!(picks, first(min_eg, 1))
            !isempty(hou_ka) && push!(picks, first(hou_ka, 1))
            !isempty(okc_top) && push!(picks, first(okc_top, 1))

            sub = isempty(picks) ? first(duo_df, min(6, nrow(duo_df))) : vcat(picks...)
            unique!(sub, [:season, :group_id])
            sort!(sub, :off_rating; rev = true)
            sub = first(sub, min(7, nrow(sub)))

            k = nrow(sub)
            ys = collect(k:-1:1)
            cols = [
                occursin("Curry", String(r.group_name)) ? PALETTE.vermilion :
                (occursin("Green", String(r.group_name)) ? PALETTE.teal : PALETTE.cobalt)
                for r in eachrow(sub)
            ]
            barplot!(ax2, ys, sub.off_rating; direction = :x, width = 0.56, color = cols)
            lo_x = min(98.0, minimum(sub.off_rating) - 4.0)
            hi_x = maximum(sub.off_rating) + 10.5
            xlims!(ax2, lo_x, hi_x)
            for (idx, r) in enumerate(eachrow(sub))
                text!(
                    ax2,
                    r.off_rating + 0.4,
                    ys[idx];
                    text = "$(round(r.off_rating; digits=1)) ($(round(Int, r.poss)) poss)",
                    align = (:left, :center),
                    fontsize = 11.5,
                    color = PALETTE.slate,
                )
            end
            ax2.yticks = (ys, ["$(r.group_name) ($(r.season))" for r in eachrow(sub)])
        end

        return fig
    end
end

"""
    plot_game_solo_vs_pass(game_res; size=(1200, 530)) -> Figure
"""
function Basketball.Gravity.plot_game_solo_vs_pass(
    game_res;
    size::Tuple{Int, Int} = (1200, 530),
)
    with_theme(_gravity_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 28)

        reg_tbl = game_res.regime_summary
        df = game_res.data

        # Panel A: League High-Gravity Stars — Solo Scoring vs Balanced vs Pass-Out Games
        ax1 = Axis(
            fig[1, 1];
            title = "A. League Stars: Solo Scoring vs. Pass-Out Games",
            subtitle = "Team ORtg (left bars) & Win % (right bars) across star game-coverage regimes",
            xlabel = "Coverage Proxy Regime",
            ylabel = "Team Offensive Rating / Win %",
        )
        if nrow(reg_tbl) > 0
            order = [
                "Solo Scoring (Single-Cov Proxy)",
                "Balanced Coverage",
                "Pass-Out / Playmaking (Double Proxy)",
            ]
            short_lbls = ["Solo Scoring\n(High FGA / Low AST)", "Balanced\nCoverage", "Pass-Out\n(Low FGA / High AST)"]
            xs = Float64[]
            ortgs = Float64[]
            wins = Float64[]
            kept_lbls = String[]
            for (i, nm) in enumerate(order)
                r = reg_tbl[reg_tbl.game_regime .== nm, :]
                isempty(r) && continue
                push!(xs, Float64(length(xs) + 1))
                push!(ortgs, r.mean_team_ortg[1])
                push!(wins, r.win_pct[1])
                push!(kept_lbls, short_lbls[i])
            end
            if !isempty(xs)
                barplot!(ax1, xs .- 0.17, ortgs; width = 0.30, color = PALETTE.cobalt, label = "Team ORtg (pts/100)")
                barplot!(ax1, xs .+ 0.17, wins; width = 0.30, color = PALETTE.teal, label = "Team Win Rate (%)")
                for i in eachindex(xs)
                    text!(ax1, xs[i] - 0.17, ortgs[i] + 1.5; text = "$(round(ortgs[i]; digits=1))", align = (:center, :bottom), fontsize = 12.0, color = PALETTE.cobalt)
                    text!(ax1, xs[i] + 0.17, wins[i] + 1.5; text = "$(round(wins[i]; digits=1))%", align = (:center, :bottom), fontsize = 12.0, color = PALETTE.teal)
                end
                ax1.xticks = (xs, kept_lbls)
                ylims!(ax1, 0.0, max(145.0, maximum(ortgs) + 25.0))
                axislegend(ax1; position = :rt)
            end
        end

        # Panel B: Star FGA Share vs Team ORtg with Curry highlighted
        ax2 = Axis(
            fig[1, 2];
            title = "B. Star Shot Share vs. Team Offensive Rating",
            subtitle = "Each point is one game (2025–26 & 2026–27); Curry games highlighted",
            xlabel = "Star Share of Team FGA (%)",
            ylabel = "Team Offensive Rating (pts / 100 poss)",
        )
        if nrow(df) > 0
            other = df[df.player_id .!= "201939", :]
            curry = df[df.player_id .== "201939", :]
            !isempty(other) && scatter!(
                ax2,
                100.0 .* other.star_fga_share,
                other.team_ortg;
                color = (PALETTE.muted, 0.32),
                markersize = 7.5,
                label = "Other High-Gravity Stars",
            )
            if !isempty(curry)
                scatter!(
                    ax2,
                    100.0 .* curry.star_fga_share,
                    curry.team_ortg;
                    color = (PALETTE.vermilion, 0.85),
                    markersize = 10.5,
                    strokecolor = :black,
                    strokewidth = 0.7,
                    label = "Stephen Curry (2025–26)",
                )
            end
            # Simple linear trend on all star games
            vx = Float64.(df.star_fga_share)
            vy = Float64.(df.team_ortg)
            vxx = var(vx)
            slope_tr = vxx > 1e-12 ? cov(vx, vy) / vxx : 0.0
            inter_tr = mean(vy) - slope_tr * mean(vx)
            xs = range(minimum(vx), maximum(vx); length = 40)
            ys = inter_tr .+ slope_tr .* xs
            lines!(ax2, 100.0 .* xs, ys; color = PALETTE.cobalt, linewidth = 2.6, label = "Overall Trend")
            axislegend(ax2; position = :rb)
        end

        return fig
    end
end

"""
    plot_coverage_phase_diagram(phase_res, fatigue_df; size=(1240, 560)) -> Figure
"""
function Basketball.Gravity.plot_coverage_phase_diagram(
    phase_res,
    fatigue_df::DataFrame;
    size::Tuple{Int, Int} = (1240, 560),
)
    with_theme(_gravity_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 24)

        xs = phase_res.star_ppp_grid
        ys = phase_res.teammate_4v3_grid
        diff_mat = 100.0 .* phase_res.double_minus_single_mat  # ORtg(Double) - ORtg(Single)

        # Panel A: 2D Optimal Coverage Phase Diagram
        ax1 = Axis(
            fig[1, 1];
            title = "A. Optimal Defensive Coverage Phase Diagram",
            subtitle = "Color = Double-Team minus Single-Coverage ORtg; < 0 favors Hard Double",
            xlabel = "Star Single-Coverage Efficiency (PPP)",
            ylabel = "Teammate 4-on-3 Efficiency When Doubled (PPP)",
        )
        hm = heatmap!(
            ax1,
            xs,
            ys,
            diff_mat;
            colormap = :RdBu,
            colorrange = (-10.0, 10.0),
        )
        contour!(ax1, xs, ys, diff_mat; levels = [0.0], color = :black, linewidth = 2.6, linestyle = :solid)
        Colorbar(fig[1, 2], hm; label = "ORtg(Double) − ORtg(Single)", width = 14)

        arch = phase_res.archetypes
        if nrow(arch) > 0
            scatter!(
                ax1,
                arch.star_ppp_single,
                arch.teammate_4v3_ppp;
                color = :white,
                strokecolor = :black,
                strokewidth = 1.8,
                markersize = 12.5,
            )
            offsets = [
                (-0.005, 0.006, (:right, :bottom)),
                (-0.005, -0.006, (:right, :top)),
                (0.006, -0.005, (:left, :top)),
                (0.006, -0.005, (:left, :top)),
                (0.005, -0.006, (:left, :top)),
                (-0.005, -0.006, (:right, :top)),
            ]
            for (i, r) in enumerate(eachrow(arch))
                dx, dy, aln = offsets[mod1(i, length(offsets))]
                text!(
                    ax1,
                    r.star_ppp_single + dx,
                    r.teammate_4v3_ppp + dy;
                    text = String(r.archetype),
                    align = aln,
                    fontsize = 10.8,
                    font = :bold,
                    color = :black,
                )
            end
        end
        text!(ax1, xs[3], ys[end - 3]; text = "SINGLE COVERAGE\n(Let Star Shoot)", align = (:left, :top), fontsize = 11.5, font = :bold, color = PALETTE.slate)
        text!(ax1, xs[end - 2], ys[3]; text = "HARD DOUBLE-TEAM\n(Force Pass to 4v3)", align = (:right, :bottom), fontsize = 11.5, font = :bold, color = :white)

        # Panel B: 48-Minute Fatigue & Possession Ceiling
        ax2 = Axis(
            fig[1, 3];
            title = "B. The 48-Min Solo Volume & Fatigue Ceiling",
            subtitle = "Can one star shoot a team to death under single coverage?",
            xlabel = "Star Solo Scoring Possessions per Game",
            ylabel = "Team Offensive Rating (pts / 100 poss)",
        )
        if nrow(fatigue_df) > 0
            lines!(ax2, fatigue_df.star_scoring_poss, fatigue_df.team_ortg; color = PALETTE.vermilion, linewidth = 3.0, label = "Implied Team ORtg")
            peak_i = argmax(fatigue_df.team_ortg)
            scatter!(ax2, [fatigue_df.star_scoring_poss[peak_i]], [fatigue_df.team_ortg[peak_i]]; color = PALETTE.vermilion, markersize = 13)
            text!(
                ax2,
                fatigue_df.star_scoring_poss[peak_i] - 0.5,
                fatigue_df.team_ortg[peak_i] + 0.45;
                text = "Peak: $(round(fatigue_df.team_ortg[peak_i]; digits=1)) ORtg (~$(round(Int, fatigue_df.star_expected_pts[peak_i])) pts)",
                align = (:right, :bottom),
                fontsize = 11.5,
                color = PALETTE.slate,
            )
            hlines!(ax2, [114.0]; color = PALETTE.muted, linestyle = :dash, linewidth = 1.4)
            text!(ax2, fatigue_df.star_scoring_poss[1] + 1, 114.2; text = "League Avg ~114", align = (:left, :bottom), fontsize = 11.0, color = PALETTE.muted)
            xlims!(ax2, minimum(fatigue_df.star_scoring_poss) - 1.5, maximum(fatigue_df.star_scoring_poss) + 2.5)
            ylims!(ax2, minimum(fatigue_df.team_ortg) - 1.5, maximum(fatigue_df.team_ortg) + 4.5)
            axislegend(ax2; position = :lb)
        end

        return fig
    end
end

"""
    plot_winprob_variance_mc(mc_df; size=(1180, 530)) -> Figure
"""
function Basketball.Gravity.plot_winprob_variance_mc(
    mc_df::DataFrame;
    size::Tuple{Int, Int} = (1180, 530),
)
    with_theme(_gravity_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 28)

        # Panel A: Defense Win Probability vs Team Quality Differential
        ax1 = Axis(
            fig[1, 1];
            title = "A. Defense Win Probability: Favorite vs. Underdog",
            subtitle = "98-possession Monte Carlo games (x > 0: defense is favorite; x < 0: underdog)",
            xlabel = "Defense Team Net Baseline Advantage (pts / 100 poss)",
            ylabel = "Defense Win Probability (%)",
        )
        vlines!(ax1, [0.0]; color = PALETTE.muted, linestyle = :dash, linewidth = 1.4)
        hlines!(ax1, [50.0]; color = PALETTE.muted, linestyle = :dot, linewidth = 1.4)

        strat_styles = [
            ("Single Coverage (c=0)", PALETTE.cobalt, :solid),
            ("Mixed/Dynamic (c=0.5)", PALETTE.teal, :dash),
            ("Hard Double-Team (c=1)", PALETTE.vermilion, :solid),
        ]
        for (lbl, col, ls) in strat_styles
            sub = sort(mc_df[mc_df.strategy .== lbl, :], :opp_net_diff)
            isempty(sub) && continue
            lines!(ax1, sub.opp_net_diff, sub.defense_win_prob; color = col, linestyle = ls, linewidth = 2.8, label = lbl)
            scatter!(ax1, sub.opp_net_diff, sub.defense_win_prob; color = col, markersize = 8.5)
        end
        axislegend(ax1; position = :lt)

        # Panel B: Scoring Variance & Star 40+ Point Rate
        ax2 = Axis(
            fig[1, 2];
            title = "B. Points Allowed Spread & Star 40+ Pt Explosion Risk",
            subtitle = "Single coverage raises star 40+ pt frequency, but hard doubling inflates game variance",
            xlabel = "Coverage Strategy",
            ylabel = "Value (% or Game SD in pts)",
        )
        summary = combine(
            groupby(mc_df, [:coverage, :strategy]),
            :sd_pts_allowed => mean => :mean_sd,
            :star_40plus_pct => mean => :mean_40plus,
        )
        sort!(summary, :coverage)
        if nrow(summary) > 0
            xs = collect(1.0:nrow(summary))
            barplot!(ax2, xs .- 0.16, summary.mean_sd; width = 0.28, color = PALETTE.cobalt, label = "Opponent Game SD (pts)")
            barplot!(ax2, xs .+ 0.16, summary.mean_40plus; width = 0.28, color = PALETTE.vermilion, label = "Star 40+ Pt Rate (%)")
            for i in 1:nrow(summary)
                text!(ax2, xs[i] - 0.16, summary.mean_sd[i] + 0.5; text = "$(round(summary.mean_sd[i]; digits=1))", align = (:center, :bottom), fontsize = 12.0, color = PALETTE.cobalt)
                text!(ax2, xs[i] + 0.16, summary.mean_40plus[i] + 0.5; text = "$(round(summary.mean_40plus[i]; digits=1))%", align = (:center, :bottom), fontsize = 12.0, color = PALETTE.vermilion)
            end
            short = [s == "Single Coverage (c=0)" ? "Single\n(c = 0)" : (s == "Hard Double-Team (c=1)" ? "Hard Double\n(c = 1)" : "Mixed\n(c = 0.5)") for s in summary.strategy]
            ax2.xticks = (xs, short)
            ylims!(ax2, 0.0, max(28.0, maximum(vcat(summary.mean_sd, summary.mean_40plus)) + 6.0))
            axislegend(ax2; position = :rt)
        end

        return fig
    end
end
