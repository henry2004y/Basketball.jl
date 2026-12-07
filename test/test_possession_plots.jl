using CairoMakie

@testset "BasketballMakieExt Possession Figures" begin
    rng = MersenneTwister(99)
    bundle = simulate_possession_seasons(; n_teams = 24, n_seasons = 6, players_per_team = 9, rng = rng)

    p_panel = build_player_possession_panel(bundle.player_tracking, bundle.player_advanced)
    rs_panel = build_team_possession_panel(bundle.player_tracking, bundle.player_advanced, bundle.team_stats; season_type = "Regular Season")
    po_panel = build_team_possession_panel(bundle.player_tracking, bundle.player_advanced, bundle.team_stats; season_type = "Playoffs")
    paired = build_playoff_paired_panel(rs_panel, po_panel)

    m_quad = fit_offense_lmm(rs_panel; outcome = :r_ortg, spec = :full)
    ff = fit_four_factors_suite(rs_panel; spec = :full_linear)
    w_mod = fit_within_player_lmm(p_panel, rs_panel; min_seasons = 3, min_top_pg = 3.0)

    figs = [
        ("era_trends.png", plot_era_possession_trends(rs_panel)),
        ("dominance_offense.png", plot_dominance_vs_offense(rs_panel, m_quad)),
        ("style_quadrant.png", plot_style_quadrant(rs_panel; paired_panel = paired)),
        ("hub_vs_heliocentric.png", plot_hub_vs_heliocentric(p_panel, rs_panel; min_touches_pg = 50.0)),
        ("four_factors_forest.png", plot_four_factors_forest(ff)),
        ("playoff_translation.png", plot_playoff_translation(paired)),
        ("within_star.png", plot_within_star_trajectories(p_panel, rs_panel, w_mod)),
        ("concentration_winning.png", plot_concentration_vs_winning(rs_panel, paired)),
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
