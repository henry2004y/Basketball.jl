# Reproducible analysis runner for Topic 4: Shooting Accuracy Inference & Prediction
# Run via: julia --project=articles articles/accuracy/run.jl

using Basketball
using Basketball.Accuracy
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

function _serialize_streak_post(sp::StreakPosterior)
    return Dict(
        "label" => sp.label,
        "streak_k" => sp.streak_k,
        "n_shots" => sp.n_shots,
        "mode" => String(sp.mode),
        "prior_name" => sp.prior_name,
        "sigma_logit" => sp.sigma_logit,
        "hot_delta_logit" => sp.hot_delta_logit,
        "post_mean" => _clean_val(sp.post_mean),
        "post_median" => _clean_val(sp.post_median),
        "post_map" => _clean_val(sp.post_map),
        "post_sd" => _clean_val(sp.post_sd),
        "ci95_low" => _clean_val(sp.ci95_low),
        "ci95_high" => _clean_val(sp.ci95_high),
        "ci80_low" => _clean_val(sp.ci80_low),
        "ci80_high" => _clean_val(sp.ci80_high),
    )
end

function _serialize_stab(r::StabilizationResult)
    return Dict(
        "shot_type" => r.shot_type,
        "n_players" => r.n_players,
        "total_attempts" => r.total_attempts,
        "prior_mean" => _clean_val(r.prior_mean),
        "true_sd" => _clean_val(r.true_sd),
        "effective_n" => _clean_val(r.effective_n),
        "n_50" => _clean_val(r.n_50),
        "n_75" => _clean_val(r.n_75),
        "n_80" => _clean_val(r.n_80),
        "n_90" => _clean_val(r.n_90),
    )
end

function run_accuracy_study(;
    season::Int = 2025,
    pbp_parquet::Union{Nothing, AbstractString} = nothing,
    seasons_parquet::Union{Nothing, AbstractString} = nothing,
    out_dir::AbstractString = joinpath(@__DIR__, "artifacts"),
    force_fetch::Bool = false,
)
    fig_dir = joinpath(out_dir, "figures")
    isdir(fig_dir) && rm(fig_dir; recursive = true, force = true)
    mkpath(fig_dir)

    rng = MersenneTwister(2025)

    @info "Step 1/6: Loading NBA play-by-play (2024–25) and multi-season (1997–2025) datasets..."
    shots = fetch_nba_pbp_shots(; season = season, season_type = 2, force = force_fetch, parquet_path = pbp_parquet)
    seasons_df = isnothing(seasons_parquet) ?
        fetch_nba_seasons(; seasons = 1997:season, force = force_fetch) :
        load_seasons(seasons_parquet)

    clean_shots = filter(r -> r.shot_zone != "Backcourt/Heave", shots)
    tp_shots = filter(r -> r.points_attempted == 3, clean_shots)
    ft_shots = filter(r -> r.points_attempted == 1, clean_shots)
    @info "Data loaded" n_total_shots = nrow(shots) n_3pt = nrow(tp_shots) n_ft = nrow(ft_shots) n_season_rows = nrow(seasons_df)

    @info "Step 2/6: Computing sample-size precision, stabilization curves, and Bayesian lookup tables..."
    prec_df = sample_size_precision_table(; p_grid = [0.35, 0.45, 0.75, 0.85], n_grid = [10, 20, 30, 50, 100, 150, 200, 400, 750])
    priors_vec = [
        preset_prior(:nba_3pt),
        preset_prior(:varsity_3pt),
        preset_prior(:amateur_3pt),
        preset_prior(:nba_ft),
        preset_prior(:amateur_ft),
    ]
    stab_curve_df = stabilization_curve(priors_vec[1:3]; n_grid = [10, 20, 30, 50, 75, 100, 150, 200, 300, 500, 750, 1000])
    # Include amateur FT curve as well
    stab_curve_plot_df = stabilization_curve(
        [preset_prior(:nba_3pt), preset_prior(:varsity_3pt), preset_prior(:amateur_3pt), preset_prior(:amateur_ft)];
        n_grid = [10, 20, 30, 50, 75, 100, 150, 200, 300, 500, 750, 1000],
    )

    pr_am3 = preset_prior(:amateur_3pt)
    pr_amf = preset_prior(:amateur_ft)
    lookup_3pt = posterior_lookup_table(
        [
            (label = "Pickup 4/6 (66.7%)", makes = 4, attempts = 6),
            (label = "Pickup 3/10 (30.0%)", makes = 3, attempts = 10),
            (label = "Practice 15/30 (50.0%)", makes = 15, attempts = 30),
            (label = "1h Gym 55/100 (55.0%)", makes = 55, attempts = 100),
            (label = "1h Gym 110/200 (55.0%)", makes = 110, attempts = 200),
            (label = "Cold Gym 25/100 (25.0%)", makes = 25, attempts = 100),
        ];
        prior = pr_am3,
    )
    lookup_ft = posterior_lookup_table(
        [
            (label = "Warmup 8/10 (80.0%)", makes = 8, attempts = 10),
            (label = "Session 22/30 (73.3%)", makes = 22, attempts = 30),
            (label = "Drill 40/50 (80.0%)", makes = 40, attempts = 50),
            (label = "100-FT 82/100 (82.0%)", makes = 82, attempts = 100),
            (label = "Sharp 92/100 (92.0%)", makes = 92, attempts = 100),
        ];
        prior = pr_amf,
    )

    @info "Step 3/6: Solving exact streak forward probabilities, Bayesian inversions, and sensitivity..."
    surface_df = streak_probability_surface(;
        k_values = [5, 10],
        n_grid = [10, 20, 30, 50, 100, 150, 200],
        p_grid = collect(0.25:0.05:0.95),
    )

    ft_wait_df = DataFrame([
        (
            streak_k = 10,
            true_p = pv,
            expected_shots = expected_shots_to_streak(10, pv),
            prob_n30 = prob_longest_run_ge(30, 10, pv),
            prob_n50 = prob_longest_run_ge(50, 10, pv),
            prob_n100 = prob_longest_run_ge(100, 10, pv),
        ) for pv in (0.65, 0.70, 0.75, 0.80, 0.85, 0.90)
    ])
    tp_wait_df = DataFrame([
        (
            streak_k = 5,
            true_p = pv,
            expected_shots = expected_shots_to_streak(5, pv),
            prob_n30 = prob_longest_run_ge(30, 5, pv),
            prob_n50 = prob_longest_run_ge(50, 5, pv),
            prob_n100 = prob_longest_run_ge(100, 5, pv),
            prob_n200 = prob_longest_run_ge(200, 5, pv),
        ) for pv in (0.30, 0.35, 0.40, 0.45, 0.50, 0.55, 0.60)
    ])

    ft_posts = [
        infer_accuracy_from_streak(10, 10; prior = pr_amf, mode = :isolated, label = "Isolated 10/10"),
        infer_accuracy_from_streak(10, 20; prior = pr_amf, label = "N = 20"),
        infer_accuracy_from_streak(10, 30; prior = pr_amf, label = "N = 30"),
        infer_accuracy_from_streak(10, 50; prior = pr_amf, label = "N = 50"),
        infer_accuracy_from_streak(10, 100; prior = pr_amf, label = "N = 100"),
        infer_accuracy_from_streak(10, 200; prior = pr_amf, label = "N = 200"),
    ]
    tp_posts = [
        infer_accuracy_from_streak(5, 5; prior = pr_am3, mode = :isolated, label = "Isolated 5/5"),
        infer_accuracy_from_streak(5, 20; prior = pr_am3, label = "N = 20"),
        infer_accuracy_from_streak(5, 30; prior = pr_am3, label = "N = 30"),
        infer_accuracy_from_streak(5, 50; prior = pr_am3, label = "N = 50"),
        infer_accuracy_from_streak(5, 100; prior = pr_am3, label = "N = 100"),
        infer_accuracy_from_streak(5, 200; prior = pr_am3, label = "N = 200"),
    ]
    stopping_posts = [
        infer_accuracy_from_streak(10, 50; prior = pr_amf, mode = :exact_first_hit, label = "First hit T10 = 50"),
        infer_accuracy_from_streak(5, 50; prior = pr_am3, mode = :exact_first_hit, label = "First hit T5 = 50"),
    ]

    sens_3pt = streak_sensitivity_analysis(; k = 5, n = 100, prior = pr_am3, ref_p = 0.40, sigma_grid = [0.0, 0.23, 0.35], hot_grid = [0.0, 0.15, 0.30])
    sens_ft = streak_sensitivity_analysis(; k = 10, n = 50, prior = pr_amf, ref_p = 0.80, sigma_grid = [0.0, 0.23, 0.35], hot_grid = [0.0, 0.15, 0.30])

    @info "Step 4/6: Running 2024–25 NBA stabilization & block-level streak validation..."
    nba_stab = empirical_stabilization_analysis(shots)
    emp_streak_3pt = empirical_nba_streak_validation(shots; shot_type = :three_pt, block_n = 100, streak_k = 5, min_season_att = 150)
    emp_streak_ft = empirical_nba_streak_validation(shots; shot_type = :free_throw, block_n = 50, streak_k = 10, min_season_att = 100)

    @info "Step 5/6: Running early-season and cross-season (2015–2025) prediction benchmarks..."
    bench_3pt = early_season_prediction_benchmark(shots, seasons_df; shot_type = :three_pt, n_obs_grid = [25, 50, 100, 150, 200], min_rem = 80)
    bench_ft = early_season_prediction_benchmark(shots, seasons_df; shot_type = :free_throw, n_obs_grid = [20, 40, 60, 100], min_rem = 60)

    @info "Step 6/6: Computing context translation and 1-hour scouting protocol efficiency..."
    ctx_res = analyze_context_translation(shots; min_3pa = 100, min_fta = 60)
    proto_df = compare_observation_protocols(;
        true_p_grid = [0.30, 0.40, 0.50, 0.60],
        n_shots = 100,
        streak_k = 5,
        prior = pr_am3,
        n_sims = 2000,
        rng = rng,
    )

    fig_files = Dict(
        "fig1_sample_size_stabilization" => "fig1_sample_size_stabilization.svg",
        "fig2_bayesian_shrinkage" => "fig2_bayesian_shrinkage.svg",
        "fig3_streak_forward" => "fig3_streak_forward.svg",
        "fig4_streak_inversion" => "fig4_streak_inversion.svg",
        "fig5_streak_sensitivity" => "fig5_streak_sensitivity.svg",
        "fig6_nba_stabilization_streaks" => "fig6_nba_stabilization_streaks.svg",
        "fig7_nba_prediction_benchmark" => "fig7_nba_prediction_benchmark.svg",
        "fig8_context_scouting" => "fig8_context_scouting.svg",
    )

    save_figure_pair(plot_sample_size_and_stabilization(prec_df, stab_curve_plot_df), joinpath(fig_dir, "fig1_sample_size_stabilization"))
    save_figure_pair(plot_bayesian_shrinkage_examples(lookup_3pt, lookup_ft), joinpath(fig_dir, "fig2_bayesian_shrinkage"))
    save_figure_pair(plot_streak_forward_curves(surface_df), joinpath(fig_dir, "fig3_streak_forward"))
    save_figure_pair(
        plot_streak_bayesian_inversion(ft_posts[[1, 2, 4, 5, 6]], tp_posts[[1, 3, 4, 5, 6]], stopping_posts),
        joinpath(fig_dir, "fig4_streak_inversion"),
    )
    save_figure_pair(plot_streak_sensitivity_analysis(sens_3pt, sens_ft), joinpath(fig_dir, "fig5_streak_sensitivity"))
    save_figure_pair(plot_nba_stabilization_and_streaks(nba_stab, emp_streak_3pt, emp_streak_ft), joinpath(fig_dir, "fig6_nba_stabilization_streaks"))
    save_figure_pair(plot_nba_prediction_benchmark(bench_3pt, bench_ft), joinpath(fig_dir, "fig7_nba_prediction_benchmark"))
    save_figure_pair(plot_context_and_scouting_protocols(ctx_res, proto_df), joinpath(fig_dir, "fig8_context_scouting"))

    # Pick crisp player regression-to-mean examples from bench_3pt.player_examples (first 100 3PA)
    ex_df = bench_3pt.player_examples
    notable_examples = if nrow(ex_df) > 0
        ex_sorted = sort(ex_df, :obs_pct; rev = true)
        top_hot = first(ex_sorted, min(3, nrow(ex_sorted)))
        bot_cold = last(ex_sorted, min(3, nrow(ex_sorted)))
        df_to_records(vcat(top_hot, bot_cold))
    else
        Dict{String, Any}[]
    end

    payload = Dict(
        "generated_at" => string(Dates.now()),
        "dataset" => Dict(
            "season" => season,
            "season_label" => season_string(season),
            "n_games" => length(unique(shots.game_id)),
            "n_players" => length(unique(clean_shots.player_id)),
            "n_total_shots" => nrow(shots),
            "n_3pt" => nrow(tp_shots),
            "n_ft" => nrow(ft_shots),
            "league_3p_pct" => mean(tp_shots.made),
            "league_ft_pct" => mean(ft_shots.made),
            "n_season_rows" => nrow(seasons_df),
            "season_min" => minimum(seasons_df.season),
            "season_max" => maximum(seasons_df.season),
        ),
        "precision_and_stabilization" => Dict(
            "precision_table" => df_to_records(prec_df),
            "population_priors" => [
                Dict(
                    "name" => pr.name,
                    "alpha" => pr.alpha,
                    "beta" => pr.beta,
                    "mean" => pr.mean,
                    "sd" => pr.sd,
                    "effective_n" => pr.effective_n,
                ) for pr in priors_vec
            ],
            "stabilization_curve" => df_to_records(stab_curve_df),
        ),
        "bayesian_shrinkage" => Dict(
            "lookup_3pt" => df_to_records(lookup_3pt),
            "lookup_ft" => df_to_records(lookup_ft),
        ),
        "streak_inverse" => Dict(
            "ft_waiting_table" => df_to_records(ft_wait_df),
            "tp_waiting_table" => df_to_records(tp_wait_df),
            "ft_10_posteriors" => [_serialize_streak_post(p) for p in ft_posts],
            "tp_5_posteriors" => [_serialize_streak_post(p) for p in tp_posts],
            "stopping_rule_posteriors" => [_serialize_streak_post(p) for p in stopping_posts],
            "sensitivity_3pt" => df_to_records(sens_3pt),
            "sensitivity_ft" => df_to_records(sens_ft),
        ),
        "nba_empirical" => Dict(
            "stabilization" => [_serialize_stab(r) for r in nba_stab],
            "streak_validation_3pt" => df_to_records(emp_streak_3pt),
            "streak_validation_ft" => df_to_records(emp_streak_ft),
            "early_3pt_metrics" => df_to_records(bench_3pt.early_season_metrics),
            "cross_3pt_metrics" => df_to_records(bench_3pt.cross_season_metrics),
            "early_ft_metrics" => df_to_records(bench_ft.early_season_metrics),
            "cross_ft_metrics" => df_to_records(bench_ft.cross_season_metrics),
            "notable_100_3pa_examples" => notable_examples,
        ),
        "context_and_scouting" => Dict(
            "context_summary" => df_to_records(ctx_res.context_summary),
            "practice_translation" => df_to_records(ctx_res.practice_translation),
            "n_corr_players" => nrow(ctx_res.player_correlations),
            "ft_to_3pt_r" => _clean_val(ctx_res.ft_to_3pt_r),
            "ft_to_3pt_slope" => _clean_val(ctx_res.ft_to_3pt_slope),
            "ft_to_3pt_intercept" => _clean_val(ctx_res.ft_to_3pt_intercept),
            "jump_vs_pullup_3pt_diff_pp" => _clean_val(ctx_res.jump_vs_pullup_3pt_diff_pp),
            "corner_vs_atb_3pt_diff_pp" => _clean_val(ctx_res.corner_vs_atb_3pt_diff_pp),
            "scouting_protocols" => df_to_records(proto_df),
        ),
        "figures" => fig_files,
    )

    out_json = joinpath(out_dir, "results.json")
    open(out_json, "w") do io
        JSON.print(io, payload, 2)
    end
    @info "Saved Accuracy artifacts cleanly!" results = out_json figures_dir = fig_dir
    return payload
end

if abspath(PROGRAM_FILE) == @__FILE__
    let season = 2025, pbp_parquet = nothing, seasons_parquet = nothing, force_fetch = false
        for arg in ARGS
            if startswith(arg, "--season=")
                season = parse(Int, split(arg, "="; limit = 2)[2])
            elseif startswith(arg, "--pbp-parquet=")
                pbp_parquet = split(arg, "="; limit = 2)[2]
            elseif startswith(arg, "--seasons-parquet=")
                seasons_parquet = split(arg, "="; limit = 2)[2]
            elseif arg == "--force-fetch"
                force_fetch = true
            else
                throw(ArgumentError("Unknown argument: $arg"))
            end
        end
        run_accuracy_study(; season = season, pbp_parquet = pbp_parquet, seasons_parquet = seasons_parquet, force_fetch = force_fetch)
    end
end
