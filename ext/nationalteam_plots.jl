# Publication-quality CairoMakie / Makie figures for Topic 5: Basketball.NationalTeam

function _nationalteam_theme()
    return merge(
        Theme(
            fontsize = 17,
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

"""
    plot_selection_rank_distribution(sel_panel; size=(1220, 540)) -> Figure
"""
function Basketball.NationalTeam.plot_selection_rank_distribution(
    sel_panel::DataFrame;
    size::Tuple{Int, Int} = (1220, 540),
)
    with_theme(_nationalteam_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 32)

        sel = sel_panel[sel_panel.selected .== 1, :]
        positions = ["Guard", "Forward", "Center"]

        # Panel A: CBA VORP_dom within-position rank distribution (Major vs Qualifier)
        ax1 = Axis(
            fig[1, 1];
            title = "A. CBA Within-Position VORP Rank of Selected Players",
            subtitle = "Lower rank = better CBA season; dashed lines mark Top-5 & Top-8 cutoffs",
            xlabel = "Position Group",
            ylabel = "CBA Within-Position Rank (VORP_dom)",
            xticks = (1:3, ["Guard (G)", "Forward (F)", "Center (C)"]),
            yreversed = true,
        )
        for (i, pos) in enumerate(positions)
            for (j, (ev, offset, col, lbl)) in enumerate((
                ("Major", -0.17, PALETTE.vermilion, "Major Tournament"),
                ("Qualifier", 0.17, PALETTE.cobalt, "FIBA Qualifier"),
            ))
                sub = sel[(sel.position_group .== pos) .& (sel.event_class .== ev), :]
                isempty(sub) && continue
                ranks = Float64.(sub.rank_vorp)
                xs = fill(Float64(i) + offset, length(ranks)) .+ (collect(1:length(ranks)) .- (length(ranks) + 1) / 2) .* 0.015
                scatter!(ax1, xs, ranks; color = (col, 0.65), markersize = 8.5, label = i == 1 ? lbl : nothing)
                med = median(ranks)
                q25, q75 = quantile(ranks, 0.25), quantile(ranks, 0.75)
                lines!(ax1, [i + offset, i + offset], [q25, q75]; color = col, linewidth = 3.2)
                scatter!(ax1, [i + offset], [med]; color = :white, strokecolor = col, strokewidth = 2.6, markersize = 12)
            end
        end
        hlines!(ax1, [5.0]; color = PALETTE.teal, linestyle = :dash, linewidth = 1.8)
        hlines!(ax1, [8.0]; color = PALETTE.muted, linestyle = :dot, linewidth = 1.8)
        text!(ax1, 3.45, 4.6; text = "Top-5", align = (:right, :bottom), fontsize = 12.5, color = PALETTE.teal)
        text!(ax1, 3.45, 7.6; text = "Top-8", align = (:right, :bottom), fontsize = 12.5, color = PALETTE.muted)
        max_r = isempty(sel) ? 20.0 : max(20.0, Float64(maximum(sel.rank_vorp)) + 2.0)
        ylims!(ax1, min(max_r, 34.0), 0.5)
        xlims!(ax1, 0.45, 3.55)
        axislegend(ax1; position = :rb)

        # Panel B: Available Top-5 and Top-8 Coverage Rate by Position
        ax2 = Axis(
            fig[1, 2];
            title = "B. Available CBA Top-5 & Top-8 Selection Coverage",
            subtitle = "Share of healthy, available CBA top-ranked domestic players selected",
            xlabel = "Position Group",
            ylabel = "Selection Coverage Rate (%)",
            xticks = (1:3, ["Guard (G)", "Forward (F)", "Center (C)"]),
        )
        for (i, pos) in enumerate(positions)
            sub = sel_panel[(sel_panel.position_group .== pos) .& (sel_panel.is_available .== true), :]
            t5 = sub[sub.rank_vorp .<= 5, :]
            t8 = sub[sub.rank_vorp .<= 8, :]
            t5e = sub[sub.rank_eff .<= 5, :]
            r5 = nrow(t5) > 0 ? 100.0 * mean(t5.selected) : 0.0
            r8 = nrow(t8) > 0 ? 100.0 * mean(t8.selected) : 0.0
            r5e = nrow(t5e) > 0 ? 100.0 * mean(t5e.selected) : 0.0
            barplot!(ax2, [i - 0.24], [r5]; width = 0.22, color = PALETTE.cobalt, label = i == 1 ? "Top-5 by VORP" : nothing)
            barplot!(ax2, [i], [r5e]; width = 0.22, color = PALETTE.teal, label = i == 1 ? "Top-5 by Per-40 Eff" : nothing)
            barplot!(ax2, [i + 0.24], [r8]; width = 0.22, color = PALETTE.amber, label = i == 1 ? "Top-8 by VORP" : nothing)
            for (x_off, val) in ((i - 0.24, r5), (i, r5e), (i + 0.24, r8))
                text!(ax2, x_off, val + 1.8; text = "$(round(Int, val))%", align = (:center, :bottom), fontsize = 12.0, color = PALETTE.slate)
            end
        end
        ylims!(ax2, 0.0, 108.0)
        xlims!(ax2, 0.45, 3.55)
        axislegend(ax2; position = :rt)

        return fig
    end
end

"""
    plot_selection_probability_curves(sel_res; size=(1120, 520)) -> Figure
"""
function Basketball.NationalTeam.plot_selection_probability_curves(
    sel_res;
    size::Tuple{Int, Int} = (1120, 520),
)
    with_theme(_nationalteam_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        ax = Axis(
            fig[1, 1];
            title = "National Team Selection Probability vs. CBA Domestic Value (VORP_dom)",
            subtitle = "Logistic M2 predictions holding age, team win%, and import usage share at sample means",
            xlabel = "Standardized CBA Within-Season VORP (z-score)",
            ylabel = "Predicted Selection Probability (%)",
        )
        curves = sel_res.prob_curves
        styles = [
            ("Non-Powerhouse, New", PALETTE.muted, :dash, "Non-Powerhouse Club, No Prior NT"),
            ("Powerhouse, New", PALETTE.amber, :dashdot, "Powerhouse Club, No Prior NT"),
            ("Non-Powerhouse, Prior NT", PALETTE.cobalt, :solid, "Non-Powerhouse Club, Prior NT"),
            ("Powerhouse, Prior NT", PALETTE.vermilion, :solid, "Powerhouse Club, Prior NT"),
        ]
        for (prof, col, ls, lbl) in styles
            sub = sort(curves[curves.profile .== prof, :], :z_vorp)
            isempty(sub) && continue
            lines!(ax, Float64.(sub.z_vorp), 100.0 .* Float64.(sub.prob); color = col, linestyle = ls, linewidth = 3.2, label = lbl)
        end
        vlines!(ax, [0.0, 1.0, 2.0]; color = PALETTE.grid, linestyle = :dot, linewidth = 1.4)
        ylims!(ax, 0.0, 102.0)
        xlims!(ax, -1.5, 3.0)
        axislegend(ax; position = :lt)
        return fig
    end
end

"""
    plot_selection_bias_forest(sel_res; size=(1160, 540)) -> Figure
"""
function Basketball.NationalTeam.plot_selection_bias_forest(
    sel_res;
    size::Tuple{Int, Int} = (1160, 540),
)
    with_theme(_nationalteam_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        ax = Axis(
            fig[1, 1];
            title = "Drivers of National Team Selection: Performance vs. Non-Performance Bias (M2)",
            subtitle = "Log-odds coefficients (+/- 95% CI) for Major Tournaments vs. FIBA Qualifiers",
            xlabel = "Log-Odds Coefficient (0 = No Effect)",
            ylabel = "",
        )

        term_map = [
            ("z_vorp", "CBA Total Value (z_VORP)"),
            ("z_eff", "CBA Per-40 Efficiency (z_Eff)"),
            ("has_prior_nt", "Prior NT Cap Inertia"),
            ("is_powerhouse", "Powerhouse Club Indicator"),
            ("team_win_pct", "CBA Club Win %"),
            ("team_import_usg_share", "Club Foreign Import Usage"),
            ("age_c", "Player Age (centered at 25)"),
        ]

        tbl_maj = sel_res.m2_major.table
        tbl_qual = sel_res.m2_qual.table
        n_t = length(term_map)
        yticks_lbl = [t[2] for t in reverse(term_map)]
        ax.yticks = (1:n_t, yticks_lbl)

        for (idx_rev, (tname, _)) in enumerate(reverse(term_map))
            for (tbl, offset, col, lbl) in (
                (tbl_maj, 0.14, PALETTE.vermilion, "Major Tournaments"),
                (tbl_qual, -0.14, PALETTE.cobalt, "FIBA Qualifiers"),
            )
                row_idx = findfirst(==(tname), tbl.term)
                row_idx === nothing && continue
                est = clamp(Float64(tbl.estimate[row_idx]), -6.0, 6.0)
                se = min(Float64(tbl.std_error[row_idx]), 3.0)
                lo = est - 1.96 * se
                hi = est + 1.96 * se
                y = Float64(idx_rev) + offset
                lines!(ax, [lo, hi], [y, y]; color = col, linewidth = 2.8)
                scatter!(ax, [est], [y]; color = col, markersize = 10.5, label = idx_rev == n_t ? lbl : nothing)
            end
        end
        vlines!(ax, [0.0]; color = PALETTE.slate, linestyle = :dash, linewidth = 1.8)
        ylims!(ax, 0.3, n_t + 0.7)
        axislegend(ax; position = :rb)
        return fig
    end
end

"""
    plot_snubs_and_reaches_quadrant(sel_panel; size=(1360, 520)) -> Figure
"""
function Basketball.NationalTeam.plot_snubs_and_reaches_quadrant(
    sel_panel::DataFrame;
    size::Tuple{Int, Int} = (1360, 520),
)
    with_theme(_nationalteam_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 26)

        # Focus on Major tournaments so the quadrant reflects pinnacle selection choices
        maj = sel_panel[sel_panel.event_class .== "Major", :]
        sub_df = nrow(maj) > 10 ? maj : sel_panel
        positions = ["Guard", "Forward", "Center"]

        for (i, pos) in enumerate(positions)
            p_df = sub_df[sub_df.position_group .== pos, :]
            ax = Axis(
                fig[1, i];
                title = "$pos Selection Map (Major Events)",
                subtitle = "Dashed lines = Top-5 CBA efficiency & VORP zone",
                xlabel = "CBA Per-40 Efficiency (pos_z_eff)",
                ylabel = i == 1 ? "CBA Domestic VORP (vorp_dom)" : "",
            )
            isempty(p_df) && continue

            sel_mask = p_df.selected .== 1
            unav_mask = (.!sel_mask) .& (.!p_df.is_available)
            snub_mask = (.!sel_mask) .& p_df.is_available .& ((p_df.rank_vorp .<= 6) .| (p_df.rank_eff .<= 6))
            other_mask = (.!sel_mask) .& (.!unav_mask) .& (.!snub_mask)

            for (mask, col, mk, sz, lbl) in (
                (other_mask, PALETTE.muted, :circle, 6.5, "Other Pool"),
                (unav_mask, PALETTE.amber, :utriangle, 9.5, "Injured / Unavail"),
                (sel_mask, PALETTE.cobalt, :circle, 9.0, "Selected NT"),
                (snub_mask, PALETTE.vermilion, :diamond, 11.5, "Available Top-6 Snub"),
            )
                any(mask) || continue
                scatter!(
                    ax,
                    Float64.(p_df.pos_z_eff[mask]),
                    Float64.(p_df.vorp_dom[mask]);
                    color = (col, mask === other_mask ? 0.35 : 0.85),
                    marker = mk,
                    markersize = sz,
                    label = i == 1 ? lbl : nothing,
                )
            end

            # Label top 3 available snubs (unique players) and top 2 selected stars with inward alignment near right margin
            max_z = maximum(Float64.(p_df.pos_z_eff))
            min_z = minimum(Float64.(p_df.pos_z_eff))
            labeled = Set{String}()
            snubs_sorted = sort(p_df[snub_mask, :], :vorp_dom; rev = true)
            cnt_s = 0
            for r in eachrow(snubs_sorted)
                r.canonical_id in labeled && continue
                push!(labeled, r.canonical_id)
                lbl_txt = "$(r.player_name) ($(mod(r.cba_season, 100)))"
                xz = Float64(r.pos_z_eff)
                yv = Float64(r.vorp_dom)
                near_right = xz > max_z - 0.85
                dx = near_right ? -0.06 : 0.06
                al = near_right ? (:right, cnt_s == 1 ? :top : :bottom) : (:left, :bottom)
                text!(ax, xz + dx, yv; text = lbl_txt, fontsize = 10.5, color = PALETTE.vermilion, align = al)
                cnt_s += 1
                cnt_s >= 3 && break
            end

            sel_sorted = sort(p_df[sel_mask, :], :vorp_dom; rev = true)
            cnt_nt = 0
            for r in eachrow(sel_sorted)
                r.canonical_id in labeled && continue
                push!(labeled, r.canonical_id)
                lbl_txt = "$(r.player_name) ($(mod(r.cba_season, 100)))"
                xz = Float64(r.pos_z_eff)
                yv = Float64(r.vorp_dom)
                near_right = xz > max_z - 0.85
                dx = near_right ? -0.06 : 0.06
                al = near_right ? (:right, :top) : (:left, :top)
                text!(ax, xz + dx, yv; text = lbl_txt, fontsize = 10.5, color = PALETTE.cobalt, align = al)
                cnt_nt += 1
                cnt_nt >= 2 && break
            end

            xlims!(ax, min_z - 0.25, max_z + 0.45)
            vlines!(ax, [0.5]; color = PALETTE.grid, linestyle = :dash, linewidth = 1.4)
            i == 1 && axislegend(ax; position = :lt)
        end

        return fig
    end
end

"""
    plot_cba_fiba_translation(trans_res; size=(1220, 540)) -> Figure
"""
function Basketball.NationalTeam.plot_cba_fiba_translation(
    trans_res;
    size::Tuple{Int, Int} = (1220, 540),
)
    with_theme(_nationalteam_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 32)
        df = trans_res.panel

        # Panel A: CBA EFF/40 vs FIBA EFF/40 by Opponent Tier (player-tier weighted averages)
        ax1 = Axis(
            fig[1, 1];
            title = "A. CBA->FIBA Efficiency Translation by Opponent Tier",
            subtitle = "Each point = one player-season-tier average; dashed line = 1:1 parity",
            xlabel = "CBA Efficiency Per 40 Min (EFF/40)",
            ylabel = "FIBA Efficiency Per 40 Min (EFF/40)",
        )
        tiers = [
            ("Tier 1: World / Oceania", PALETTE.vermilion, :circle, "Tier 1: World / Oceania"),
            ("Tier 2: Asia Contender", PALETTE.cobalt, :rect, "Tier 2: Asia Contender"),
            ("Tier 3: Qualifier Lower", PALETTE.teal, :diamond, "Tier 3: Qualifier Lower"),
        ]

        all_x = Float64[]
        all_y = Float64[]
        for (tname, col, mk, lbl) in tiers
            sub = df[String.(df.opponent_tier) .== tname, :]
            xs = Float64[]
            ys = Float64[]
            for g in groupby(sub, [:canonical_id, :cba_season])
                w = Float64.(g.fiba_minutes)
                sum(w) >= 12.0 || continue
                push!(xs, Float64(g.cba_eff_per40[1]))
                push!(ys, sum(Float64.(g.fiba_eff_per40) .* w) / sum(w))
            end
            isempty(xs) && continue
            append!(all_x, xs)
            append!(all_y, ys)
            scatter!(ax1, xs, ys; color = (col, 0.72), marker = mk, markersize = 8.5, label = lbl)
            if length(xs) >= 4 && var(xs) > 1e-6
                mx = mean(xs)
                my = mean(ys)
                sl = sum((xs .- mx) .* (ys .- my)) / sum((xs .- mx) .^ 2)
                ic = my - sl * mx
                xg = collect(range(minimum(xs), maximum(xs); length = 30))
                yg = ic .+ sl .* xg
                lines!(ax1, xg, yg; color = col, linewidth = 2.8)
            end
        end
        if !isempty(all_x)
            lo = min(minimum(all_x), 8.0)
            hi = max(maximum(all_x), 30.0)
            lines!(ax1, [lo, hi], [lo, hi]; color = PALETTE.slate, linestyle = :dash, linewidth = 1.6, label = "1:1 Parity")
        end
        axislegend(ax1; position = :lt)

        # Panel B: Opponent-Tier Translation Summary (TS% & EFF/40 drop vs CBA baseline)
        ax2 = Axis(
            fig[1, 2];
            title = "B. The Hard-Game Cliff Across Opponent Tiers",
            subtitle = "Minutes-weighted Team China player averages vs. CBA domestic baseline",
            xlabel = "FIBA Opponent Tier",
            ylabel = "Per-40 Efficiency (EFF/40)",
            xticks = (1:3, ["Tier 1\n(World)", "Tier 2\n(Asia Top)", "Tier 3\n(Qualifier)"]),
        )
        tsum = trans_res.tier_summary
        for (i, tname) in enumerate(["Tier 1: World / Oceania", "Tier 2: Asia Contender", "Tier 3: Qualifier Lower"])
            idx = findfirst(==(tname), tsum.opponent_tier)
            idx === nothing && continue
            cba_e = Float64(tsum.cba_eff_per40[idx])
            fiba_e = Float64(tsum.fiba_eff_per40[idx])
            isnan(cba_e) && continue
            barplot!(ax2, [i - 0.18], [cba_e]; width = 0.32, color = PALETTE.muted, label = i == 1 ? "CBA Baseline EFF/40" : nothing)
            barplot!(ax2, [i + 0.18], [fiba_e]; width = 0.32, color = i == 1 ? PALETTE.vermilion : i == 2 ? PALETTE.cobalt : PALETTE.teal, label = i == 1 ? "FIBA Actual EFF/40" : nothing)
            diff_val = fiba_e - cba_e
            sgn = diff_val >= 0 ? "+" : ""
            text!(ax2, i + 0.18, max(fiba_e, 0.0) + 0.8; text = "$(round(fiba_e; digits=1))\n($(sgn)$(round(diff_val; digits=1)))", align = (:center, :bottom), fontsize = 11.5, color = PALETTE.slate)
        end
        ylims!(ax2, 0.0, 36.0)
        xlims!(ax2, 0.45, 3.55)
        axislegend(ax2; position = :lt)

        return fig
    end
end

"""
    plot_skill_translation_heatmap(trans_res; size=(1240, 540)) -> Figure
"""
function Basketball.NationalTeam.plot_skill_translation_heatmap(
    trans_res;
    size::Tuple{Int, Int} = (1240, 540),
)
    with_theme(_nationalteam_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 32)
        ss = trans_res.skill_slopes
        set2 = Makie.to_colormap(:Set2_8)

        skills = ["EFF / 40", "TS%", "PTS / 40", "TRB / 40", "AST / 40", "TOV / 40", "3P%", "FT%"]
        n_sk = length(skills)

        # Panel A: CBA->FIBA Correlation r (High Intensity Tier 1+2 vs Low Intensity Tier 3)
        ax1 = Axis(
            fig[1, 1];
            title = "A. Skill Transferability (CBA vs. FIBA Correlation r)",
            subtitle = "CBA vs. FIBA player ranking correlation (r) by opponent intensity",
            xlabel = "Pearson Correlation (r)",
            ylabel = "",
            yticks = (1:n_sk, reverse(skills)),
        )
        for (idx_rev, sk) in enumerate(reverse(skills))
            for (reg, offset, col, lbl) in (
                ("High Intensity (Tier 1+2)", 0.15, set2[2], "High Intensity (Tier 1–2)"),
                ("Tier 3: Qualifier Lower", -0.15, set2[1], "Low Intensity (Tier 3)"),
            )
                r_idx = findfirst((ss.skill .== sk) .& (ss.regime .== reg))
                r_idx === nothing && continue
                rv = Float64(ss.pearson_r[r_idx])
                isnan(rv) && continue
                barplot!(ax1, [Float64(idx_rev) + offset], [rv]; direction = :x, width = 0.27, color = col, label = idx_rev == n_sk ? lbl : nothing)
            end
        end
        vlines!(ax1, [0.0]; color = PALETTE.slate, linestyle = :dash, linewidth = 1.5)
        xlims!(ax1, -0.45, 0.95)
        axislegend(ax1; position = :rb)

        # Panel B: Percentage Change from CBA to FIBA World-Level (Tier 1)
        ax2 = Axis(
            fig[1, 2];
            title = "B. World-Level (Tier 1) Translation Shift (% vs. CBA)",
            subtitle = "Turnovers spike while scoring & efficiency compress against Tier-1 foes",
            xlabel = "Relative Change vs. CBA Baseline (%)",
            ylabel = "",
            yticks = (1:n_sk, reverse(skills)),
        )
        for (idx_rev, sk) in enumerate(reverse(skills))
            r_idx = findfirst((ss.skill .== sk) .& (ss.regime .== "Tier 1: World / Oceania"))
            r_idx === nothing && continue
            dv = Float64(ss.delta_pct[r_idx])
            isnan(dv) && continue
            is_bad = (sk == "TOV / 40") ? (dv > 0) : (dv < 0)
            col = is_bad ? set2[2] : set2[3]
            barplot!(ax2, [Float64(idx_rev)], [dv]; direction = :x, width = 0.55, color = col)
            sgn = dv >= 0 ? "+" : ""
            x_txt = dv >= 0 ? dv + 1.5 : dv - 1.5
            al = dv >= 0 ? (:left, :center) : (:right, :center)
            text!(ax2, x_txt, Float64(idx_rev); text = "$(sgn)$(round(dv; digits=1))%", align = al, fontsize = 11.5, color = PALETTE.slate)
        end
        vlines!(ax2, [0.0]; color = PALETTE.slate, linestyle = :dash, linewidth = 1.5)
        xlims!(ax2, -65.0, 65.0)

        return fig
    end
end

"""
    plot_counterfactual_roster_gap(cf_df; size=(1160, 520)) -> Figure
"""
function Basketball.NationalTeam.plot_counterfactual_roster_gap(
    cf_df::DataFrame;
    size::Tuple{Int, Int} = (1160, 520),
)
    with_theme(_nationalteam_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        sub = sort(cf_df, :comp_order)
        n = nrow(sub)

        ax = Axis(
            fig[1, 1];
            title = "Actual Selected CBA Roster vs. Model-Optimal Available CBA Roster",
            subtitle = "Predicted Tier-1 World-level FIBA EFF/40 using fitted translation model (holding position quotas fixed)",
            xlabel = "FIBA Competition (2019–2026)",
            ylabel = "Predicted Tier-1 FIBA EFF/40",
            xticks = (1:n, [get(COMPETITION_META, s, (short_en = s,)).short_en for s in sub.competition_slug]),
            xticklabelrotation = 0.25,
        )

        for i in 1:n
            act = Float64(sub.actual_pred_eff40[i])
            opt = Float64(sub.optimal_pred_eff40[i])
            gap = Float64(sub.selection_gap_eff40[i])
            barplot!(ax, [i - 0.18], [act]; width = 0.32, color = PALETTE.cobalt, label = i == 1 ? "Actual Selected CBA Roster" : nothing)
            barplot!(ax, [i + 0.18], [opt]; width = 0.32, color = PALETTE.vermilion, label = i == 1 ? "Optimal Available CBA Roster" : nothing)
            text!(ax, i + 0.18, max(opt, act) + 0.35; text = "+$(round(gap; digits=1))", align = (:center, :bottom), fontsize = 11.5, color = PALETTE.vermilion)
        end
        max_y = isempty(sub) ? 20.0 : maximum(Float64.(sub.optimal_pred_eff40)) + 3.5
        ylims!(ax, 0.0, max_y)
        xlims!(ax, 0.4, n + 0.6)
        axislegend(ax; position = :lt)
        return fig
    end
end

"""
    plot_coach_era_timeline(audit_res, fiba_games_df; size=(1240, 540)) -> Figure
"""
function Basketball.NationalTeam.plot_coach_era_timeline(
    audit_res,
    fiba_games_df::DataFrame;
    size::Tuple{Int, Int} = (1240, 540),
)
    with_theme(_nationalteam_theme()) do
        fig = Figure(size = size, figure_padding = 24)
        colgap!(fig.layout, 32)
        cs = sort(audit_res.competition_summary, :comp_order)
        n = nrow(cs)
        short_lbls = [get(COMPETITION_META, s, (short_en = s,)).short_en for s in cs.competition_slug]

        # Compute China win% and mean opponent rank per competition
        game_lvl = unique(fiba_games_df[!, [:game_id, :competition_slug, :china_win, :opponent_fiba_rank]])
        win_pcts = Float64[]
        opp_ranks = Float64[]
        for s in cs.competition_slug
            g = game_lvl[game_lvl.competition_slug .== s, :]
            push!(win_pcts, nrow(g) > 0 ? 100.0 * mean(g.china_win) : 0.0)
            push!(opp_ranks, nrow(g) > 0 ? mean(g.opponent_fiba_rank) : 30.0)
        end

        ax1 = Axis(
            fig[1, 1];
            title = "A. Median CBA Rank & Powerhouse Share by Competition",
            subtitle = "Chronological view from 2019 World Cup to 2027 WC Qualifiers",
            xlabel = "FIBA Competition",
            ylabel = "Median Selected CBA VORP Rank",
            xticks = (1:n, short_lbls),
            xticklabelrotation = 0.30,
            yreversed = true,
        )
        xs = collect(1:n)
        med_r = Float64.(cs.median_rank_vorp)
        lines!(ax1, xs, med_r; color = PALETTE.cobalt, linewidth = 3.0, label = "Median CBA VORP Rank")
        scatter!(ax1, xs, med_r; color = [ev == "Major" ? PALETTE.vermilion : PALETTE.cobalt for ev in cs.event_class], markersize = 11.5)
        hlines!(ax1, [5.0]; color = PALETTE.teal, linestyle = :dash, linewidth = 1.6, label = "Top-5 Ideal Benchmark")
        ylims!(ax1, max(14.0, maximum(replace(med_r, NaN => 8.0)) + 2.0), 0.5)
        axislegend(ax1; position = :lb)

        ax2 = Axis(
            fig[1, 2];
            title = "B. Win Rate vs. Mean Opponent FIBA Rank (2019–2026)",
            subtitle = "Red = Major tournament; Blue = FIBA Qualifier",
            xlabel = "Mean Opponent FIBA World Rank (Lower = Stronger)",
            ylabel = "Team China Win Rate (%)",
        )
        for i in 1:n
            col = cs.event_class[i] == "Major" ? PALETTE.vermilion : PALETTE.cobalt
            scatter!(ax2, [opp_ranks[i]], [win_pcts[i]]; color = col, markersize = 13.0)
            if short_lbls[i] == "2025 Asia Cup"
                text!(ax2, opp_ranks[i] - 1.0, win_pcts[i] + 2.0; text = short_lbls[i], fontsize = 11.0, color = PALETTE.slate, align = (:right, :bottom))
            elseif short_lbls[i] == "2023 WCQ"
                text!(ax2, opp_ranks[i] + 1.2, win_pcts[i] - 1.5; text = short_lbls[i], fontsize = 11.0, color = PALETTE.slate, align = (:left, :top))
            else
                text!(ax2, opp_ranks[i] + 1.2, win_pcts[i]; text = short_lbls[i], fontsize = 11.0, color = PALETTE.slate, align = (:left, :center))
            end
        end
        vlines!(ax2, [29.0]; color = PALETTE.muted, linestyle = :dash, linewidth = 1.5)
        text!(ax2, 28.0, 92.0; text = "China Rank (~29)", align = (:right, :top), fontsize = 12.0, color = PALETTE.muted)
        ylims!(ax2, -5.0, 108.0)
        xlims!(ax2, 5.0, max(95.0, maximum(opp_ranks) + 18.0))

        return fig
    end
end
