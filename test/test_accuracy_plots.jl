using CairoMakie

@testset "BasketballMakieExt Accuracy Figures" begin
    rng = MersenneTwister(404)
    pr3 = preset_prior(:amateur_3pt)
    prf = preset_prior(:amateur_ft)

    prec = sample_size_precision_table(; p_grid = [0.35, 0.75], n_grid = [20, 50, 100, 300])
    scurve = stabilization_curve([preset_prior(:nba_3pt), preset_prior(:varsity_3pt), pr3]; n_grid = [25, 50, 150, 400, 800])

    lkp3 = posterior_lookup_table(
        [(label = "4/6", makes = 4, attempts = 6), (label = "55/100", makes = 55, attempts = 100)];
        prior = pr3,
    )
    lkpf = posterior_lookup_table(
        [(label = "8/10", makes = 8, attempts = 10), (label = "40/50", makes = 40, attempts = 50)];
        prior = prf,
    )

    surf = streak_probability_surface(; k_values = [5, 10], n_grid = [20, 50, 100], p_grid = [0.25, 0.35, 0.45, 0.60, 0.75, 0.85])
    ft_posts = [
        infer_accuracy_from_streak(10, 10; prior = prf, mode = :isolated, label = "Isolated 10/10"),
        infer_accuracy_from_streak(10, 50; prior = prf, label = "N = 50"),
    ]
    tp_posts = [
        infer_accuracy_from_streak(5, 5; prior = pr3, mode = :isolated, label = "Isolated 5/5"),
        infer_accuracy_from_streak(5, 100; prior = pr3, label = "N = 100"),
    ]
    stop_posts = [
        infer_accuracy_from_streak(10, 50; prior = prf, mode = :exact_first_hit, label = "First hit T10=50"),
        infer_accuracy_from_streak(5, 50; prior = pr3, mode = :exact_first_hit, label = "First hit T5=50"),
    ]

    sens3 = streak_sensitivity_analysis(; k = 5, n = 100, prior = pr3, ref_p = 0.40)
    sensf = streak_sensitivity_analysis(; k = 10, n = 50, prior = prf, ref_p = 0.80)

    shots = simulate_hothand_season(; n_players = 20, n_games_per_player = 20, shots_per_game = 15, ft_trips_per_game = 3, rng = rng)
    stab = empirical_stabilization_analysis(shots)
    emp3 = empirical_nba_streak_validation(shots; shot_type = :three_pt, block_n = 40, streak_k = 4, min_season_att = 60)
    empf = empirical_nba_streak_validation(shots; shot_type = :free_throw, block_n = 30, streak_k = 6, min_season_att = 50)
    b3 = early_season_prediction_benchmark(shots; shot_type = :three_pt, n_obs_grid = [25, 50], min_rem = 30)
    bf = early_season_prediction_benchmark(shots; shot_type = :free_throw, n_obs_grid = [20, 40], min_rem = 20)
    ctx = analyze_context_translation(shots; min_3pa = 30, min_fta = 20)
    proto = compare_observation_protocols(; true_p_grid = [0.35, 0.50], n_shots = 60, streak_k = 5, prior = pr3, n_sims = 150, rng = rng)

    figs = [
        ("fig1_stab.png", plot_sample_size_and_stabilization(prec, scurve)),
        ("fig2_shrink.png", plot_bayesian_shrinkage_examples(lkp3, lkpf)),
        ("fig3_fwd.png", plot_streak_forward_curves(surf)),
        ("fig4_inv.png", plot_streak_bayesian_inversion(ft_posts, tp_posts, stop_posts)),
        ("fig5_sens.png", plot_streak_sensitivity_analysis(sens3, sensf)),
        ("fig6_nba.png", plot_nba_stabilization_and_streaks(stab, emp3, empf)),
        ("fig7_pred.png", plot_nba_prediction_benchmark(b3, bf)),
        ("fig8_ctx.png", plot_context_and_scouting_protocols(ctx, proto)),
    ]

    mktempdir() do tmpdir
        for (fname, fig) in figs
            @test fig isa CairoMakie.Figure
            out = joinpath(tmpdir, fname)
            CairoMakie.save(out, fig)
            @test isfile(out)
            @test filesize(out) > 2_000
        end
    end
end
