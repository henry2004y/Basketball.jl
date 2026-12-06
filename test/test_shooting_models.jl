@testset "Shooting Binomial GLMM Parameter Recovery & Inference" begin
    @testset "Recovers True Positive Slope Under Strong Survivorship Bias" begin
        rng = MersenneTwister(2026)
        true_slope = 0.16
        df = simulate_shooting_careers(;
            n_players = 260,
            max_seasons = 10,
            beta_intercept_ft = 1.05,
            beta_log_exp_ft = true_slope,
            beta_era_ft = 0.04,
            sigma_intercept = 0.45,
            sigma_slope = 0.07,
            rho_int_slope = -0.25,
            sigma_olre = 0.0,
            survivorship_strength = 2.0,
            rng = rng,
        )

        panel_ft = prepare_shooting_panel(df; metric = :ft, min_attempts = 10, max_experience = 10)
        @test nrow(panel_ft) > 800

        m_null = fit_null_glmm(panel_ft; metric = :ft, era_control = :fixed)
        m_exp = fit_experience_glmm(panel_ft; metric = :ft, shape = :log, era_control = :fixed)
        m_quad = fit_experience_glmm(panel_ft; metric = :ft, shape = :quadratic, era_control = :fixed)
        m_fac = fit_experience_glmm(panel_ft; metric = :ft, shape = :factor, era_control = :fixed)
        m_rs = fit_random_slope_glmm(panel_ft; metric = :ft, shape = :log, era_control = :fixed)

        @test m_null.converged
        @test m_exp.converged
        @test m_rs.converged

        # Check true log_exp slope recovery within +/- 0.045
        fe_exp = fixed_effects_table(m_exp)
        slope_row = filter(r -> r.term == "log_exp", fe_exp)[1, :]
        @test isapprox(slope_row.estimate, true_slope; atol = 0.045)
        @test slope_row.p_value < 1e-6

        fe_rs = fixed_effects_table(m_rs)
        slope_rs = filter(r -> r.term == "log_exp", fe_rs)[1, :]
        @test isapprox(slope_rs.estimate, true_slope; atol = 0.05)

        # Random slope variance should be detected as positive
        re_sum = random_effects_summary(m_rs)
        @test re_sum.sigma_intercept > 0.25
        @test re_sum.sigma_slope > 0.02

        # Model comparison LRT strongly rejects null
        cmp = compare_models(
            "Null" => m_null,
            "Log Experience" => m_exp,
            "Quadratic" => m_quad,
            "Random Slope" => m_rs,
        )
        @test nrow(cmp) == 4
        @test cmp.lrt_p_vs_base[2] < 1e-6
        @test cmp.aic[2] < cmp.aic[1]

        # Dispersion check around ~1.0 when sigma_olre = 0
        @test 0.7 < m_rs.dispersion < 1.5

        # Probability-scale marginal trajectories & gain table
        traj = marginal_trajectory(m_exp; experiences = 1:10, baseline_probs = [0.65, 0.75, 0.85])
        @test all(0.0 .< traj.lower .<= traj.prob .<= traj.upper .< 1.0)
        y10_75 = filter(r -> r.baseline_label == "75% Rookie" && r.experience == 10, traj)[1, :]
        @test y10_75.delta_pp > 3.0

        ftraj = marginal_trajectory(m_fac; experiences = 1:10, baseline_probs = [0.75])
        @test nrow(ftraj) == 20

        gains = experience_gain_table(m_exp; from_exp = 1, to_exps = [3, 5, 8], baseline_probs = [0.65, 0.75])
        @test nrow(gains) == 6
        @test all(gains.delta_pp .> 0.0)

        # BLUP extraction & top improvers
        blups = player_improvement_blups(m_rs; compare_exp = 8)
        @test nrow(blups) == length(unique(panel_ft.player_id))
        top5 = top_improvers(m_rs; n = 5, min_career_attempts = 200, min_seasons = 4)
        @test nrow(top5) == 5
        @test issorted(top5.implied_gain_pp; rev = true)

        # Age vs Experience, Position, Volume, and 3PAr models
        m_age = fit_age_experience_glmm(panel_ft; metric = :ft, era_control = :linear)
        @test m_age.converged

        m_pos_ft = fit_position_glmm(panel_ft; metric = :ft, era_control = :linear)
        pt_ft = position_trajectories(m_pos_ft; experiences = 1:8)
        @test nrow(pt_ft) == 24
        @test all(0.0 .< pt_ft.prob .< 1.0)

        panel_3p = prepare_shooting_panel(df; metric = :fg3, min_attempts = 10, max_experience = 10)
        m_vol = fit_volume_glmm(panel_3p; metric = :fg3, era_control = :linear)
        @test m_vol.converged

        m_3par = fit_three_par_glmm(df; min_fga = 40, max_experience = 10, era_control = :linear)
        @test m_3par.converged
    end

    @testset "Does Not Produce False Positive Under Pure Survivorship Bias (Null Slope = 0)" begin
        rng = MersenneTwister(999)
        df_zero = simulate_shooting_careers(;
            n_players = 220,
            max_seasons = 10,
            beta_log_exp_ft = 0.0,
            beta_era_ft = 0.0,
            sigma_slope = 0.01,
            survivorship_strength = 2.5,
            rng = rng,
        )
        panel = prepare_shooting_panel(df_zero; metric = :ft, min_attempts = 10, max_experience = 10)
        m_exp = fit_experience_glmm(panel; metric = :ft, shape = :log, era_control = :none)
        fe = fixed_effects_table(m_exp)
        slope = filter(r -> r.term == "log_exp", fe)[1, :]
        # Naive cross-sectional jump is large, but GLMM recovers ~0!
        @test abs(slope.estimate) < 0.04
    end
end
