using CairoMakie

@testset "BasketballMakieExt HotHand Figures" begin
    rng = MersenneTwister(303)
    shots = simulate_hothand_season(;
        n_players = 20,
        n_games_per_player = 14,
        shots_per_game = 12,
        ft_trips_per_game = 2,
        hot_effect_logit = 0.25,
        game_sd_logit = 0.25,
        rng = rng,
    )
    fg = build_fg_sequences(shots)
    ft = build_ft_sequences(shots)
    xfg = fit_xfg_model!(fg)

    ms = miller_sanjurjo_simulation(; n_grid = [6, 10], k_grid = [1, 2], n_reps = 400, rng = rng)
    sp = random_streak_probabilities(; n_grid = [10, 15], streak_grid = [3, 4], n_reps = 500, rng = rng)
    ft_res = analyze_ft_hothand(ft; n_perm = 100, rng = rng)
    fg_res = analyze_fg_streaks(fg; k_values = [1, 2], n_perm = 100, rng = rng)
    sub = analyze_subgroup_hothand(fg; n_perm = 60, rng = rng)
    od_all = analyze_game_overdispersion(fg; min_shots_game = 5, label = "All FG")
    od_3p = analyze_game_overdispersion(filter(r -> r.is_three, fg); min_shots_game = 3, label = "3PT")
    od_ft = analyze_game_overdispersion(ft; min_shots_game = 3, label = "FT", logit_col = :logo_ft_logit)
    hmm = fit_zone_hmm(fg; min_shots_game = 4)
    curry = analyze_player_case(fg, ft, "Stephen Curry", hmm; n_perm = 60, min_game_fga = 6, rng = rng)
    giannis = analyze_player_case(fg, ft, "Giannis Antetokounmpo", hmm; n_perm = 60, min_game_fga = 6, rng = rng)
    stars = league_star_comparison(fg, ft; min_fga = 100, n_perm = 40, rng = rng)

    figs = [
        ("fig1_ms.png", plot_miller_sanjurjo_bias(ms, sp)),
        ("fig2_ft.png", plot_free_throw_hothand(ft_res)),
        ("fig3_xfg.png", plot_xfg_calibration_and_zones(xfg)),
        ("fig4_hc.png", plot_heat_check_vs_hothand(fg_res)),
        ("fig5_sub.png", plot_shot_type_and_decay(sub)),
        ("fig6_od.png", plot_game_overdispersion_and_hmm(od_all, od_3p, od_ft, hmm)),
        ("fig7_stars.png", plot_curry_vs_giannis_profile(curry, giannis, stars)),
        ("fig8_zone.png", plot_zone_game_timelines(curry, giannis)),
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
