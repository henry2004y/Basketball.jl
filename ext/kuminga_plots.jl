# Publication-quality CairoMakie / Makie figures for Topic 7: Basketball.Kuminga

function _kuminga_theme()
    return merge(
        Theme(
            fontsize = 18.5,
            Axis = (
                titlesize = 21.0,
                subtitlesize = 15.2,
                xlabelsize = 17.5,
                ylabelsize = 17.5,
                xticklabelsize = 14.8,
                yticklabelsize = 14.8,
            ),
            Legend = (
                labelsize = 14.2,
                titlesize = 15.2,
                framevisible = true,
                framecolor = (:white, 0.0),
                backgroundcolor = (:white, 0.90),
                padding = (8, 8, 5, 5),
            ),
        ),
        basketball_theme(),
    )
end

function _kum_team_color(tm::AbstractString)
    tm == "MIN" && return PALETTE.teal
    tm == "ATL" && return PALETTE.amber
    tm == "GSW" && return PALETTE.cobalt
    return PALETTE.muted
end

"""
    plot_kuminga_career_trajectory(stints; size=(1260, 560)) -> Figure
"""
function Basketball.Kuminga.plot_kuminga_career_trajectory(
    stints::DataFrame;
    size::Tuple{Int, Int} = (1360, 640),
)
    with_theme(_kuminga_theme()) do
        fig = Figure(size = size, figure_padding = 26)
        colgap!(fig.layout, 36)

        n = nrow(stints)
        xs = collect(1:n)
        xlabels = String[replace(String(s), " " => "\n") for s in stints.stint_label]
        tcols = [_kum_team_color(tm) for tm in stints.team_abbreviation]

        # Panel A: Role Usage vs Shooting Efficiency
        ax1 = Axis(
            fig[1, 1];
            title = "A. Role Usage vs. Efficiency Across 8 Career Stints",
            subtitle = "GSW (Cobalt) -> ATL (Amber) -> MIN (Teal)",
            ylabel = "Percentage (%)",
            xticks = (xs, xlabels),
            xticklabelrotation = 0.22,
        )
        usg_p = 100.0 .* stints.usg_pct
        ts_p = 100.0 .* stints.ts_pct
        fg3_p = 100.0 .* stints.fg3_pct

        lines!(ax1, xs, usg_p; color = PALETTE.vermilion, linewidth = 2.6, label = "Usage Rate (USG%)")
        scatter!(ax1, xs, usg_p; color = PALETTE.vermilion, markersize = 10.5)

        lines!(ax1, xs, ts_p; color = PALETTE.cobalt, linewidth = 2.6, label = "True Shooting (TS%)")
        scatter!(ax1, xs, ts_p; color = PALETTE.cobalt, markersize = 10.5, marker = :rect)

        lines!(ax1, xs, fg3_p; color = PALETTE.teal, linewidth = 2.4, linestyle = :dash, label = "3-Point % (3P%)")
        scatter!(ax1, xs, fg3_p; color = PALETTE.teal, markersize = 9.5, marker = :diamond)

        hlines!(ax1, [57.5]; color = PALETTE.muted, linestyle = :dot, linewidth = 1.4)
        text!(ax1, n, 58.6; text = "League Avg TS (~57.5%)", align = (:right, :bottom), fontsize = 13.5, color = PALETTE.muted)
        ylims!(ax1, 10.0, 69.0)
        axislegend(ax1; position = :lb, nbanks = 2)

        # Panel B: On-Court Net Rating vs Team Baseline Net Rating
        ax2 = Axis(
            fig[1, 2];
            title = "B. On-Court Net Rating vs. Team Baseline",
            subtitle = "Comparing Kuminga's On-Court NetRtg Against Team Overall NetRtg",
            ylabel = "Points per 100 Possessions",
            xticks = (xs, xlabels),
            xticklabelrotation = 0.22,
        )
        hlines!(ax2, [0.0]; color = PALETTE.muted, linestyle = :dash, linewidth = 1.2)
        barplot!(
            ax2,
            xs .- 0.18,
            stints.net_rating;
            width = 0.34,
            color = tcols,
            label = "Kuminga On-Court NetRtg",
        )
        barplot!(
            ax2,
            xs .+ 0.18,
            stints.team_net_rating;
            width = 0.34,
            color = (PALETTE.slate, 0.35),
            strokecolor = PALETTE.slate,
            strokewidth = 1.2,
            label = "Team Baseline NetRtg",
        )
        for i in 1:n
            v = stints.net_rating[i]
            yoff = v >= 0 ? v + 1.0 : v - 2.1
            text!(
                ax2,
                xs[i] - 0.18,
                yoff;
                text = string(v > 0 ? "+" : "", round(v; digits = 1)),
                align = (:center, :center),
                fontsize = 13.2,
                font = :bold,
                color = tcols[i],
            )
        end
        # Custom legend handles for team colors + baseline
        elems = [
            PolyElement(color = PALETTE.cobalt),
            PolyElement(color = PALETTE.amber),
            PolyElement(color = PALETTE.teal),
            PolyElement(color = (PALETTE.slate, 0.35), strokecolor = PALETTE.slate, strokewidth = 1.2),
        ]
        Legend(fig[1, 2], elems, ["On-Court (GSW)", "On-Court (ATL)", "On-Court (MIN)", "Team Baseline"],
            halign = :left, valign = :bottom, margin = (10, 10, 10, 10), tellwidth = false, tellheight = false)

        return fig
    end
end

"""
    plot_kuminga_role_playtypes(playtypes, shot_grav; size=(1260, 560)) -> Figure
"""
function Basketball.Kuminga.plot_kuminga_role_playtypes(
    playtypes,
    shot_grav;
    size::Tuple{Int, Int} = (1360, 640),
)
    with_theme(_kuminga_theme()) do
        fig = Figure(size = size, figure_padding = 26)
        colgap!(fig.layout, 36)

        # Panel A: Synergy Self-Creation vs Off-Ball / Finishing Share & PPP
        summ = sort(playtypes.summary, :season)
        ax1 = Axis(
            fig[1, 1];
            title = "A. Synergy Play-Type Shift: Self-Creation vs. Finishing",
            subtitle = "Share of Tracked Offensive Possessions & Points per Possession (PPP)",
            xlabel = "NBA Season",
            ylabel = "Share of Synergy Possessions (%)",
            xticks = (summ.season, [string(yr - 1, "–", lpad(mod(yr, 100), 2, '0')) for yr in summ.season]),
        )
        sc_pct = 100.0 .* summ.self_creation_share
        fin_pct = 100.0 .* summ.finishing_share
        lines!(ax1, summ.season, sc_pct; color = PALETTE.vermilion, linewidth = 2.8, label = "Self-Creation (Iso+P&R BH+Post)")
        scatter!(ax1, summ.season, sc_pct; color = PALETTE.vermilion, markersize = 11.0)
        lines!(ax1, summ.season, fin_pct; color = PALETTE.teal, linewidth = 2.8, label = "Off-Ball / Finishing (Trans+Spot+Cut+OReb)")
        scatter!(ax1, summ.season, fin_pct; color = PALETTE.teal, markersize = 11.0, marker = :rect)

        for i in 1:nrow(summ)
            yr = summ.season[i]
            aln_x = i == 1 ? :left : (i == nrow(summ) ? :right : :center)
            text!(ax1, yr, sc_pct[i] - 3.6;
                text = string(round(sc_pct[i]; digits = 1), "% (", round(summ.self_creation_ppp[i]; digits = 2), ")"),
                align = (aln_x, :top), fontsize = 13.0, color = PALETTE.vermilion)
            text!(ax1, yr, fin_pct[i] + 2.5;
                text = string(round(fin_pct[i]; digits = 1), "% (", round(summ.finishing_ppp[i]; digits = 2), ")"),
                align = (aln_x, :bottom), fontsize = 13.0, color = PALETTE.teal)
        end
        xlims!(ax1, minimum(summ.season) - 0.45, maximum(summ.season) + 0.45)
        ylims!(ax1, 6.0, 99.0)
        axislegend(ax1; position = :lt)

        # Panel B: 2026-27 NBAxAWS Shot Quality vs Actual Finishing & Gravity Profile
        ax2 = Axis(
            fig[1, 2];
            title = "B. 2026–27 MIN Shot Quality & Perimeter Gravity Profile",
            subtitle = "AWS Expected vs. Actual FG% (Left) and Gravity Scores (Right, Avg=0)",
            ylabel = "Percentage (%) / Gravity Score",
        )
        sq = shot_grav.shot_quality_2027
        gr = shot_grav.gravity_2027

        if get(sq, :observed, false) && get(gr, :observed, false)
            cats = ["3PT%\nActual", "3PT\nExp SQ", "2PT%\nActual", "2PT\nExp SQ", "On-Ball\nPerim Grav", "Off-Ball\nPerim Grav", "Total\nGravity"]
            vals = [
                100.0 * sq.fg3_pct,
                100.0 * sq.avg_shot_quality_3pt,
                100.0 * sq.fg2_pct,
                100.0 * sq.avg_shot_quality_2pt,
                gr.on_ball_perimeter,
                gr.off_ball_perimeter,
                gr.gravity_score,
            ]
            cols = [PALETTE.teal, (PALETTE.teal, 0.38), PALETTE.vermilion, (PALETTE.vermilion, 0.38), PALETTE.cobalt, PALETTE.amber, PALETTE.slate]
            xs2 = collect(1:length(cats))
            hlines!(ax2, [0.0]; color = PALETTE.muted, linestyle = :dash, linewidth = 1.2)
            vlines!(ax2, [4.5]; color = PALETTE.muted, linestyle = :dot, linewidth = 1.4)
            barplot!(ax2, xs2, vals; color = cols, width = 0.62)
            ax2.xticks = (xs2, cats)
            for i in eachindex(vals)
                v = vals[i]
                yoff = v >= 0 ? v + 2.6 : v - 3.6
                lbl = i <= 4 ? string(round(v; digits = 1), "%") : string(v > 0 ? "+" : "", round(v; digits = 1))
                text!(ax2, xs2[i], yoff; text = lbl, align = (:center, :center), fontsize = 13.5, font = :bold, color = :black)
            end
            text!(ax2, 2.5, 67.0; text = "AWS Shot Quality", align = (:center, :center), fontsize = 15.0, font = :bold, color = PALETTE.slate)
            text!(ax2, 6.0, 67.0; text = "AWS Gravity (Avg = 0)", align = (:center, :center), fontsize = 15.0, font = :bold, color = PALETTE.slate)
            ylims!(ax2, -17.0, 75.0)
        end

        return fig
    end
end

"""
    plot_kuminga_ecosystem_wowy(wowy, game_decomp; size=(1260, 560)) -> Figure
"""
function Basketball.Kuminga.plot_kuminga_ecosystem_wowy(
    wowy,
    game_decomp;
    size::Tuple{Int, Int} = (1360, 640),
)
    with_theme(_kuminga_theme()) do
        fig = Figure(size = size, figure_padding = 26)
        colgap!(fig.layout, 38)

        # Panel A: Kuminga 2-Man Pairing Net Ratings across 2026 GSW, 2026 ATL, 2027 MIN
        duos = filter(r -> r.season >= 2026, wowy.kuminga_duos)
        if nrow(duos) == 0
            duos = wowy.kuminga_duos
        end
        sort!(duos, :net_rating)
        if nrow(duos) > 12
            # Keep top/bottom representative pairings across teams
            gsw_d = filter(r -> r.team_abbreviation == "GSW", duos)
            atl_d = filter(r -> r.team_abbreviation == "ATL", duos)
            min_d = filter(r -> r.team_abbreviation == "MIN", duos)
            duos = sort(vcat(first(gsw_d, min(4, nrow(gsw_d))), first(atl_d, min(2, nrow(atl_d))), last(min_d, min(6, nrow(min_d)))), :net_rating)
        end

        ax1 = Axis(
            fig[1, 1];
            title = "A. Kuminga 2-Man Pairing Net Ratings (2025–27)",
            subtitle = "Teammate Pairings >= 100 Possessions (GSW vs. ATL vs. MIN)",
            xlabel = "2-Man Lineup Net Rating (pts / 100 poss)",
            yticks = (1:nrow(duos), [string(r.team_abbreviation, " · ", r.partner_name, " (", round(Int, r.poss), ")") for r in eachrow(duos)]),
        )
        vlines!(ax1, [0.0]; color = PALETTE.muted, linestyle = :dash, linewidth = 1.2)
        pcols = [_kum_team_color(r.team_abbreviation) for r in eachrow(duos)]
        barplot!(ax1, 1:nrow(duos), duos.net_rating; direction = :x, color = pcols, width = 0.62)
        for i in 1:nrow(duos)
            v = duos.net_rating[i]
            xoff = v >= 0 ? v + 0.7 : v - 0.7
            aln = v >= 0 ? (:left, :center) : (:right, :center)
            text!(ax1, xoff, i; text = string(v > 0 ? "+" : "", round(v; digits = 1)), align = aln, fontsize = 13.0, color = pcols[i])
        end
        xlims!(ax1, min(-17.5, minimum(duos.net_rating) - 5.2), max(28.0, maximum(duos.net_rating) + 5.5))

        # Panel B: Oaxaca-Blinder Decomposition of 2026 GSW -> 2027 MIN PM/g jump
        dec = filter(r -> r.comparison == "2026_GSW_to_2027_MIN", game_decomp.decomposition)
        if nrow(dec) == 0
            dec = game_decomp.decomposition
        end
        ax2 = Axis(
            fig[1, 2];
            title = "B. Oaxaca Decomposition: GSW -> MIN",
            subtitle = "Decomposing the Per-Game Plus-Minus Jump Across Individual Games",
            ylabel = "Per-Game Plus-Minus (pts / game)",
            xticks = (1:nrow(dec), ["2026\nGSW Base", "Team\nEcosystem", "Role\nCompression", "Scoring\nEfficiency", "Pure MIN\nFit Resid.", "2027 MIN\nObserved"][1:nrow(dec)]),
            xticklabelrotation = 0.15,
        )
        hlines!(ax2, [0.0]; color = PALETTE.muted, linestyle = :dash, linewidth = 1.2)
        dcols = [PALETTE.cobalt, PALETTE.teal, PALETTE.amber, PALETTE.vermilion, PALETTE.mauve, PALETTE.slate][1:nrow(dec)]
        barplot!(ax2, 1:nrow(dec), dec.value; color = dcols, width = 0.56)
        for i in 1:nrow(dec)
            v = dec.value[i]
            yoff = v >= 0 ? v + 0.55 : v - 0.65
            text!(ax2, i, yoff; text = string(v > 0 ? "+" : "", round(v; digits = 2)), align = (:center, :center), fontsize = 13.5, font = :bold, color = dcols[i])
        end
        ylims!(ax2, min(-4.8, minimum(dec.value) - 2.0), max(11.0, maximum(dec.value) + 2.0))

        return fig
    end
end

"""
    plot_team_changers_benchmark(changers; size=(1220, 540)) -> Figure
"""
function Basketball.Kuminga.plot_team_changers_benchmark(
    changers_res;
    size::Tuple{Int, Int} = (1320, 610),
)
    with_theme(_kuminga_theme()) do
        fig = Figure(size = size, figure_padding = 26)
        colgap!(fig.layout, 36)

        df = changers_res.changers
        kum = changers_res.kuminga_gsw_to_min

        # Panel A: Delta USG% vs Delta NetRtg
        ax1 = Axis(
            fig[1, 1];
            title = "A. League Team-Changers: Usage Shift vs. Net Rating Shift",
            subtitle = "All Rotation Players Changing Teams (2022–2027, n = $(nrow(df)))",
            xlabel = "Usage Rate Change (ΔUSG%, percentage points)",
            ylabel = "Raw Net Rating Change (ΔNetRtg)",
        )
        hlines!(ax1, [0.0]; color = PALETTE.muted, linestyle = :dash, linewidth = 1.2)
        vlines!(ax1, [0.0]; color = PALETTE.muted, linestyle = :dash, linewidth = 1.2)
        scatter!(ax1, 100.0 .* df.delta_usg, df.delta_net; color = (PALETTE.cobalt, 0.38), markersize = 8.0, label = "League Team-Changers")

        if !isnan(kum.delta_net)
            scatter!(ax1, [100.0 * kum.delta_usg], [kum.delta_net]; color = PALETTE.vermilion, markersize = 18.0, marker = :star5, label = "Kuminga (GSW -> MIN)")
            text!(ax1, 100.0 * kum.delta_usg + 0.6, kum.delta_net + 0.7;
                text = string("Kuminga GSW->MIN\n(ΔUSG ", round(100.0 * kum.delta_usg; digits = 1), "pp, ΔNet +", round(kum.delta_net; digits = 1), ")"),
                fontsize = 13.2, font = :bold, color = PALETTE.vermilion)
        end
        axislegend(ax1; position = :lb)

        # Panel B: Raw Delta NetRtg vs Team-Adjusted Delta RelNetRtg
        ax2 = Axis(
            fig[1, 2];
            title = "B. Raw vs. Team-Adjusted NetRtg Jump",
            subtitle = "Points Above/Below the 45° Line Reflect Team Ecosystem Shift",
            xlabel = "Raw Net Rating Change (ΔNetRtg)",
            ylabel = "Team-Adjusted Relative NetRtg Change (ΔRelNetRtg)",
        )
        hlines!(ax2, [0.0]; color = PALETTE.muted, linestyle = :dash, linewidth = 1.2)
        vlines!(ax2, [0.0]; color = PALETTE.muted, linestyle = :dash, linewidth = 1.2)
        scatter!(ax2, df.delta_net, df.delta_rel_net; color = (PALETTE.teal, 0.38), markersize = 8.0, label = "League Team-Changers")
        lo = min(-15.0, minimum(df.delta_net))
        hi = max(18.0, maximum(df.delta_net))
        lines!(ax2, [lo, hi], [lo, hi]; color = PALETTE.slate, linestyle = :dot, linewidth = 1.5, label = "Zero Team-Effect Line (y = x)")

        if !isnan(kum.delta_net)
            scatter!(ax2, [kum.delta_net], [kum.delta_rel_net]; color = PALETTE.vermilion, markersize = 18.0, marker = :star5, label = "Kuminga (GSW -> MIN)")
            text!(ax2, kum.delta_net, kum.delta_rel_net - 1.8;
                text = string("Raw +", round(kum.delta_net; digits = 1), " -> Rel ", kum.delta_rel_net > 0 ? "+" : "", round(kum.delta_rel_net; digits = 1)),
                align = (:center, :top), fontsize = 13.2, font = :bold, color = PALETTE.vermilion)
        end
        axislegend(ax2; position = :lt)

        return fig
    end
end

"""
    plot_salary_market_curve(models; size=(1260, 560)) -> Figure
"""
function Basketball.Kuminga.plot_salary_market_curve(
    models;
    size::Tuple{Int, Int} = (1360, 640),
)
    with_theme(_kuminga_theme()) do
        fig = Figure(size = size, figure_padding = 26)
        colgap!(fig.layout, 36)

        pred27 = models.predictions_2027
        cv27 = filter(r -> r.model == "Vet_2027_Live", models.cv_summary)
        r2_str = nrow(cv27) > 0 ? string(round(cv27.r2_log_cv[1]; digits = 3)) : "—"

        # Panel A: Predicted vs Actual Salary ($M)
        ax1 = Axis(
            fig[1, 1];
            title = "A. 2026–27 NBA Veteran Salary Pricing Model",
            subtitle = "Ridge on log(Cap%) with Duan Smearing (5-Fold CV log-R² = $(r2_str), n = $(nrow(pred27)))",
            xlabel = "Model-Predicted Fair Market Salary (\$M)",
            ylabel = "Actual 2026–27 Salary (\$M)",
        )
        max_s = max(65.0, maximum(pred27.actual_salary_m), maximum(pred27.pred_salary_m))
        lines!(ax1, [0.0, max_s], [0.0, max_s]; color = PALETTE.slate, linestyle = :dash, linewidth = 1.5, label = "Fair Value Parity (y = x)")

        non_k = filter(r -> !r.is_kuminga, pred27)
        min_peers = filter(r -> r.team_abbreviation == "MIN" && !r.is_kuminga, pred27)
        kum = filter(r -> r.is_kuminga, pred27)

        scatter!(ax1, non_k.pred_salary_m, non_k.actual_salary_m; color = (PALETTE.cobalt, 0.35), markersize = 8.5, label = "NBA Veterans")
        if nrow(min_peers) > 0
            scatter!(ax1, min_peers.pred_salary_m, min_peers.actual_salary_m; color = PALETTE.teal, markersize = 12.5, marker = :diamond, label = "MIN Teammates")
            for r in eachrow(first(sort(min_peers, :actual_salary_m; rev = true), min(4, nrow(min_peers))))
                lbl = last(split(strip(r.player_name)))
                text!(ax1, r.pred_salary_m + 0.9, r.actual_salary_m + 0.7; text = lbl, fontsize = 13.0, color = PALETTE.teal)
            end
        end
        if nrow(kum) > 0
            rk = kum[1, :]
            scatter!(ax1, [rk.pred_salary_m], [rk.actual_salary_m]; color = PALETTE.vermilion, markersize = 19.0, marker = :star5, label = "Jonathan Kuminga")
            text!(ax1, rk.pred_salary_m + 1.0, rk.actual_salary_m - 0.6;
                text = string("Kuminga\nActual \$", round(rk.actual_salary_m; digits = 2), "M\nPred \$", round(rk.pred_salary_m; digits = 1), "M"),
                fontsize = 13.5, font = :bold, color = PALETTE.vermilion)
        end
        axislegend(ax1; position = :lt)

        # Panel B: Standardized Feature Weights in Vet_2026_Pricing
        w26 = sort(filter(r -> r.model == "Vet_2026_Pricing", models.feature_weights), :std_beta)
        pretty_feat(f) = get(
            Dict(
                "mpg" => "Minutes / Game",
                "gp_share" => "Games Played Share",
                "pts_per36" => "Points / 36",
                "ast_per36" => "Assists / 36",
                "reb_per36" => "Rebounds / 36",
                "ts_pct" => "True Shooting %",
                "usg_pct" => "Usage %",
                "pie" => "PIE Impact",
                "net_rating" => "On-Court NetRtg",
                "fg3a_per36" => "3PA / 36",
                "age_f" => "Age (Linear)",
                "age_sq" => "Age² (Peak Curve)",
                "height_in" => "Height (inches)",
            ),
            f,
            f,
        )
        ax2 = Axis(
            fig[1, 2];
            title = "B. What Drives NBA Veteran Market Pay?",
            subtitle = "Standardized Ridge Weights on log(Cap%) (2025–26 -> 2026–27 Contracts)",
            xlabel = "Standardized Coefficient (Effect per 1 SD)",
            yticks = (1:nrow(w26), [pretty_feat(f) for f in w26.feature]),
        )
        vlines!(ax2, [0.0]; color = PALETTE.muted, linestyle = :dash, linewidth = 1.2)
        wcols = [b >= 0 ? PALETTE.teal : PALETTE.vermilion for b in w26.std_beta]
        barplot!(ax2, 1:nrow(w26), w26.std_beta; direction = :x, color = wcols, width = 0.62)

        return fig
    end
end

"""
    plot_kuminga_valuation_comps(valuations, comps; size=(1260, 560)) -> Figure
"""
function Basketball.Kuminga.plot_kuminga_valuation_comps(
    valuations::DataFrame,
    comps;
    size::Tuple{Int, Int} = (1360, 640),
)
    with_theme(_kuminga_theme()) do
        fig = Figure(size = size, figure_padding = 26)
        colgap!(fig.layout, 38)

        # Panel A: Kuminga Valuation Ladder (Consensus / Primary rows)
        cons = filter(r -> r.is_consensus, valuations)
        if nrow(cons) == 0
            cons = valuations
        end
        short_lbl(s) = occursin("Breakout", s) ? "2023–24\nGSW Peak" :
                       occursin("Over-Usage", s) ? "2024–25\nGSW Dip" :
                       occursin("Actual", s) ? "2026–27\nMIN Actual" :
                       occursin("Ceiling", s) ? "2026–27\nMIN Ceiling" : String(s)
        ax1 = Axis(
            fig[1, 1];
            title = "A. Kuminga Fair Market Value Across Career Profiles",
            subtitle = "Point Estimates & 80% Intervals vs. Actual Contract & Extension Anchors",
            ylabel = "Annual Salary Valuation (\$ Millions)",
            xticks = (1:nrow(cons), [short_lbl(r.scenario) for r in eachrow(cons)]),
        )
        hlines!(ax1, [6.064]; color = PALETTE.teal, linestyle = :dash, linewidth = 2.0, label = "MIN Actual (\$6.06M)")
        hlines!(ax1, [24.30]; color = PALETTE.amber, linestyle = :dash, linewidth = 1.8, label = "Declined ATL Option (\$24.3M)")
        hlines!(ax1, [30.00]; color = PALETTE.vermilion, linestyle = :dot, linewidth = 1.8, label = "Reported GSW Ask (\$30.0M)")

        xs = collect(1:nrow(cons))
        rangebars!(ax1, xs, cons.ci80_low_m, cons.ci80_high_m; color = PALETTE.cobalt, linewidth = 3.0, whiskerwidth = 12.0)
        scatter!(ax1, xs, cons.fair_salary_m; color = PALETTE.cobalt, markersize = 14.0, label = "Model Valuation")
        for i in 1:nrow(cons)
            aln = i >= 3 ? (:right, :center) : (:left, :center)
            xoff = i >= 3 ? xs[i] - 0.14 : xs[i] + 0.14
            text!(ax1, xoff, cons.fair_salary_m[i];
                text = string("\$", round(cons.fair_salary_m[i]; digits = 1), "M"),
                align = aln, fontsize = 14.0, font = :bold, color = PALETTE.cobalt)
        end
        xlims!(ax1, 0.30, nrow(cons) + 0.70)
        ylims!(ax1, 0.0, max(34.0, maximum(cons.ci80_high_m) + 3.5))
        axislegend(ax1; position = :lt)

        # Panel B: 12 Nearest-Neighbor Veteran Wing Comparables
        cdf = sort(comps.comparables, :salary_m)
        ax2 = Axis(
            fig[1, 2];
            title = "B. 12 Closest 2026–27 Veteran Wing Comparables",
            subtitle = "Sorted by Actual Salary vs. Kuminga (\$6.06M) & Comp Median (\$" * string(round(comps.median_salary_m; digits = 1)) * "M)",
            xlabel = "2026–27 Actual Salary (\$ Millions)",
            yticks = (1:nrow(cdf), [string(r.player_name, " (", r.team_abbreviation, ", ", r.age, ")") for r in eachrow(cdf)]),
        )
        vspan!(ax2, comps.q25_salary_m, comps.q75_salary_m; color = (PALETTE.cobalt, 0.14), label = "Comp IQR")
        vlines!(ax2, [6.064]; color = PALETTE.vermilion, linestyle = :dash, linewidth = 2.0, label = "Kuminga (\$6.06M)")
        vlines!(ax2, [comps.median_salary_m]; color = PALETTE.cobalt, linestyle = :solid, linewidth = 2.0, label = "Comp Median")
        barplot!(ax2, 1:nrow(cdf), cdf.salary_m; direction = :x, color = PALETTE.cobalt, width = 0.60)
        for i in 1:nrow(cdf)
            v = cdf.salary_m[i]
            text!(ax2, v + 0.45, i; text = string("\$", round(v; digits = 1), "M"), align = (:left, :center), fontsize = 13.0, color = PALETTE.slate)
        end
        xlims!(ax2, 0.0, max(32.0, maximum(cdf.salary_m) + 6.0))
        axislegend(ax2; position = :rb)

        return fig
    end
end
