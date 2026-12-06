using CairoMakie

@testset "BasketballMakieExt Publication Figures" begin
    rng = MersenneTwister(77)
    df = simulate_shooting_careers(; n_players = 120, max_seasons = 9, rng = rng)

    panel_ft = prepare_shooting_panel(df; metric = :ft, min_attempts = 10, max_experience = 9)
    panel_3p = prepare_shooting_panel(df; metric = :fg3, min_attempts = 10, max_experience = 9)

    m_rs = fit_random_slope_glmm(panel_ft; metric = :ft, shape = :log, era_control = :linear)
    m_fac = fit_experience_glmm(panel_ft; metric = :ft, shape = :factor, era_control = :linear)
    m_pos_ft = fit_position_glmm(panel_ft; metric = :ft, era_control = :linear)
    m_pos_3p = fit_position_glmm(panel_3p; metric = :fg3, era_control = :linear)

    top4 = top_improvers(m_rs; n = 4, min_career_attempts = 150, min_seasons = 4)

    figs = [
        ("survivorship.png", plot_survivorship_illusion(df; metric = :ft, max_experience = 9)),
        ("aging.png", plot_aging_curve(m_rs; factor_res = m_fac, max_experience = 9)),
        ("heterogeneity.png", plot_improvement_heterogeneity(m_rs; min_career_attempts = 150, min_seasons = 4)),
        ("players.png", plot_player_trajectories(df, m_rs, top4.player_name; metric = :ft, max_experience = 9)),
        ("positions.png", plot_position_comparison(m_pos_ft, m_pos_3p; max_experience = 9)),
        ("era.png", plot_era_drift(df)),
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
