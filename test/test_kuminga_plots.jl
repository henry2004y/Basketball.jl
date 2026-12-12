using CairoMakie

@testset "BasketballMakieExt Kuminga Figures" begin
    sim = simulate_player_eval_dataset(; seed = 2027)
    data = sim.profiles
    contracts = sim.contracts

    stints = build_kuminga_stint_splits(data)
    playtypes = build_playtype_evolution(data)
    shot_grav = build_kuminga_shot_gravity_profile(data)
    wowy = build_wowy_lineup_audit(data; min_poss_duo = 100.0, min_poss_5man = 30.0)
    game_decomp = fit_kuminga_game_decomposition(data)
    changers = analyze_league_team_changers(data; seasons = 2022:2027, min_minutes_prev = 200.0, min_minutes_curr = 150.0)
    panels = build_salary_modeling_panel(data, contracts)
    sal_models = fit_salary_valuation_models(panels; k_folds = 5, lambda = 8.0)
    comps = find_salary_comparables(panels.panel_2027; k = 8)
    valuations = evaluate_kuminga_valuations(sal_models, comps, stints, panels)

    figs = [
        ("fig1_career.svg", plot_kuminga_career_trajectory(stints)),
        ("fig2_role.svg", plot_kuminga_role_playtypes(playtypes, shot_grav)),
        ("fig3_wowy.svg", plot_kuminga_ecosystem_wowy(wowy, game_decomp)),
        ("fig4_changers.svg", plot_team_changers_benchmark(changers)),
        ("fig5_salary.svg", plot_salary_market_curve(sal_models)),
        ("fig6_comps.svg", plot_kuminga_valuation_comps(valuations, comps)),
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
