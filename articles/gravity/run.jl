# Reproducible analysis runner for Topic 6:
# NBA Offensive Gravity & Defensive Coverage Game Theory (2025–26 & 2026–27)
# Run via: julia --project=articles articles/gravity/run.jl

using Basketball
using Basketball.Gravity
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

function run_gravity_study(;
    seasons = (2026, 2027),
    parquet_dir::Union{Nothing, AbstractString} = nothing,
    out_dir::AbstractString = joinpath(@__DIR__, "artifacts"),
    force_fetch::Bool = false,
)
    fig_dir = joinpath(out_dir, "figures")
    isdir(fig_dir) && rm(fig_dir; recursive = true, force = true)
    mkpath(fig_dir)

    rng = MersenneTwister(2026)

    @info "Step 1/6: Fetching & validating 2025–26 and 2026–27 NBA Gravity, Shot Quality, Lineup & Game Log data..."
    data = fetch_nba_gravity_data(; seasons = seasons, force = force_fetch, parquet_dir = parquet_dir)

    @info "Step 2/6: Building player gravity panel, fitting cross-validated imputation model, and checking playoff shifts..."
    panel = build_player_gravity_panel(data; min_minutes = 150.0)
    imp_model = fit_gravity_imputation_model(panel; k_folds = 5, lambda = 12.0, rng = rng)
    enrich_imputed_gravity!(panel, imp_model)
    po_shift = build_playoff_gravity_shift(data; season = 2026)

    @info "Imputation CV R²" total = round(imp_model.cv_metrics[:total].r2_cv; digits = 3) on_perim = round(imp_model.cv_metrics[:on_perim].r2_cv; digits = 3) off_perim = round(imp_model.cv_metrics[:off_perim].r2_cv; digits = 3)

    @info "Step 3/6: Fitting Shot Quality defender-pressure models..."
    sq_res = fit_shot_quality_pressure_models(panel; min_fga = 150)

    @info "Step 4/6: Building 5-man & 2-man lineup panels and fitting Gravity × Void interaction regressions..."
    lin5 = build_lineup_gravity_panel(data, panel; group_quantity = 5, min_poss = 40.0, season_type = "regular")
    duos = build_duo_splits(data, panel; min_poss = 80.0)
    lineup_res = fit_lineup_gravity_models(lin5)

    @info "Step 5/6: Building star game-level panel and testing Solo Scoring vs. Pass-Out strategies..."
    star_games = build_star_game_panel(data, panel; min_gravity = 8.0, extra_player_ids = ["201939"], min_minutes = 20.0)
    game_res = fit_game_strategy_models(star_games)

    @info "Step 6/6: Calibrating defensive coverage game theory, phase diagram, and Monte Carlo simulations..."
    # Calibrate pressure_drop from 3PT Shot Quality slope (0.253 across ~0.22 pressure spread -> ~0.115 PPP)
    sq3_slope = abs(sq_res.biv_3pt_slope)
    cal_pressure_drop = clamp(2.0 * 0.22 * sq3_slope, 0.09, 0.16)
    base_params = CoverageGameParams(
        star_ppp_single = 1.24,
        pressure_drop = cal_pressure_drop,
        pass_prob_0 = 0.24,
        pass_prob_1 = 0.72,
        tov_0 = 0.095,
        tov_1 = 0.125,
        teammate_ppp_base = 1.08,
        teammate_4v3_gain = 0.165,
        fatigue_k = 1.25,
        fatigue_u0 = 0.29,
        team_poss = 98,
        star_on_share = 0.44,
    )
    base_sol = solve_optimal_coverage(base_params)
    phase_res = compute_coverage_phase_diagram(base_params)
    fatigue_df = compute_fatigue_ceiling_curve(base_params; fga_grid = 12:2:42)
    # Evaluate full-game Monte Carlo win probability right at the solved break-even 4v3 boundary
    mc_gain = isfinite(base_sol.breakeven_4v3_ppp) ? (base_sol.breakeven_4v3_ppp - base_params.teammate_ppp_base) : base_params.teammate_4v3_gain
    mc_params = CoverageGameParams(
        star_ppp_single = base_params.star_ppp_single,
        pressure_drop = base_params.pressure_drop,
        pass_prob_0 = base_params.pass_prob_0,
        pass_prob_1 = base_params.pass_prob_1,
        tov_0 = base_params.tov_0,
        tov_1 = base_params.tov_1,
        teammate_ppp_base = base_params.teammate_ppp_base,
        teammate_4v3_gain = mc_gain,
        fatigue_k = base_params.fatigue_k,
        fatigue_u0 = base_params.fatigue_u0,
        team_poss = base_params.team_poss,
        star_on_share = base_params.star_on_share,
    )
    mc_df = simulate_coverage_winprob(
        mc_params;
        opp_net_diffs = -8.0:2.0:8.0,
        coverages = (0.0, 0.5, 1.0),
        n_games = 5000,
        rng = MersenneTwister(2026),
    )

    # Render all 7 figures
    fig_files = Dict(
        "fig1" => "fig1_gravity_quadrant.svg",
        "fig2" => "fig2_playoff_gravity_shift.svg",
        "fig3" => "fig3_shot_quality_pressure.svg",
        "fig4" => "fig4_lineup_gravity_paradox.svg",
        "fig5" => "fig5_game_solo_vs_pass.svg",
        "fig6" => "fig6_coverage_phase_diagram.svg",
        "fig7" => "fig7_winprob_variance_mc.svg",
    )
    save_figure_pair(plot_gravity_quadrant(panel), joinpath(fig_dir, "fig1_gravity_quadrant"))
    save_figure_pair(plot_playoff_gravity_shift(po_shift), joinpath(fig_dir, "fig2_playoff_gravity_shift"))
    save_figure_pair(plot_shot_quality_pressure(sq_res), joinpath(fig_dir, "fig3_shot_quality_pressure"))
    save_figure_pair(plot_lineup_gravity_paradox(lineup_res, duos), joinpath(fig_dir, "fig4_lineup_gravity_paradox"))
    save_figure_pair(plot_game_solo_vs_pass(game_res), joinpath(fig_dir, "fig5_game_solo_vs_pass"))
    save_figure_pair(plot_coverage_phase_diagram(phase_res, fatigue_df), joinpath(fig_dir, "fig6_coverage_phase_diagram"))
    save_figure_pair(plot_winprob_variance_mc(mc_df), joinpath(fig_dir, "fig7_winprob_variance_mc"))

    # Leaderboards and focal player snapshots
    reg26_obs = sort(panel[(panel.season .== 2026) .& (panel.season_type .== "regular") .& (panel.gravity_observed .== true), :], :gravity_score; rev = true)
    reg27_obs = sort(panel[(panel.season .== 2027) .& (panel.season_type .== "regular") .& (panel.gravity_observed .== true), :], :gravity_score; rev = true)
    neg26_obs = sort(reg26_obs[reg26_obs.gravity_score .< 0.0, :], :gravity_score)

    keep_player_cols = [
        :season, :player_id, :player_name, :team_abbreviation, :gp, :min, :pts_per36, :fg3a_per36,
        :usg_pct, :ts_pct, :potential_ast_per36, :gravity_observed, :gravity_score, :gravity_pred,
        :gravity_eff, :on_ball_perim_eff, :off_ball_perim_eff, :on_ball_interior_gravity_score,
        :off_ball_interior_gravity_score, :archetype, :sq_observed, :avg_shot_quality,
        :avg_shot_quality_3pt, :fg_pct_above_expected, :fg3_pct_above_expected,
        :avg_defender_ball_distance, :avg_defender_pressure_score,
    ]
    focal_pids = ["201939", "203110", "203497", "1628983", "1629029", "201142", "1630162", "202691", "1629130", "1641708", "1641709"]
    focal_df = panel[(panel.season_type .== "regular") .& in.(panel.player_id, Ref(focal_pids)), keep_player_cols]
    sort!(focal_df, [:season, :gravity_eff]; rev = [false, true])

    # Key 2-man pairings for narrative table
    duo_picks = DataFrame[]
    for cond in (
        duos -> duos[occursin.("Curry", duos.group_name) .& occursin.("Green", duos.group_name), :],
        duos -> first(sort(duos[(duos.team_abbreviation .== "GSW") .& occursin.("Green", duos.group_name) .& .!occursin.("Curry", duos.group_name), :], :poss; rev = true), 3),
        duos -> first(sort(duos[(duos.team_abbreviation .== "GSW") .& occursin.("Curry", duos.group_name) .& .!occursin.("Green", duos.group_name), :], :poss; rev = true), 2),
        duos -> first(sort(duos[occursin.("Edwards", duos.group_name) .& occursin.("Gobert", duos.group_name), :], :poss; rev = true), 1),
        duos -> first(sort(duos[occursin.("Durant", duos.group_name) .& occursin.("Thompson", duos.group_name), :], :poss; rev = true), 1),
        duos -> first(sort(duos[(duos.team_abbreviation .== "OKC") .& occursin.("Gilgeous", duos.group_name), :], :poss; rev = true), 2),
    )
        sub = cond(duos)
        nrow(sub) > 0 && push!(duo_picks, sub)
    end
    featured_duos = isempty(duo_picks) ? first(duos, min(10, nrow(duos))) : unique(vcat(duo_picks...), [:season, :group_id])
    sort!(featured_duos, [:season, :off_rating]; rev = [false, true])

    # Top and bottom 5-man GSW and league lineups
    gsw_lin5 = sort(lin5[lin5.team_abbreviation .== "GSW", :], :poss; rev = true)

    payload = Dict(
        "generated_at" => string(Dates.now()),
        "dataset" => Dict(
            "seasons" => collect(seasons),
            "n_gravity_rows" => nrow(data.gravity),
            "n_gravity_2026_reg" => count(r -> r.season == 2026 && r.season_type == "regular", eachrow(data.gravity)),
            "n_gravity_2026_po" => count(r -> r.season == 2026 && r.season_type == "playoffs", eachrow(data.gravity)),
            "n_gravity_2027_reg" => count(r -> r.season == 2027 && r.season_type == "regular", eachrow(data.gravity)),
            "n_shot_quality_rows" => nrow(data.shot_quality),
            "n_player_panel_reg" => count(r -> r.season_type == "regular", eachrow(panel)),
            "n_lineups_5man" => nrow(lin5),
            "n_lineups_5man_obs_only" => lineup_res.n_observed_only,
            "n_lineups_2man" => nrow(duos),
            "n_star_games" => game_res.n_games,
            "n_focal_stars" => game_res.n_stars,
            "n_playoff_shift_players" => nrow(po_shift),
        ),
        "imputation_model" => Dict(
            "n_train" => imp_model.n_train,
            "k_folds" => imp_model.k_folds,
            "lambda" => imp_model.lambda,
            "total_r2_cv" => _clean_val(imp_model.cv_metrics[:total].r2_cv),
            "total_rmse_cv" => _clean_val(imp_model.cv_metrics[:total].rmse_cv),
            "on_perim_r2_cv" => _clean_val(imp_model.cv_metrics[:on_perim].r2_cv),
            "off_perim_r2_cv" => _clean_val(imp_model.cv_metrics[:off_perim].r2_cv),
            "feature_importance" => df_to_records(imp_model.importance),
        ),
        "leaderboards" => Dict(
            "top15_2026_reg" => df_to_records(first(reg26_obs[!, keep_player_cols], min(15, nrow(reg26_obs)))),
            "bottom15_2026_reg" => df_to_records(first(neg26_obs[!, keep_player_cols], min(15, nrow(neg26_obs)))),
            "top10_2027_reg" => df_to_records(first(reg27_obs[!, keep_player_cols], min(10, nrow(reg27_obs)))),
            "focal_players" => df_to_records(focal_df),
            "playoff_shift_top15" => df_to_records(first(po_shift, min(15, nrow(po_shift)))),
        ),
        "shot_quality_models" => Dict(
            "n_players" => nrow(sq_res.data),
            "r2_sq_all" => _clean_val(sq_res.r2.sq_all),
            "r2_sq_3pt" => _clean_val(sq_res.r2.sq_3pt),
            "r2_over_exp" => _clean_val(sq_res.r2.over_exp),
            "biv_all_slope" => _clean_val(sq_res.biv_all_slope),
            "biv_3pt_slope" => _clean_val(sq_res.biv_3pt_slope),
            "coefficients" => df_to_records(sq_res.coefs),
            "pressure_leaders_top15" => df_to_records(first(sq_res.leaders, min(15, nrow(sq_res.leaders)))),
        ),
        "lineup_models" => Dict(
            "n_lineups" => lineup_res.n_lineups,
            "n_observed_only" => lineup_res.n_observed_only,
            "r2_m1" => _clean_val(lineup_res.r2.m1),
            "r2_m2" => _clean_val(lineup_res.r2.m2),
            "r2_m3" => _clean_val(lineup_res.r2.m3),
            "r2_m3_obs" => _clean_val(lineup_res.r2.m3_obs),
            "coefficients" => df_to_records(lineup_res.coefs),
            "regime_summary" => df_to_records(lineup_res.regime_summary),
            "featured_duos" => df_to_records(featured_duos[!, [:season, :team_abbreviation, :group_name, :gp, :poss, :off_rating, :def_rating, :net_rating, :ast_pct, :efg_pct, :max_gravity, :min_gravity, :all_observed]]),
            "gsw_top_lineups" => df_to_records(first(gsw_lin5[!, [:season, :group_name, :gp, :poss, :off_rating, :def_rating, :net_rating, :efg_pct, :ast_pct, :max_gravity, :min_gravity, :has_neg_playmaker]], min(10, nrow(gsw_lin5)))),
        ),
        "game_strategy_models" => Dict(
            "n_games" => game_res.n_games,
            "n_stars" => game_res.n_stars,
            "coefficients" => df_to_records(game_res.coefs),
            "regime_summary" => df_to_records(game_res.regime_summary),
            "curry_split" => df_to_records(game_res.curry_split),
        ),
        "game_theory" => Dict(
            "calibrated_params" => Dict(
                "star_ppp_single" => base_params.star_ppp_single,
                "pressure_drop" => _clean_val(base_params.pressure_drop),
                "pass_prob_0" => base_params.pass_prob_0,
                "pass_prob_1" => base_params.pass_prob_1,
                "tov_0" => base_params.tov_0,
                "tov_1" => base_params.tov_1,
                "teammate_ppp_base" => base_params.teammate_ppp_base,
                "teammate_4v3_gain" => base_params.teammate_4v3_gain,
                "fatigue_k" => base_params.fatigue_k,
                "fatigue_u0" => base_params.fatigue_u0,
                "team_poss" => base_params.team_poss,
                "star_on_share" => base_params.star_on_share,
            ),
            "baseline_solution" => Dict(
                "c_opt" => _clean_val(base_sol.c_opt),
                "regime" => base_sol.regime,
                "single_ortg" => _clean_val(100.0 * base_sol.single_ppp),
                "double_ortg" => _clean_val(100.0 * base_sol.double_ppp),
                "breakeven_4v3_ppp" => _clean_val(base_sol.breakeven_4v3_ppp),
                "star_pts_single" => _clean_val(base_sol.star_pts_single),
                "star_pts_double" => _clean_val(base_sol.star_pts_double),
            ),
            "archetypes" => df_to_records(phase_res.archetypes),
            "fatigue_curve" => df_to_records(fatigue_df),
            "monte_carlo" => df_to_records(mc_df),
        ),
        "figures" => fig_files,
    )

    out_json = joinpath(out_dir, "results.json")
    open(out_json, "w") do io
        JSON.print(io, payload, 2)
    end

    @info "Gravity study completed!" results = out_json n_lineups = nrow(lin5) n_star_games = nrow(star_games)
    return payload
end

if abspath(PROGRAM_FILE) == @__FILE__
    let parquet_dir = nothing, force_fetch = false, out_dir = joinpath(@__DIR__, "artifacts")
        for arg in ARGS
            if startswith(arg, "--parquet-dir=")
                parquet_dir = split(arg, "="; limit = 2)[2]
            elseif startswith(arg, "--out-dir=")
                out_dir = split(arg, "="; limit = 2)[2]
            elseif arg == "--force-fetch"
                force_fetch = true
            else
                throw(ArgumentError("Unknown argument: $arg"))
            end
        end
        run_gravity_study(; parquet_dir = parquet_dir, out_dir = out_dir, force_fetch = force_fetch)
    end
end
