# Reproducible analysis runner for Topic 7:
# Jonathan Kuminga Career Fit ("淮北为枳、淮南为橘") & NBA Fair Market Salary Valuation
# Run via: julia --project=articles articles/kuminga/run.jl

using Basketball
using Basketball.Kuminga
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

function _nt_to_dict(nt::NamedTuple)
    d = Dict{String, Any}()
    for k in keys(nt)
        d[String(k)] = _clean_val(getfield(nt, k))
    end
    return d
end

function save_figure_pair(fig, basepath::AbstractString)
    CairoMakie.save(basepath * ".svg", fig)
    CairoMakie.save(basepath * ".png", fig; px_per_unit = 2)
end

function run_kuminga_study(;
    seasons = 2022:2027,
    parquet_dir::Union{Nothing, AbstractString} = nothing,
    contracts_csv::Union{Nothing, AbstractString} = nothing,
    out_dir::AbstractString = joinpath(@__DIR__, "artifacts"),
    force_fetch::Bool = false,
)
    fig_dir = joinpath(out_dir, "figures")
    isdir(fig_dir) && rm(fig_dir; recursive = true, force = true)
    mkpath(fig_dir)

    rng = MersenneTwister(2027)

    @info "Step 1/6: Fetching multi-season NBA player evaluation suite (2022–2027) & 2026–27 NBA contracts..."
    data = fetch_nba_player_profiles(; seasons = seasons, force = force_fetch, parquet_dir = parquet_dir)
    contracts = fetch_nba_contracts(; season = 2027, force = force_fetch, csv_path = contracts_csv)

    @info "Step 2/6: Computing Kuminga stint splits, Synergy playtype evolution & AWS Shot Quality / Gravity profile..."
    stints = build_kuminga_stint_splits(data)
    playtypes = build_playtype_evolution(data)
    shot_grav = build_kuminga_shot_gravity_profile(data)

    @info "Step 3/6: Auditing GSW / ATL / MIN team ecosystems, 2-man/5-man WOWY lineups & MIN peer roster..."
    ecosystem = build_team_ecosystem_comparison(data)
    wowy = build_wowy_lineup_audit(data; min_poss_duo = 100.0, min_poss_5man = 30.0)

    @info "Step 4/6: Fitting multi-season MixedModels role-efficiency curves, Oaxaca game decomposition & team-changer benchmarks..."
    role_lmm = fit_role_efficiency_models(data; seasons = seasons, min_minutes = 400.0)
    game_decomp = fit_kuminga_game_decomposition(data)
    changers = analyze_league_team_changers(data; seasons = seasons, min_minutes_prev = 400.0, min_minutes_curr = 200.0)

    @info "Step 5/6: Building 2026–27 veteran salary pricing models, nearest-neighbor comparables & Kuminga valuation ladder..."
    panels = build_salary_modeling_panel(data, contracts; cap_2027 = NBA_SALARY_CAP_2027)
    sal_models = fit_salary_valuation_models(panels; k_folds = 5, lambda = 8.0, cap_2027 = NBA_SALARY_CAP_2027, rng = rng)
    comps = find_salary_comparables(panels.panel_2027; k = 12)
    valuations = evaluate_kuminga_valuations(sal_models, comps, stints, panels; cap_2027 = NBA_SALARY_CAP_2027)

    @info "Step 6/6: Rendering 6 publication-quality SVG + PNG figures..."
    fig_files = Dict(
        "fig1" => "fig1_career_trajectory.svg",
        "fig2" => "fig2_role_playtypes_gravity.svg",
        "fig3" => "fig3_ecosystem_wowy_oaxaca.svg",
        "fig4" => "fig4_team_changers_benchmark.svg",
        "fig5" => "fig5_salary_market_curve.svg",
        "fig6" => "fig6_valuation_ladder_comps.svg",
    )
    save_figure_pair(plot_kuminga_career_trajectory(stints), joinpath(fig_dir, "fig1_career_trajectory"))
    save_figure_pair(plot_kuminga_role_playtypes(playtypes, shot_grav), joinpath(fig_dir, "fig2_role_playtypes_gravity"))
    save_figure_pair(plot_kuminga_ecosystem_wowy(wowy, game_decomp), joinpath(fig_dir, "fig3_ecosystem_wowy_oaxaca"))
    save_figure_pair(plot_team_changers_benchmark(changers), joinpath(fig_dir, "fig4_team_changers_benchmark"))
    save_figure_pair(plot_salary_market_curve(sal_models), joinpath(fig_dir, "fig5_salary_market_curve"))
    save_figure_pair(plot_kuminga_valuation_comps(valuations, comps), joinpath(fig_dir, "fig6_valuation_ladder_comps"))

    # Extract concise Kuminga & MIN teammate highlights for results.json
    min_sal_peers = filter(r -> r.team_abbreviation == "MIN", sal_models.predictions_2027)
    sort!(min_sal_peers, :actual_salary_m; rev = true)

    top_underpaid_27 = first(sal_models.predictions_2027, min(12, nrow(sal_models.predictions_2027)))
    k_pred_27 = filter(r -> r.is_kuminga, sal_models.predictions_2027)
    k_pred_26 = filter(r -> r.is_kuminga, sal_models.predictions_2026)

    top_changers = first(changers.changers, min(10, nrow(changers.changers)))
    bot_changers = last(changers.changers, min(8, nrow(changers.changers)))
    kum_changer_row = filter(r -> r.is_kuminga, changers.changers)

    payload = Dict(
        "generated_at" => string(Dates.now()),
        "dataset" => Dict(
            "seasons" => collect(seasons),
            "salary_cap_2027" => NBA_SALARY_CAP_2027,
            "n_contracts" => nrow(contracts),
            "n_matched_2026" => panels.n_matched_2026,
            "n_vet_2026" => panels.n_vet_2026,
            "n_matched_2027" => panels.n_matched_2027,
            "n_vet_2027" => panels.n_vet_2027,
            "n_kuminga_reg_games" => game_decomp.n_games,
            "n_lmm_obs" => role_lmm.n_obs,
            "n_lmm_players" => role_lmm.n_players,
            "n_team_changers" => changers.n_changers,
        ),
        "career" => Dict(
            "stints" => df_to_records(stints),
            "playtype_details" => df_to_records(playtypes.details),
            "playtype_summary" => df_to_records(playtypes.summary),
            "shot_diet" => df_to_records(shot_grav.shot_diet),
            "shot_quality_2027" => _nt_to_dict(shot_grav.shot_quality_2027),
            "gravity_2027" => _nt_to_dict(shot_grav.gravity_2027),
        ),
        "ecosystem" => Dict(
            "team_history" => df_to_records(ecosystem.team_history),
            "with_without" => df_to_records(ecosystem.with_without),
            "min_peers" => df_to_records(ecosystem.min_peers),
            "kuminga_duos" => df_to_records(wowy.kuminga_duos),
            "kuminga_duo_summary" => df_to_records(wowy.kuminga_duo_summary),
            "kuminga_5man" => df_to_records(wowy.kuminga_5man),
            "duo_model_r2" => _clean_val(wowy.duo_model_r2),
            "n_league_duos" => wowy.n_league_duos,
            "duo_model_coefs" => df_to_records(wowy.duo_model_coefs),
        ),
        "models" => Dict(
            "role_lmm_coefs" => df_to_records(role_lmm.coefficients),
            "role_lmm_re_sd_ts_pp" => _clean_val(role_lmm.re_sd_ts_pp),
            "role_lmm_re_sd_rel_net" => _clean_val(role_lmm.re_sd_rel_net),
            "usage_ts_curve" => df_to_records(role_lmm.usage_ts_curve),
            "game_decomp_r2_pm" => _clean_val(game_decomp.r2_pm),
            "game_decomp_r2_ts" => _clean_val(game_decomp.r2_ts),
            "game_decomp_coefs" => df_to_records(game_decomp.coefficients),
            "oaxaca_decomposition" => df_to_records(game_decomp.decomposition),
            "game_stint_averages" => df_to_records(game_decomp.stint_averages),
            "changers_corr_team_net" => _clean_val(changers.corr_team_vs_player_net),
            "changers_corr_usg_ts" => _clean_val(changers.corr_usg_vs_ts),
            "changers_median_delta_net" => _clean_val(changers.median_delta_net),
            "changers_median_delta_rel_net" => _clean_val(changers.median_delta_rel_net),
            "kuminga_gsw_to_min_changer" => _nt_to_dict(changers.kuminga_gsw_to_min),
            "kuminga_atl_to_min_changer" => df_to_records(kum_changer_row),
            "top_changers" => df_to_records(top_changers),
            "bottom_changers" => df_to_records(bot_changers),
        ),
        "valuation" => Dict(
            "cv_summary" => df_to_records(sal_models.cv_summary),
            "feature_weights" => df_to_records(sal_models.feature_weights),
            "rookie_discount" => _nt_to_dict(sal_models.rookie_discount),
            "kuminga_pred_2026" => df_to_records(k_pred_26),
            "kuminga_pred_2027" => df_to_records(k_pred_27),
            "min_salary_peers" => df_to_records(min_sal_peers),
            "top_underpaid_2027" => df_to_records(top_underpaid_27),
            "comparables" => df_to_records(comps.comparables),
            "comps_summary" => Dict(
                "n_pool" => comps.n_pool,
                "median_salary_m" => _clean_val(comps.median_salary_m),
                "mean_salary_m" => _clean_val(comps.mean_salary_m),
                "q25_salary_m" => _clean_val(comps.q25_salary_m),
                "q75_salary_m" => _clean_val(comps.q75_salary_m),
                "median_cap_pct" => _clean_val(comps.median_cap_pct),
            ),
            "valuation_ladder" => df_to_records(valuations),
        ),
        "figures" => fig_files,
    )

    out_json = joinpath(out_dir, "results.json")
    open(out_json, "w") do io
        JSON.print(io, payload, 2)
    end

    @info "Kuminga study completed!" results = out_json n_contracts = nrow(contracts) n_vet_2026 = panels.n_vet_2026 n_vet_2027 = panels.n_vet_2027
    return payload
end

if abspath(PROGRAM_FILE) == @__FILE__
    let parquet_dir = nothing, contracts_csv = nothing, force_fetch = false, out_dir = joinpath(@__DIR__, "artifacts")
        for arg in ARGS
            if startswith(arg, "--parquet-dir=")
                parquet_dir = split(arg, "="; limit = 2)[2]
            elseif startswith(arg, "--contracts-csv=")
                contracts_csv = split(arg, "="; limit = 2)[2]
            elseif startswith(arg, "--out=") || startswith(arg, "--out-dir=")
                out_dir = split(arg, "="; limit = 2)[2]
            elseif arg == "--force-fetch"
                force_fetch = true
            else
                throw(ArgumentError("Unknown argument: $arg"))
            end
        end
        run_kuminga_study(; parquet_dir = parquet_dir, contracts_csv = contracts_csv, out_dir = out_dir, force_fetch = force_fetch)
    end
end
