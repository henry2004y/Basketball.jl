@testset "Basketball.Gravity Statistical & Game-Theory Models" begin
    @testset "Offline End-to-End Pipeline on Synthetic Data" begin
        sim = simulate_gravity_dataset(; seed = 2026)
        @test validate_gravity_data(sim)

        # Parquet round-trip check
        mktempdir() do tmp
            save_gravity_data(tmp, sim)
            loaded = load_gravity_data(tmp)
            @test nrow(loaded.gravity) == nrow(sim.gravity)
            @test nrow(loaded.lineups_adv) == nrow(sim.lineups_adv)
            @test nrow(loaded.player_game_logs) == nrow(sim.player_game_logs)
        end

        panel = build_player_gravity_panel(sim; min_minutes = 100.0)
        @test nrow(panel) > 50
        # Curry (201939) should be present in regular 2026 as unqualified (gravity_observed == false, sq_observed == true)
        c26 = panel[(panel.player_id .== "201939") .& (panel.season .== 2026) .& (panel.season_type .== "regular"), :]
        @test nrow(c26) == 1
        @test c26.gravity_observed[1] == false
        @test c26.sq_observed[1] == true

        imp = fit_gravity_imputation_model(panel; k_folds = 5, lambda = 8.0)
        @test imp.cv_metrics[:total].r2_cv > 0.55
        enrich_imputed_gravity!(panel, imp)
        c26_after = panel[(panel.player_id .== "201939") .& (panel.season .== 2026) .& (panel.season_type .== "regular"), :]
        @test isfinite(c26_after.gravity_eff[1])
        @test c26_after.gravity_eff[1] > 10.0

        po_shift = build_playoff_gravity_shift(sim; season = 2026)
        @test nrow(po_shift) >= 10
        @test mean(po_shift.delta_total) > 0.0

        sq_res = fit_shot_quality_pressure_models(panel; min_fga = 100)
        @test sq_res.biv_all_slope < 0.0
        @test nrow(sq_res.coefs) >= 6

        lin5 = build_lineup_gravity_panel(sim, panel; group_quantity = 5, min_poss = 40.0)
        @test nrow(lin5) >= 30
        @test any(lin5.all_observed)
        lin_res = fit_lineup_gravity_models(lin5)
        @test lin_res.r2.m3 >= lin_res.r2.m1 - 1e-6
        @test nrow(lin_res.regime_summary) >= 2

        duos = build_duo_splits(sim, panel; min_poss = 80.0)
        @test nrow(duos) >= 10

        star_games = build_star_game_panel(sim, panel; min_gravity = 8.0, extra_player_ids = ["201939"], min_minutes = 20.0)
        @test nrow(star_games) >= 100
        game_res = fit_game_strategy_models(star_games)
        @test nrow(game_res.regime_summary) == 3
        @test nrow(game_res.curry_split) == 2
    end

    @testset "Coverage Game Theory & Monte Carlo Simulation" begin
        base = CoverageGameParams()
        e0 = evaluate_coverage_ppp(base, 0.0)
        e1 = evaluate_coverage_ppp(base, 1.0)
        @test e0.star_expected_pts > e1.star_expected_pts
        @test e1.teammate_4v3_ppp > e0.teammate_4v3_ppp

        # With strong 4v3 teammates (e.g. Draymond+Shooters), single coverage beats hard doubling
        strong_4v3 = CoverageGameParams(star_ppp_single = 1.10, pressure_drop = 0.08, teammate_4v3_gain = 0.30)
        sol_single = solve_optimal_coverage(strong_4v3)
        @test sol_single.double_minus_single > 0.0
        @test sol_single.regime == "Single Coverage"

        # With weak non-shooting teammates (Box-and-1), hard doubling beats single coverage
        weak_4v3 = CoverageGameParams(star_ppp_single = 1.32, teammate_4v3_gain = 0.03)
        sol_double = solve_optimal_coverage(weak_4v3)
        @test sol_double.double_minus_single < 0.0
        @test sol_double.regime == "Hard Double-Team"

        phase = compute_coverage_phase_diagram(base)
        @test size(phase.c_opt_mat) == (45, 45)
        @test nrow(phase.archetypes) == 6

        fat = compute_fatigue_ceiling_curve(base)
        @test nrow(fat) == 16
        @test all(isfinite, fat.team_ortg)

        mc = simulate_coverage_winprob(base; opp_net_diffs = (-12.0, 0.0, 12.0), coverages = (0.0, 1.0), n_games = 600)
        @test nrow(mc) == 6
        fav = mc[(mc.opp_net_diff .== 12.0), :]
        und = mc[(mc.opp_net_diff .== -12.0), :]
        @test mean(fav.defense_win_prob) > 65.0
        @test mean(und.defense_win_prob) < 45.0
        @test mean(fav.defense_win_prob) > mean(und.defense_win_prob)
    end
end
