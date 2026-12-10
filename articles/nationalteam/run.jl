# Reproducible analysis runner for Topic 5:
# Chinese Men's National Basketball Team Selection & CBA-to-FIBA Translation (2019–2026)
# Run via: julia --project=articles articles/nationalteam/run.jl

using Basketball
using Basketball.NationalTeam
using CairoMakie
using DataFrames
using Dates
using JSON
using Random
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
            elseif v isa Symbol
                d[String(c)] = String(v)
            else
                d[String(c)] = v
            end
        end
        recs[i] = d
    end
    return recs
end

function _clean_val(v)
    ismissing(v) && return nothing
    if v isa AbstractFloat && (isnan(v) || isinf(v))
        return nothing
    end
    return v
end

function save_figure_pair(fig, basepath::AbstractString)
    CairoMakie.save(basepath * ".svg", fig)
    CairoMakie.save(basepath * ".png", fig; px_per_unit = 2)
end

function run_nationalteam_study(;
    seasons = 2019:2026,
    cba_players_parquet::Union{Nothing, AbstractString} = nothing,
    cba_teams_parquet::Union{Nothing, AbstractString} = nothing,
    cba_bios_parquet::Union{Nothing, AbstractString} = nothing,
    fiba_box_parquet::Union{Nothing, AbstractString} = nothing,
    fiba_games_parquet::Union{Nothing, AbstractString} = nothing,
    fiba_rosters_parquet::Union{Nothing, AbstractString} = nothing,
    out_dir::AbstractString = joinpath(@__DIR__, "artifacts"),
    force_fetch::Bool = false,
)
    fig_dir = joinpath(out_dir, "figures")
    isdir(fig_dir) && rm(fig_dir; recursive = true, force = true)
    mkpath(fig_dir)

    rng = MersenneTwister(2026)
    _ = rng # deterministic seed reserved for any resampling diagnostics

    @info "Step 1/6: Loading CBA (2018–19 to 2025–26) and FIBA China (2019–2026) datasets..."
    cba_players, cba_teams = fetch_cba_seasons(;
        seasons = seasons,
        force = force_fetch,
        players_parquet = cba_players_parquet,
        teams_parquet = cba_teams_parquet,
    )
    fiba_boxscores, fiba_games, fiba_rosters = fetch_fiba_china_games(;
        force = force_fetch,
        boxscores_parquet = fiba_box_parquet,
        games_parquet = fiba_games_parquet,
        rosters_parquet = fiba_rosters_parquet,
    )

    # Fetch official CBA bio metadata (Chinese name, nationality, position, birth year)
    cba_bios = fetch_cba_player_bios(
        cba_players;
        force = force_fetch,
        parquet_path = cba_bios_parquet,
    )

    @info "Step 2/6: Engineering CBA domestic metrics, FIBA per-game metrics, and crosswalk panels..."
    cba_df = compute_cba_metrics(cba_players, cba_teams, cba_bios; min_games = 15, min_minutes = 300.0)
    fiba_df = compute_fiba_metrics(fiba_boxscores, fiba_games, fiba_rosters)
    sel_panel = build_selection_panel(cba_df, fiba_df, fiba_rosters)
    trans_panel = build_translation_panel(cba_df, fiba_df)

    # Crosswalk audit: share of active FIBA CBA-pathway player-competitions matched to CBA seasons
    fiba_cba_stints = unique(
        fiba_df[(fiba_df.pathway .== "CBA") .& (fiba_df.has_played .== true) .& (fiba_df.minutes .>= 3.0), [:canonical_id, :competition_slug]],
    )
    matched_stints = unique(trans_panel[!, [:canonical_id, :competition_slug]])
    match_rate = nrow(fiba_cba_stints) > 0 ? nrow(matched_stints) / nrow(fiba_cba_stints) : 1.0
    @info "Crosswalk audit" fiba_cba_stints = nrow(fiba_cba_stints) matched = nrow(matched_stints) match_rate = round(100 * match_rate; digits = 1)

    @info "Step 3/6: Auditing selection coverage, snubs, and reaches..."
    audit_res = audit_selection_coverage(sel_panel)

    @info "Step 4/6: Fitting selection probability models (M1/M2) and CBA->FIBA translation LMMs..."
    sel_res = fit_selection_models(sel_panel)
    trans_res = fit_translation_models(trans_panel, fiba_df)

    @info "Step 5/6: Computing counterfactual optimal available rosters and player case studies..."
    cf_df = compute_counterfactual_rosters(sel_panel, trans_res)
    cases = build_player_case_studies(sel_panel, trans_panel, fiba_df)

    # Sensitivity check across min_minutes = 200 vs 300 vs 500
    sens_rows = NamedTuple[]
    for mm in (200.0, 300.0, 500.0)
        cba_s = compute_cba_metrics(cba_players, cba_teams, cba_bios; min_games = 12, min_minutes = mm)
        sp_s = build_selection_panel(cba_s, fiba_df, fiba_rosters)
        au_s = audit_selection_coverage(sp_s)
        all_row = au_s.position_summary[(au_s.position_summary.event_class .== "All") .& (au_s.position_summary.position_group .== "All"), :]
        maj_row = au_s.position_summary[(au_s.position_summary.event_class .== "Major") .& (au_s.position_summary.position_group .== "All"), :]
        push!(
            sens_rows,
            (
                min_minutes = mm,
                n_pool_all = nrow(sp_s),
                all_top5_avail_hit = nrow(all_row) > 0 ? all_row.top5_vorp_avail_hit[1] : NaN,
                all_median_rank = nrow(all_row) > 0 ? all_row.median_rank_vorp[1] : NaN,
                major_top5_avail_hit = nrow(maj_row) > 0 ? maj_row.top5_vorp_avail_hit[1] : NaN,
                major_median_rank = nrow(maj_row) > 0 ? maj_row.median_rank_vorp[1] : NaN,
            ),
        )
    end
    sens_df = DataFrame(sens_rows)

    @info "Step 6/6: Rendering 8 publication-quality Makie figures and exporting results.json..."
    fig_files = Dict(
        "fig1" => "fig1_selection_rank_distribution.svg",
        "fig2" => "fig2_selection_probability_curves.svg",
        "fig3" => "fig3_selection_bias_forest.svg",
        "fig4" => "fig4_snubs_and_reaches_quadrant.svg",
        "fig5" => "fig5_cba_fiba_translation.svg",
        "fig6" => "fig6_skill_translation_heatmap.svg",
        "fig7" => "fig7_counterfactual_roster_gap.svg",
        "fig8" => "fig8_coach_era_timeline.svg",
    )

    save_figure_pair(plot_selection_rank_distribution(sel_panel), joinpath(fig_dir, "fig1_selection_rank_distribution"))
    save_figure_pair(plot_selection_probability_curves(sel_res), joinpath(fig_dir, "fig2_selection_probability_curves"))
    save_figure_pair(plot_selection_bias_forest(sel_res), joinpath(fig_dir, "fig3_selection_bias_forest"))
    save_figure_pair(plot_snubs_and_reaches_quadrant(sel_panel), joinpath(fig_dir, "fig4_snubs_and_reaches_quadrant"))
    save_figure_pair(plot_cba_fiba_translation(trans_res), joinpath(fig_dir, "fig5_cba_fiba_translation"))
    save_figure_pair(plot_skill_translation_heatmap(trans_res), joinpath(fig_dir, "fig6_skill_translation_heatmap"))
    save_figure_pair(plot_counterfactual_roster_gap(cf_df), joinpath(fig_dir, "fig7_counterfactual_roster_gap"))
    save_figure_pair(plot_coach_era_timeline(audit_res, fiba_df), joinpath(fig_dir, "fig8_coach_era_timeline"))

    # Top CBA leaders snapshot in latest season (2026) and key historical seasons
    latest_cba = sort(cba_df[(cba_df.season .== maximum(cba_df.season)) .& (cba_df.is_qualified .== true), :], :vorp_dom; rev = true)

    payload = Dict(
        "generated_at" => string(Dates.now()),
        "dataset" => Dict(
            "cba_seasons_min" => minimum(cba_df.season),
            "cba_seasons_max" => maximum(cba_df.season),
            "n_cba_raw_rows" => nrow(cba_players),
            "n_cba_domestic_rows" => nrow(cba_df),
            "n_cba_qualified_rows" => sum(cba_df.is_qualified),
            "n_cba_unique_domestic_players" => length(unique(cba_df.canonical_id)),
            "n_cba_teams_seasons" => nrow(cba_teams),
            "n_fiba_competitions" => length(unique(fiba_games.competition_slug)),
            "n_fiba_games" => nrow(fiba_games),
            "n_fiba_wins" => sum(fiba_games.china_win),
            "n_fiba_losses" => nrow(fiba_games) - sum(fiba_games.china_win),
            "n_fiba_player_games" => nrow(fiba_df[fiba_df.has_played .== true, :]),
            "n_selection_panel_rows" => nrow(sel_panel),
            "n_translation_panel_rows" => nrow(trans_panel),
            "crosswalk_match_rate" => _clean_val(match_rate),
            "mean_import_usg_share" => _clean_val(mean(cba_df[cba_df.is_qualified .== true, :team_import_usg_share])),
        ),
        "selection_audit" => Dict(
            "position_summary" => df_to_records(audit_res.position_summary),
            "competition_summary" => df_to_records(audit_res.competition_summary),
            "top_snubs" => df_to_records(first(audit_res.snubs, min(25, nrow(audit_res.snubs)))),
            "unavailable_stars" => df_to_records(first(audit_res.unavailable, min(20, nrow(audit_res.unavailable)))),
            "top_reaches" => df_to_records(first(audit_res.reaches, min(20, nrow(audit_res.reaches)))),
            "threshold_sensitivity" => df_to_records(sens_df),
        ),
        "selection_models" => Dict(
            "auc_m1_all" => _clean_val(sel_res.m1_all.auc),
            "auc_m2_all" => _clean_val(sel_res.m2_all.auc),
            "auc_m2_major" => _clean_val(sel_res.m2_major.auc),
            "auc_m2_qualifier" => _clean_val(sel_res.m2_qual.auc),
            "n_m2_all" => sel_res.m2_all.n,
            "n_pos_m2_all" => sel_res.m2_all.n_pos,
            "coefficients" => df_to_records(sel_res.coef_table),
        ),
        "translation_models" => Dict(
            "tier_summary" => df_to_records(trans_res.tier_summary),
            "skill_slopes" => df_to_records(trans_res.skill_slopes),
            "coefficients" => df_to_records(trans_res.coef_table),
        ),
        "counterfactual_rosters" => Dict(
            "by_competition" => df_to_records(cf_df),
            "mean_selection_gap_eff40" => nrow(cf_df) > 0 ? _clean_val(mean(cf_df.selection_gap_eff40)) : nothing,
            "major_mean_selection_gap_eff40" => let m = cf_df[cf_df.event_class .== "Major", :]; nrow(m) > 0 ? _clean_val(mean(m.selection_gap_eff40)) : nothing end,
            "mean_roster_overlap_pct" => nrow(cf_df) > 0 ? _clean_val(mean(cf_df.overlap_pct)) : nothing,
        ),
        "case_studies" => Dict(
            "nt_profiles" => df_to_records(first(cases.nt_profiles, min(25, nrow(cases.nt_profiles)))),
            "recurring_snubs" => df_to_records(first(cases.top_snubs, min(20, nrow(cases.top_snubs)))),
            "non_cba_profiles" => df_to_records(cases.non_cba_profiles),
            "latest_cba_top15" => df_to_records(first(latest_cba[!, [:canonical_id, :player_name, :player_name_zh, :position_group, :team_name, :ppg, :ts_pct, :pos_z_eff, :vorp_dom, :rank_vorp, :rank_eff]], min(15, nrow(latest_cba)))),
        ),
        "figures" => fig_files,
    )

    out_json = joinpath(out_dir, "results.json")
    open(out_json, "w") do io
        JSON.print(io, payload, 2)
    end

    @info "NationalTeam study completed!" results = out_json fiba_games = nrow(fiba_games) crosswalk_pct = round(100 * match_rate; digits = 1)
    return payload
end

if abspath(PROGRAM_FILE) == @__FILE__
    let cba_p = nothing, cba_t = nothing, cba_b = nothing, fiba_b = nothing, fiba_g = nothing, fiba_r = nothing, force_fetch = false, out_dir = joinpath(@__DIR__, "artifacts")
        for arg in ARGS
            if startswith(arg, "--cba-players-parquet=")
                cba_p = split(arg, "="; limit = 2)[2]
            elseif startswith(arg, "--cba-teams-parquet=")
                cba_t = split(arg, "="; limit = 2)[2]
            elseif startswith(arg, "--cba-bios-parquet=")
                cba_b = split(arg, "="; limit = 2)[2]
            elseif startswith(arg, "--fiba-box-parquet=")
                fiba_b = split(arg, "="; limit = 2)[2]
            elseif startswith(arg, "--fiba-games-parquet=")
                fiba_g = split(arg, "="; limit = 2)[2]
            elseif startswith(arg, "--fiba-rosters-parquet=")
                fiba_r = split(arg, "="; limit = 2)[2]
            elseif startswith(arg, "--out-dir=")
                out_dir = split(arg, "="; limit = 2)[2]
            elseif arg == "--force-fetch"
                force_fetch = true
            else
                throw(ArgumentError("Unknown argument: $arg"))
            end
        end
        run_nationalteam_study(;
            cba_players_parquet = cba_p,
            cba_teams_parquet = cba_t,
            cba_bios_parquet = cba_b,
            fiba_box_parquet = fiba_b,
            fiba_games_parquet = fiba_g,
            fiba_rosters_parquet = fiba_r,
            out_dir = out_dir,
            force_fetch = force_fetch,
        )
    end
end
