@testset "Shooting Diagnostics & Survivorship Bias" begin
    rng = MersenneTwister(123)
    # Zero true improvement, strong survivorship bias: naive curve rises, paired change ~ 0!
    df_null = simulate_shooting_careers(;
        n_players = 300,
        max_seasons = 12,
        beta_log_exp_ft = 0.0,
        beta_era_ft = 0.0,
        sigma_slope = 0.01,
        survivorship_strength = 2.6,
        rng = rng,
    )

    naive = naive_career_curve(df_null; metric = :ft, max_experience = 10)
    @test nrow(naive) == 10
    # Survivorship bias forces Year 8-10 naive FT% noticeably above Year 1 even with zero true growth!
    naive_jump = naive.agg_pct[9] - naive.agg_pct[1]
    @test naive_jump > 0.02

    strata = survivorship_strata(df_null; metric = :ft, max_experience = 10)
    @test nrow(strata) > 0
    y1_short = filter(r -> r.tier == "1-3 yrs" && r.experience == 1, strata).agg_pct[1]
    y1_long = filter(r -> r.tier == "8-11 yrs" && r.experience == 1, strata).agg_pct[1]
    @test y1_long > y1_short + 0.03

    paired = paired_career_change(df_null; metric = :ft, exp_early = 1, exp_late = 5, min_attempts = 30)
    @test paired.summary.n_players > 30
    # Matched within-player change should remain close to 0 (unlike naive curve)
    @test abs(paired.summary.mean_delta) < 0.025

    es = era_summary(df_null)
    @test nrow(es) >= 10
    @test all(0.0 .<= es.ft_pct .<= 1.0)
    @test all(0.0 .<= es.three_par .<= 1.0)
end
