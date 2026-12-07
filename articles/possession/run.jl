# Reproducible analysis runner for Topic 2: Single Ball-Handler Possession Time vs. Team Offense & Winning (2013-14 to 2025-26)
# Run via: julia --project=articles articles/possession/run.jl

using Basketball
using Basketball.Possession
using CairoMakie
using DataFrames
using Dates
using JSON
using Statistics

function df_to_records(df::AbstractDataFrame)
    recs = Vector{Dict{String, Any}}(undef, nrow(df))
    cols = propertynames(df)
    for i in 1:nrow(df)
        d = Dict{String, Any}()
        for c in cols
            v = df[i, c]
            if ismissing(v)
                d[String(c)] = nothing
            elseif v isa AbstractFloat && (isnan(v) || isinf(v))
                d[String(c)] = nothing
            else
                d[String(c)] = v
            end
        end
        recs[i] = d
    end
    return recs
end

function save_figure_pair(fig, basepath::AbstractString)
    CairoMakie.save(basepath * ".svg", fig)
    CairoMakie.save(basepath * ".png", fig; px_per_unit = 2)
end

function _parse_seasons_arg(s::AbstractString)::UnitRange{Int}
    parts = split(s, ":")
    length(parts) == 2 || throw(ArgumentError("Expected --seasons=START:END, got $s"))
    return parse(Int, parts[1]):parse(Int, parts[2])
end

function run_possession_study(;
    seasons = 2014:2026,
    data_dir::Union{Nothing, AbstractString} = nothing,
    out_dir::AbstractString = joinpath(@__DIR__, "artifacts"),
    force_fetch::Bool = false,
)
    fig_dir = joinpath(out_dir, "figures")
    isdir(fig_dir) && rm(fig_dir; recursive = true, force = true)
    mkpath(fig_dir)

    @info "Step 1/5: Loading NBA optical tracking, player advanced, and team stats..."
    bundle = if !isnothing(data_dir)
        load_tracking_data(data_dir)
    else
        fetch_nba_tracking_data(; seasons = seasons, force = force_fetch)
    end

    @info "Loaded tracking bundle" player_tracking = nrow(bundle.player_tracking) player_advanced = nrow(bundle.player_advanced) team_stats = nrow(bundle.team_stats)

    @info "Step 2/5: Building player, regular-season team, playoff team, and paired panels..."
    player_panel = build_player_possession_panel(bundle.player_tracking, bundle.player_advanced; season_type = "Regular Season")
    rs_panel = build_team_possession_panel(bundle.player_tracking, bundle.player_advanced, bundle.team_stats; season_type = "Regular Season")
    po_panel = build_team_possession_panel(bundle.player_tracking, bundle.player_advanced, bundle.team_stats; season_type = "Playoffs")
    paired_panel = build_playoff_paired_panel(rs_panel, po_panel)

    @info "Panels built" rs_teams = nrow(rs_panel) po_teams = nrow(po_panel) paired_teams = nrow(paired_panel) qualified_players = nrow(player_panel) traded_top1_rs = count(rs_panel.top1_traded)

    @info "Step 3/5: Computing descriptive diagnostics, style quadrants, champion profiles, and case studies..."
    trends = era_possession_trends(rs_panel)
    q_top = style_bin_summary(rs_panel; by_col = :top1_top_pg, n_bins = 4)
    q_hhi = style_bin_summary(rs_panel; by_col = :top_hhi, n_bins = 4)
    q_pass = style_bin_summary(rs_panel; by_col = :team_passes_pg, n_bins = 4)
    quads = quadrant_summary(rs_panel, paired_panel)
    champs = champion_profiles(rs_panel, paired_panel)
    po_tiers = playoff_dropoff_by_tier(paired_panel; n_bins = 3)
    hv = hub_vs_heliocentric_summary(player_panel, rs_panel; min_touches_pg = 65.0)
    cases = extract_case_studies(rs_panel, paired_panel, player_panel)

    @info "Step 4/5: Fitting LMM suites (offense, Four Factors, playoff retention, within-player Mundlak)..."
    m_null = fit_offense_lmm(rs_panel; outcome = :r_ortg, spec = :null)
    m_naive_lin = fit_offense_lmm(rs_panel; outcome = :r_ortg, spec = :naive_linear)
    m_naive_quad = fit_offense_lmm(rs_panel; outcome = :r_ortg, spec = :naive_quad)
    m_style = fit_offense_lmm(rs_panel; outcome = :r_ortg, spec = :style_multi)
    m_talent = fit_offense_lmm(rs_panel; outcome = :r_ortg, spec = :talent_only)
    m_full_lin = fit_offense_lmm(rs_panel; outcome = :r_ortg, spec = :full_linear)
    m_full_quad = fit_offense_lmm(rs_panel; outcome = :r_ortg, spec = :full)
    m_hhi_full = fit_offense_lmm(rs_panel; outcome = :r_ortg, spec = :hhi_full)
    m_share_full = fit_offense_lmm(rs_panel; outcome = :r_ortg, spec = :share_full)

    # Sensitivity check excluding teams whose nominal #1 TOP leader was traded mid-season
    rs_notrade = filter(r -> !r.top1_traded, rs_panel)
    m_notrade_lin = fit_offense_lmm(rs_notrade; outcome = :r_ortg, spec = :full_linear)
    m_notrade_quad = fit_offense_lmm(rs_notrade; outcome = :r_ortg, spec = :full)

    offense_cmp = compare_possession_models(
        "M0: Null" => m_null,
        "M1: Naive Linear TOP" => m_naive_lin,
        "M2: Naive Quadratic TOP" => m_naive_quad,
        "M3: Multi-Dim Style Only" => m_style,
        "M4: Talent Only" => m_talent,
        "M5: Full Style + Talent (Linear)" => m_full_lin,
        "M6: Full Style + Talent (Quad)" => m_full_quad,
    )

    ff_suite = fit_four_factors_suite(rs_panel; spec = :full_linear)
    top_curve_naive = marginal_top_curve(m_naive_quad, rs_panel)
    top_curve_full = marginal_top_curve(m_full_quad, rs_panel)

    # Playoff translation models
    po_null = fit_playoff_dropoff_lmm(paired_panel; outcome = :po_r_ortg_delta, spec = :null)
    po_naive = fit_playoff_dropoff_lmm(paired_panel; outcome = :po_r_ortg_delta, spec = :naive)
    po_style = fit_playoff_dropoff_lmm(paired_panel; outcome = :po_r_ortg_delta, spec = :style)
    po_full = fit_playoff_dropoff_lmm(paired_panel; outcome = :po_r_ortg_delta, spec = :full)
    po_full_quad = fit_playoff_dropoff_lmm(paired_panel; outcome = :po_r_ortg_delta, spec = :full_quad)
    po_raw_delta = fit_playoff_dropoff_lmm(paired_panel; outcome = :po_ortg_raw_delta, spec = :full)
    po_r_ortg_mod = fit_playoff_dropoff_lmm(paired_panel; outcome = :po_r_ortg, spec = :full)
    po_wins_mod = fit_playoff_dropoff_lmm(paired_panel; outcome = :po_w, spec = :full)

    po_cmp = compare_possession_models(
        "P0: Null" => po_null,
        "P1: Naive RS TOP" => po_naive,
        "P2: RS Style Multi-Dim" => po_style,
        "P3: Full (Control RS rORtg & PIE)" => po_full,
        "P4: Full Quadratic" => po_full_quad,
    )

    # Within-player Mundlak decomposition
    within_mod = fit_within_player_lmm(player_panel, rs_panel; min_seasons = 3, min_top_pg = 3.5)

    @info "Step 5/5: Rendering 8 publication figures & saving results.json..."
    fig1 = plot_era_possession_trends(rs_panel)
    save_figure_pair(fig1, joinpath(fig_dir, "fig1_era_possession_trends"))

    fig2 = plot_dominance_vs_offense(rs_panel, m_full_quad; naive_quad_res = m_naive_quad)
    save_figure_pair(fig2, joinpath(fig_dir, "fig2_dominance_vs_offense"))

    fig3 = plot_four_factors_forest(ff_suite)
    save_figure_pair(fig3, joinpath(fig_dir, "fig3_four_factors_forest"))

    fig4 = plot_style_quadrant(rs_panel; paired_panel = paired_panel)
    save_figure_pair(fig4, joinpath(fig_dir, "fig4_style_quadrant"))

    fig5 = plot_hub_vs_heliocentric(player_panel, rs_panel; min_touches_pg = 65.0)
    save_figure_pair(fig5, joinpath(fig_dir, "fig5_hub_vs_heliocentric"))

    fig6 = plot_within_star_trajectories(player_panel, rs_panel, within_mod)
    save_figure_pair(fig6, joinpath(fig_dir, "fig6_within_star_trajectories"))

    fig7 = plot_playoff_translation(paired_panel)
    save_figure_pair(fig7, joinpath(fig_dir, "fig7_playoff_translation"))

    fig8 = plot_concentration_vs_winning(rs_panel, paired_panel)
    save_figure_pair(fig8, joinpath(fig_dir, "fig8_concentration_vs_winning"))

    # Summary stats for quick reference
    non_champs = filter(r -> !r.won_title, paired_panel)
    champ_vs_field = Dict{String, Any}(
        "n_champions" => nrow(champs),
        "n_non_champion_playoff" => nrow(non_champs),
        "champ_mean_top1_top_pg" => nrow(champs) > 0 ? mean(champs.rs_top1_top_pg) : nothing,
        "field_mean_top1_top_pg" => nrow(non_champs) > 0 ? mean(non_champs.rs_top1_top_pg) : nothing,
        "champ_mean_top_hhi" => nrow(champs) > 0 ? mean(champs.rs_top_hhi) : nothing,
        "field_mean_top_hhi" => nrow(non_champs) > 0 ? mean(non_champs.rs_top_hhi) : nothing,
        "champ_mean_team_passes_pg" => nrow(champs) > 0 ? mean(champs.rs_team_passes_pg) : nothing,
        "field_mean_team_passes_pg" => nrow(non_champs) > 0 ? mean(non_champs.rs_team_passes_pg) : nothing,
        "champ_mean_po_r_ortg_delta" => nrow(champs) > 0 ? mean(champs.po_r_ortg_delta) : nothing,
        "field_mean_po_r_ortg_delta" => nrow(non_champs) > 0 ? mean(non_champs.po_r_ortg_delta) : nothing,
    )

    results = Dict{String, Any}(
        "generated_at" => string(Dates.now()),
        "source" => isnothing(data_dir) ? "sportsdataverse" : "local_parquet",
        "dataset" => Dict(
            "season_min" => minimum(rs_panel.season),
            "season_max" => maximum(rs_panel.season),
            "n_seasons" => length(unique(rs_panel.season)),
            "n_rs_team_seasons" => nrow(rs_panel),
            "n_po_team_seasons" => nrow(po_panel),
            "n_paired_playoff_teams" => nrow(paired_panel),
            "n_qualified_player_seasons" => nrow(player_panel),
            "n_rs_traded_top1" => count(rs_panel.top1_traded),
            "top1_top_pg_mean" => mean(rs_panel.top1_top_pg),
            "top1_top_pg_sd" => std(rs_panel.top1_top_pg),
            "top1_top_share_mean" => mean(rs_panel.top1_top_share),
            "team_top_pg_mean" => mean(rs_panel.team_top_pg),
            "team_passes_pg_mean" => mean(rs_panel.team_passes_pg),
        ),
        "diagnostics" => Dict(
            "era_trends" => df_to_records(trends),
            "quartiles_top1_top" => df_to_records(q_top),
            "quartiles_hhi" => df_to_records(q_hhi),
            "quartiles_passes" => df_to_records(q_pass),
            "quadrants" => df_to_records(quads),
            "champions" => df_to_records(champs),
            "champion_vs_field" => champ_vs_field,
            "playoff_tiers" => df_to_records(po_tiers),
            "hub_vs_heliocentric_summary" => df_to_records(hv.summary),
            "hub_vs_heliocentric_top_players" => df_to_records(first(hv.players, min(30, nrow(hv.players)))),
        ),
        "models" => Dict(
            "offense_comparison" => df_to_records(offense_cmp),
            "naive_linear_fe" => df_to_records(fixed_effects_table(m_naive_lin)),
            "naive_quad_fe" => df_to_records(fixed_effects_table(m_naive_quad)),
            "style_multi_fe" => df_to_records(fixed_effects_table(m_style)),
            "full_linear_fe" => df_to_records(fixed_effects_table(m_full_lin)),
            "full_quad_fe" => df_to_records(fixed_effects_table(m_full_quad)),
            "hhi_full_fe" => df_to_records(fixed_effects_table(m_hhi_full)),
            "share_full_fe" => df_to_records(fixed_effects_table(m_share_full)),
            "notrade_linear_fe" => df_to_records(fixed_effects_table(m_notrade_lin)),
            "notrade_quad_fe" => df_to_records(fixed_effects_table(m_notrade_quad)),
            "four_factors_suite" => df_to_records(ff_suite),
            "curve_naive_quad" => df_to_records(top_curve_naive),
            "curve_full_quad" => df_to_records(top_curve_full),
            "playoff_comparison" => df_to_records(po_cmp),
            "playoff_delta_full_fe" => df_to_records(fixed_effects_table(po_full)),
            "playoff_delta_quad_fe" => df_to_records(fixed_effects_table(po_full_quad)),
            "playoff_raw_delta_fe" => df_to_records(fixed_effects_table(po_raw_delta)),
            "playoff_r_ortg_fe" => df_to_records(fixed_effects_table(po_r_ortg_mod)),
            "playoff_wins_fe" => df_to_records(fixed_effects_table(po_wins_mod)),
            "within_player_fe" => df_to_records(fixed_effects_table(within_mod)),
            "within_player_n_obs" => nrow(within_mod.panel),
            "within_player_n_players" => length(unique(within_mod.panel.player_id)),
            "within_player_r2m" => within_mod.marginal_r2,
        ),
        "case_studies" => Dict(
            "iconic_teams" => df_to_records(cases.iconic_teams),
            "warriors_transition" => df_to_records(cases.warriors_transition),
            "mavs_transition" => df_to_records(cases.mavs_transition),
            "nuggets_transition" => df_to_records(cases.nuggets_transition),
            "harden_trajectory" => df_to_records(cases.harden_trajectory),
        ),
        "figures" => Dict(
            "fig1_era_possession_trends" => "fig1_era_possession_trends.svg",
            "fig2_dominance_vs_offense" => "fig2_dominance_vs_offense.svg",
            "fig3_four_factors_forest" => "fig3_four_factors_forest.svg",
            "fig4_style_quadrant" => "fig4_style_quadrant.svg",
            "fig5_hub_vs_heliocentric" => "fig5_hub_vs_heliocentric.svg",
            "fig6_within_star_trajectories" => "fig6_within_star_trajectories.svg",
            "fig7_playoff_translation" => "fig7_playoff_translation.svg",
            "fig8_concentration_vs_winning" => "fig8_concentration_vs_winning.svg",
        ),
    )

    json_path = joinpath(out_dir, "results.json")
    open(json_path, "w") do io
        JSON.print(io, results, 2)
    end

    println("\n================ POSSESSION STUDY HEADLINE SUMMARY ================")
    println("RS team-seasons: ", nrow(rs_panel), " | PO team-seasons: ", nrow(po_panel), " | Champions: ", nrow(champs))
    println("\n--- Quartiles by Primary Handler TOP (min/game) ---")
    println(select(q_top, :bin_label, :metric_mean, :r_ortg_mean, :w_pct_mean, :r_efg_mean, :r_tov_mean, :r_ast_pct_mean, :star_pie_mean, :team_passes_pg_mean))
    println("\n--- 2x2 Style Quadrants ---")
    println(select(quads, :quadrant, :n_teams, :r_ortg_mean, :w_pct_mean, :n_conf_finals, :n_champions, :po_r_ortg_delta_mean))
    println("\n--- Offense LMM Model Comparison ---")
    println(select(offense_cmp, :model, :aic, :delta_aic, :marginal_r2, :lrt_p_vs_base))
    println("\n--- Full Quadratic LMM Fixed Effects (r_ortg) ---")
    println(fixed_effects_table(m_full_quad))
    println("\n--- Hub vs. Heliocentric High-Touch Engines ---")
    println(select(hv.summary, :archetype, :n_player_seasons, :avg_sec_per_touch_mean, :time_of_poss_pg_mean, :team_r_ortg_mean, :team_w_pct_mean))
    println("\n--- Playoff Tiers & Drop-off ---")
    println(select(po_tiers, :tier_label, :n_teams, :rs_r_ortg_mean, :po_r_ortg_mean, :po_r_ortg_delta_mean, :conf_finals_rate, :champion_rate))
    println("\n--- Playoff Drop-off Full LMM Fixed Effects (po_r_ortg_delta) ---")
    println(fixed_effects_table(po_full))
    println("\n--- Within-Player Mundlak LMM (team_r_ortg) ---")
    println(fixed_effects_table(within_mod))
    println("===================================================================\n")

    @info "Possession study complete!" results = json_path figures = fig_dir
    return results
end

if abspath(PROGRAM_FILE) == @__FILE__
    let seasons = 2014:2026, data_dir = nothing, force_fetch = false
        for arg in ARGS
            if startswith(arg, "--data-dir=")
                data_dir = split(arg, "="; limit = 2)[2]
            elseif startswith(arg, "--seasons=")
                seasons = _parse_seasons_arg(split(arg, "="; limit = 2)[2])
            elseif arg == "--force"
                force_fetch = true
            end
        end
        run_possession_study(; seasons = seasons, data_dir = data_dir, force_fetch = force_fetch)
    end
end
