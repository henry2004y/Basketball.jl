using CairoMakie

@testset "BasketballMakieExt Gravity Figures" begin
    sim = simulate_gravity_dataset(; seed = 2027)
    panel = build_player_gravity_panel(sim; min_minutes = 100.0)
    imp = fit_gravity_imputation_model(panel; k_folds = 5, lambda = 8.0)
    enrich_imputed_gravity!(panel, imp)
    po_shift = build_playoff_gravity_shift(sim; season = 2026)
    sq_res = fit_shot_quality_pressure_models(panel; min_fga = 100)
    lin5 = build_lineup_gravity_panel(sim, panel; group_quantity = 5, min_poss = 40.0)
    duos = build_duo_splits(sim, panel; min_poss = 80.0)
    lin_res = fit_lineup_gravity_models(lin5)
    star_games = build_star_game_panel(sim, panel; min_gravity = 8.0, extra_player_ids = ["201939"], min_minutes = 20.0)
    game_res = fit_game_strategy_models(star_games)

    base = CoverageGameParams()
    phase_res = compute_coverage_phase_diagram(base)
    fatigue_df = compute_fatigue_ceiling_curve(base)
    mc_df = simulate_coverage_winprob(base; opp_net_diffs = (-6.0, 0.0, 6.0), coverages = (0.0, 0.5, 1.0), n_games = 400)

    figs = [
        ("fig1_quad.svg", plot_gravity_quadrant(panel)),
        ("fig2_po.svg", plot_playoff_gravity_shift(po_shift)),
        ("fig3_sq.svg", plot_shot_quality_pressure(sq_res)),
        ("fig4_paradox.svg", plot_lineup_gravity_paradox(lin_res, duos)),
        ("fig5_game.svg", plot_game_solo_vs_pass(game_res)),
        ("fig6_phase.svg", plot_coverage_phase_diagram(phase_res, fatigue_df)),
        ("fig7_mc.svg", plot_winprob_variance_mc(mc_df)),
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
