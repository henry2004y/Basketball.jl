using CairoMakie

@testset "BasketballMakieExt NationalTeam Figures" begin
    sim = simulate_nationalteam_data(; seed = 2027, n_seasons = 8, n_domestic_per_season = 90)
    cba_df = compute_cba_metrics(sim.cba_players, sim.cba_teams, sim.cba_bios; min_games = 15, min_minutes = 250.0)
    fiba_df = compute_fiba_metrics(sim.fiba_boxscores, sim.fiba_games, sim.fiba_rosters)
    sel_panel = build_selection_panel(cba_df, fiba_df, sim.fiba_rosters)
    trans_panel = build_translation_panel(cba_df, fiba_df)

    audit_res = audit_selection_coverage(sel_panel)
    sel_res = fit_selection_models(sel_panel)
    trans_res = fit_translation_models(trans_panel, fiba_df)
    cf_df = compute_counterfactual_rosters(sel_panel, trans_res)

    figs = [
        ("fig1_rank.svg", plot_selection_rank_distribution(sel_panel)),
        ("fig2_prob.svg", plot_selection_probability_curves(sel_res)),
        ("fig3_forest.svg", plot_selection_bias_forest(sel_res)),
        ("fig4_quad.svg", plot_snubs_and_reaches_quadrant(sel_panel)),
        ("fig5_trans.svg", plot_cba_fiba_translation(trans_res)),
        ("fig6_skill.svg", plot_skill_translation_heatmap(trans_res)),
        ("fig7_cf.svg", plot_counterfactual_roster_gap(cf_df)),
        ("fig8_era.svg", plot_coach_era_timeline(audit_res, fiba_df)),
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
