# Reproducible analysis runner for Topic 3: The Hot Hand & Shooting Streaks (2024-25 NBA Season)
# Run via: julia --project=articles articles/hothand/run.jl

using Basketball
using Basketball.HotHand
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

function _serialize_overdispersion(od::OverdispersionResult)
    return Dict(
        "label" => od.label,
        "n_games" => od.n_games,
        "n_shots" => od.n_shots,
        "min_shots_game" => od.min_shots_game,
        "dispersion_ratio" => _clean_val(od.dispersion_ratio),
        "mean_abs_z" => _clean_val(od.mean_abs_z),
        "frac_gt_2sd" => _clean_val(od.frac_gt_2sd),
        "expected_frac_gt_2sd" => _clean_val(od.expected_frac_gt_2sd),
        "sigma_game" => _clean_val(od.sigma_game),
        "sigma_ci_low" => _clean_val(od.sigma_ci_low),
        "sigma_ci_high" => _clean_val(od.sigma_ci_high),
        "ll_null" => _clean_val(od.ll_null),
        "ll_alt" => _clean_val(od.ll_alt),
        "lrt_stat" => _clean_val(od.lrt_stat),
        "p_value" => _clean_val(od.p_value),
        "base_pct" => _clean_val(od.base_pct),
        "plus_1sd_pp" => _clean_val(od.plus_1sd_pp),
        "minus_1sd_pp" => _clean_val(od.minus_1sd_pp),
    )
end

function _serialize_hmm(h::ZoneHMMResult)
    return Dict(
        "label" => h.label,
        "n_games" => h.n_games,
        "n_shots" => h.n_shots,
        "p01" => _clean_val(h.p01),
        "p11" => _clean_val(h.p11),
        "pi_zone" => _clean_val(h.pi_zone),
        "expected_zone_shots" => _clean_val(h.expected_zone_shots),
        "logit_gap" => _clean_val(h.logit_gap),
        "delta_normal" => _clean_val(h.delta_normal),
        "delta_zone" => _clean_val(h.delta_zone),
        "ll_null" => _clean_val(h.ll_null),
        "ll_hmm" => _clean_val(h.ll_hmm),
        "lrt_stat" => _clean_val(h.lrt_stat),
        "p_value" => _clean_val(h.p_value),
        "aic_null" => _clean_val(h.aic_null),
        "aic_hmm" => _clean_val(h.aic_hmm),
        "bic_null" => _clean_val(h.bic_null),
        "bic_hmm" => _clean_val(h.bic_hmm),
        "base_pct" => _clean_val(h.base_pct),
        "normal_pct" => _clean_val(h.normal_pct),
        "zone_pct" => _clean_val(h.zone_pct),
        "zone_boost_pp" => _clean_val(h.zone_boost_pp),
    )
end

function _serialize_game_summary(s::NamedTuple)
    return Dict(
        "game_id" => s.game_id,
        "game_date" => s.game_date,
        "team_abbrev" => s.team_abbrev,
        "opp_team_abbrev" => s.opp_team_abbrev,
        "is_home" => s.is_home,
        "fga" => s.fga,
        "fgm" => s.fgm,
        "fg_pct" => _clean_val(s.fg_pct),
        "fg3a" => s.fg3a,
        "fg3m" => s.fg3m,
        "expected_makes" => _clean_val(s.expected_makes),
        "excess_makes" => _clean_val(s.excess_makes),
        "max_make_streak" => s.max_make_streak,
        "peak_zone_prob" => _clean_val(s.peak_zone_prob),
        "prob_ge_obs" => _clean_val(s.prob_ge_obs),
        "prob_le_obs" => _clean_val(s.prob_le_obs),
    )
end

function _serialize_case(c::PlayerCaseResult)
    return Dict(
        "player_name" => c.player_name,
        "player_id" => c.player_id,
        "n_games" => c.n_games,
        "fga" => c.fga,
        "fgm" => c.fgm,
        "fg_pct" => _clean_val(c.fg_pct),
        "fg3a" => c.fg3a,
        "fg3m" => c.fg3m,
        "fg3_pct" => _clean_val(c.fg3_pct),
        "three_pt_rate" => _clean_val(c.three_pt_rate),
        "fta" => c.fta,
        "ftm" => c.ftm,
        "ft_pct" => _clean_val(c.ft_pct),
        "mean_dist" => _clean_val(c.mean_dist),
        "mean_xfg" => _clean_val(c.mean_xfg),
        "raw_k1_diff_pp" => _clean_val(c.raw_k1_diff_pp),
        "heat_check_k1_pp" => _clean_val(c.heat_check_k1_pp),
        "heat_check_dist_ft" => _clean_val(c.heat_check_dist_ft),
        "heat_check_3pr_pp" => _clean_val(c.heat_check_3pr_pp),
        "debiased_resid_k1_pp" => _clean_val(c.debiased_resid_k1_pp),
        "resid_k1_p_value" => _clean_val(c.resid_k1_p_value),
        "ft_pair_diff_pp" => _clean_val(c.ft_pair_diff_pp),
        "ft_pair_n" => c.ft_pair_n,
        "dispersion_ratio" => _clean_val(c.dispersion_ratio),
        "sigma_game" => _clean_val(c.sigma_game),
        "sigma_p_value" => _clean_val(c.sigma_p_value),
        "hottest_game" => _serialize_game_summary(c.hottest_summary),
        "coldest_game" => _serialize_game_summary(c.coldest_summary),
    )
end

function run_hothand_study(;
    season::Int = 2025,
    parquet_path::Union{Nothing, AbstractString} = nothing,
    out_dir::AbstractString = joinpath(@__DIR__, "artifacts"),
    force_fetch::Bool = false,
    n_perm::Int = 1000,
)
    fig_dir = joinpath(out_dir, "figures")
    isdir(fig_dir) && rm(fig_dir; recursive = true, force = true)
    mkpath(fig_dir)

    rng = MersenneTwister(2025)

    @info "Step 1/7: Loading NBA play-by-play shot data for season $(season_string(season))..."
    shots = fetch_nba_pbp_shots(; season = season, season_type = 2, force = force_fetch, parquet_path = parquet_path)

    @info "Step 2/7: Building chronological FG and FT within-game sequences..."
    fg_df = build_fg_sequences(shots; exclude_heaves = true)
    ft_df = build_ft_sequences(shots)
    @info "Sequences built" n_total_shots = nrow(shots) n_fg = nrow(fg_df) n_ft = nrow(ft_df) n_games = length(unique(shots.game_id)) n_players = length(unique(fg_df.player_id))

    @info "Step 3/7: Simulating Miller-Sanjurjo finite-sample bias & pure random streak probabilities..."
    lg_fg_pct = round(mean(fg_df.made); digits = 3)
    ms_sim = miller_sanjurjo_simulation(; n_grid = [6, 10, 15, 20, 30], k_grid = [1, 2, 3], p = lg_fg_pct, n_reps = 10_000, rng = rng)
    streak_probs = random_streak_probabilities(; n_grid = [10, 15, 20, 25], streak_grid = [3, 4, 5, 6], p = lg_fg_pct, n_reps = 20_000, rng = rng)

    @info "Step 4/7: Fitting pre-shot xFG model (strictly leak-free)..."
    xfg_res = fit_xfg_model!(fg_df)
    @info "xFG fitted" brier = round(xfg_res.brier_score; digits = 5) baseline_brier = round(xfg_res.baseline_brier; digits = 5) log_loss = round(xfg_res.log_loss; digits = 5)

    @info "Step 5/7: Running Free-Throw, Field-Goal Streak/Heat-Check, and Subgroup models..."
    ft_res = analyze_ft_hothand(ft_df; n_perm = n_perm, rng = rng)
    fg_streaks = analyze_fg_streaks(fg_df; k_values = [1, 2, 3], n_perm = n_perm, rng = rng)
    subgroups = analyze_subgroup_hothand(fg_df; n_perm = min(400, n_perm), rng = rng)

    @info "Step 6/7: Fitting game-level Gauss-Hermite overdispersion & 2-state Zone HMM..."
    od_all = analyze_game_overdispersion(fg_df; min_shots_game = 6, label = "All Field Goals")
    fg_3p = filter(r -> r.is_three, fg_df)
    od_3p = analyze_game_overdispersion(fg_3p; min_shots_game = 4, label = "3-Pointers")
    od_ft = analyze_game_overdispersion(ft_df; min_shots_game = 4, label = "Free Throws", logit_col = :logo_ft_logit)

    hmm_all = fit_zone_hmm(fg_df; min_shots_game = 4, label = "All Field Goals")
    hmm_3p = fit_zone_hmm(fg_3p; min_shots_game = 3, label = "3-Pointers")
    @info "Latent state models complete" sigma_all = round(od_all.sigma_game; digits = 4) lrt_p_all = od_all.p_value hmm_gap = round(hmm_all.logit_gap; digits = 4) hmm_lrt = round(hmm_all.lrt_stat; digits = 2)

    @info "Step 7/7: Running Stephen Curry, Giannis Antetokounmpo & high-volume star case studies..."
    curry_case = analyze_player_case(fg_df, ft_df, "Stephen Curry", hmm_all; n_perm = n_perm, min_game_fga = 10, rng = rng)
    giannis_case = analyze_player_case(fg_df, ft_df, "Giannis Antetokounmpo", hmm_all; n_perm = n_perm, min_game_fga = 10, rng = rng)
    league_stars = league_star_comparison(fg_df, ft_df; min_fga = 950, n_perm = min(400, n_perm), rng = rng)

    fig_files = Dict(
        "fig1_miller_sanjurjo" => "fig1_miller_sanjurjo.svg",
        "fig2_free_throw" => "fig2_free_throw.svg",
        "fig3_xfg_calibration" => "fig3_xfg_calibration.svg",
        "fig4_heat_check_vs_hothand" => "fig4_heat_check_vs_hothand.svg",
        "fig5_shot_type_decay" => "fig5_shot_type_decay.svg",
        "fig6_overdispersion_hmm" => "fig6_overdispersion_hmm.svg",
        "fig7_curry_vs_giannis" => "fig7_curry_vs_giannis.svg",
        "fig8_zone_timelines" => "fig8_zone_timelines.svg",
    )

    save_figure_pair(plot_miller_sanjurjo_bias(ms_sim, streak_probs), joinpath(fig_dir, "fig1_miller_sanjurjo"))
    save_figure_pair(plot_free_throw_hothand(ft_res), joinpath(fig_dir, "fig2_free_throw"))
    save_figure_pair(plot_xfg_calibration_and_zones(xfg_res), joinpath(fig_dir, "fig3_xfg_calibration"))
    save_figure_pair(plot_heat_check_vs_hothand(fg_streaks), joinpath(fig_dir, "fig4_heat_check_vs_hothand"))
    save_figure_pair(plot_shot_type_and_decay(subgroups), joinpath(fig_dir, "fig5_shot_type_decay"))
    save_figure_pair(plot_game_overdispersion_and_hmm(od_all, od_3p, od_ft, hmm_all), joinpath(fig_dir, "fig6_overdispersion_hmm"))
    save_figure_pair(plot_curry_vs_giannis_profile(curry_case, giannis_case, league_stars), joinpath(fig_dir, "fig7_curry_vs_giannis"))
    save_figure_pair(plot_zone_game_timelines(curry_case, giannis_case), joinpath(fig_dir, "fig8_zone_timelines"))

    payload = Dict(
        "generated_at" => string(Dates.now()),
        "dataset" => Dict(
            "season" => season,
            "season_label" => season_string(season),
            "n_games" => length(unique(shots.game_id)),
            "n_players_fg" => length(unique(fg_df.player_id)),
            "n_total_shots" => nrow(shots),
            "n_fg" => nrow(fg_df),
            "n_3pt" => count(fg_df.is_three),
            "n_2pt" => count(.!fg_df.is_three),
            "n_ft" => nrow(ft_df),
            "league_fg_pct" => mean(fg_df.made),
            "league_3p_pct" => mean(fg_3p.made),
            "league_ft_pct" => mean(ft_df.made),
            "n_perm" => n_perm,
        ),
        "theory_simulations" => Dict(
            "miller_sanjurjo" => df_to_records(ms_sim),
            "random_streaks" => df_to_records(streak_probs),
        ),
        "xfg_model" => Dict(
            "brier_score" => xfg_res.brier_score,
            "baseline_brier" => xfg_res.baseline_brier,
            "brier_skill_score" => 1.0 - xfg_res.brier_score / xfg_res.baseline_brier,
            "log_loss" => xfg_res.log_loss,
            "calibration_table" => df_to_records(xfg_res.calibration_table),
            "zone_summary" => df_to_records(xfg_res.zone_summary),
        ),
        "free_throw" => Dict(
            "n_ft_total" => ft_res.n_ft_total,
            "n_pairs" => ft_res.n_pairs,
            "pct_shot1" => ft_res.pct_shot1,
            "pct_shot2" => ft_res.pct_shot2,
            "warmup_jump_pp" => ft_res.warmup_jump_pp,
            "naive_p2_given_make" => ft_res.naive_p2_given_make,
            "naive_p2_given_miss" => ft_res.naive_p2_given_miss,
            "naive_pair_diff_pp" => ft_res.naive_pair_diff_pp,
            "cmh_n_players" => ft_res.cmh_n_players,
            "cmh_diff_pp" => ft_res.cmh_diff_pp,
            "cmh_se_pp" => ft_res.cmh_se_pp,
            "cmh_z" => ft_res.cmh_z,
            "cmh_p_value" => ft_res.cmh_p_value,
            "glm_prev_make_logit" => ft_res.glm_prev_make_logit,
            "glm_prev_make_se" => ft_res.glm_prev_make_se,
            "glm_prev_make_p_value" => ft_res.glm_prev_make_p_value,
            "glm_marginal_pp" => ft_res.glm_marginal_pp,
            "seq_table" => df_to_records(ft_res.seq_table),
            "trip_slot_table" => df_to_records(ft_res.trip_slot_table),
        ),
        "field_goal" => Dict(
            "streak_profile" => df_to_records(fg_streaks.streak_profile),
            "contrast_table" => df_to_records(fg_streaks.contrast_table),
            "logistic_table" => df_to_records(fg_streaks.logistic_table),
            "prev_make_logit" => fg_streaks.prev_make_logit,
            "prev_make_se" => fg_streaks.prev_make_se,
            "prev_make_p_value" => fg_streaks.prev_make_p_value,
            "prev_make_pp" => fg_streaks.prev_make_pp,
            "subgroups" => df_to_records(subgroups),
        ),
        "latent_state" => Dict(
            "overdispersion_all" => _serialize_overdispersion(od_all),
            "overdispersion_3p" => _serialize_overdispersion(od_3p),
            "overdispersion_ft" => _serialize_overdispersion(od_ft),
            "hmm_all" => _serialize_hmm(hmm_all),
            "hmm_3p" => _serialize_hmm(hmm_3p),
        ),
        "case_studies" => Dict(
            "curry" => _serialize_case(curry_case),
            "giannis" => _serialize_case(giannis_case),
            "league_stars" => df_to_records(first(league_stars, min(15, nrow(league_stars)))),
        ),
        "figures" => fig_files,
    )

    out_json = joinpath(out_dir, "results.json")
    open(out_json, "w") do io
        JSON.print(io, payload, 2)
    end
    @info "Saved Hot Hand artifacts cleanly!" results = out_json figures_dir = fig_dir
    return payload
end

if abspath(PROGRAM_FILE) == @__FILE__
    let season = 2025, parquet_path = nothing, force_fetch = false, n_perm = 1000
        for arg in ARGS
            if startswith(arg, "--season=")
                season = parse(Int, split(arg, "="; limit = 2)[2])
            elseif startswith(arg, "--parquet=")
                parquet_path = split(arg, "="; limit = 2)[2]
            elseif arg == "--force-fetch"
                force_fetch = true
            elseif startswith(arg, "--n-perm=")
                n_perm = parse(Int, split(arg, "="; limit = 2)[2])
            else
                throw(ArgumentError("Unknown argument: $arg"))
            end
        end
        run_hothand_study(; season = season, parquet_path = parquet_path, force_fetch = force_fetch, n_perm = n_perm)
    end
end
