@testset "Hot Hand Bias, xFG Calibration & State Recovery" begin
    @testset "Miller-Sanjurjo Selection Bias & Random Streaks" begin
        ms = miller_sanjurjo_simulation(; n_grid = [10, 20], k_grid = [1, 2], p = 0.47, n_reps = 5000, rng = MersenneTwister(11))
        @test nrow(ms) == 4
        for r in eachrow(ms)
            @test r.naive_bias_vs_p < -0.01
            @test r.naive_hit_minus_miss < -0.02
            @test abs(r.perm_debiased_diff) < 0.025
        end

        sp = random_streak_probabilities(; n_grid = [15], streak_grid = [3, 4], p = 0.47, n_reps = 5000, rng = MersenneTwister(12))
        @test nrow(sp) == 2
        @test sp.prob_make_streak[1] > sp.prob_make_streak[2]
        @test sp.prob_make_streak[1] > 0.50
    end

    @testset "Null DGP Calibration & Non-Significance" begin
        rng = MersenneTwister(2025)
        shots = simulate_hothand_season(;
            n_players = 30,
            n_games_per_player = 22,
            shots_per_game = 15,
            ft_trips_per_game = 2,
            hot_effect_logit = 0.0,
            ft_hot_logit = 0.0,
            heat_check_logit = -0.22,
            game_sd_logit = 0.0,
            rng = rng,
        )
        fg = build_fg_sequences(shots)
        ft = build_ft_sequences(shots)
        xfg = fit_xfg_model!(fg)

        @test xfg.brier_score < xfg.baseline_brier
        @test hasproperty(fg, :xfg)
        @test hasproperty(fg, :resid)
        @test isapprox(mean(fg.resid), 0.0; atol = 0.01)

        ft_res = analyze_ft_hothand(ft; n_perm = 250, rng = rng)
        @test ft_res.warmup_jump_pp > 1.0
        @test abs(ft_res.cmh_diff_pp) < 4.5

        fg_res = analyze_fg_streaks(fg; k_values = [1, 2], n_perm = 250, rng = rng)
        k1_row = filter(r -> r.streak_k == 1, fg_res.contrast_table)[1, :]
        # Heat check should be negative, while difficulty-adjusted residual should be near zero
        @test k1_row.heat_check_xfg_pp < -1.0
        @test abs(fg_res.prev_make_pp) < 2.0

        od = analyze_game_overdispersion(fg; min_shots_game = 6)
        @test od.sigma_game < 0.20
        @test od.p_value > 0.01
        @test 0.80 <= od.dispersion_ratio <= 1.20
    end

    @testset "Planted Hot Hand, Game Overdispersion & HMM Recovery" begin
        rng = MersenneTwister(777)
        shots = simulate_hothand_season(;
            n_players = 30,
            n_games_per_player = 24,
            shots_per_game = 15,
            ft_trips_per_game = 2,
            hot_effect_logit = 0.45,
            ft_hot_logit = 0.35,
            heat_check_logit = -0.18,
            game_sd_logit = 0.38,
            ar1_phi = 0.60,
            ar1_sigma = 0.25,
            rng = rng,
        )
        fg = build_fg_sequences(shots)
        ft = build_ft_sequences(shots)
        fit_xfg_model!(fg)

        fg_res = analyze_fg_streaks(fg; k_values = [1, 2], n_perm = 200, rng = rng)
        @test fg_res.prev_make_logit > 0.25
        @test fg_res.prev_make_p_value < 0.01
        @test fg_res.prev_make_pp > 5.0

        ft_res = analyze_ft_hothand(ft; n_perm = 200, rng = rng)
        @test ft_res.cmh_diff_pp > 2.0

        od = analyze_game_overdispersion(fg; min_shots_game = 6)
        @test od.dispersion_ratio > 1.15
        @test od.sigma_game > 0.20
        @test od.p_value < 0.01

        hmm = fit_zone_hmm(fg; min_shots_game = 4)
        @test hmm.converged
        @test hmm.ll_hmm > hmm.ll_null + 5.0
        @test hmm.logit_gap > 0.15
        @test 0.0 < hmm.pi_zone < 1.0

        sub = analyze_subgroup_hothand(fg; n_perm = 100, rng = rng)
        @test nrow(sub) >= 6

        curry = analyze_player_case(fg, ft, "Stephen Curry", hmm; n_perm = 150, min_game_fga = 8, rng = rng)
        giannis = analyze_player_case(fg, ft, "Giannis Antetokounmpo", hmm; n_perm = 150, min_game_fga = 8, rng = rng)
        @test curry.three_pt_rate > giannis.three_pt_rate + 0.30
        @test curry.ft_pct > giannis.ft_pct + 0.10
        @test nrow(curry.hottest_game) >= 8
        @test all(0.0 .<= curry.hottest_game.zone_prob .<= 1.0)

        stars = league_star_comparison(fg, ft; min_fga = 200, n_perm = 80, rng = rng)
        @test any(==("Stephen Curry"), stars.player_name)
        @test any(==("Giannis Antetokounmpo"), stars.player_name)
    end
end
