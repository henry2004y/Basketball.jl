@testset "Basketball.Kuminga Fit & Salary Valuation Models" begin
    @testset "Contracts Normalization, HTML Parsing & Parquet Round-Trip" begin
        @test normalize_player_name("Luka Dončić") == "lukadoncic"
        @test normalize_player_name("Nikola Jokić") == "nikolajokic"
        @test normalize_player_name("Alperen Şengün") == "alperensengun"
        @test normalize_player_name("Bobby Portis Jr.") == "bobbyportis"
        @test normalize_player_name("Robert Williams III") == "robertwilliams"

        sample_html = """
        <table id="player-contracts">
        <tbody>
        <tr><th data-stat="ranker" csk="1">1</th><td data-append-csv="kuminjo01" data-stat="player"><a href="/players/k/kuminjo01.html">Jonathan Kuminga</a></td><td data-stat="team_id"><a href="/contracts/MIN.html">MIN</a></td><td data-stat="y1" csk="6064000">\$6,064,000</td><td class="right salary-pl" data-stat="y2" csk="6367200">\$6,367,200</td><td data-stat="remain_gtd" csk="6064000">\$6,064,000</td></tr>
        <tr><th data-stat="ranker" csk="2">2</th><td data-append-csv="waived01" data-stat="player"><a href="/players/w/waived01.html">Test Waived</a></td><td data-stat="team_id"><a href="/contracts/ATL.html">ATL</a></td><td data-stat="y1" csk="5000000">\$5,000,000</td><td data-stat="y2" csk="0"></td><td data-stat="remain_gtd" csk="5000000">\$5,000,000</td></tr>
        <tr><th data-stat="ranker" csk="3">3</th><td data-append-csv="waived01" data-stat="player"><a href="/players/w/waived01.html">Test Waived</a></td><td data-stat="team_id"><a href="/contracts/GSW.html">GSW</a></td><td data-stat="y1" csk="2000000">\$2,000,000</td><td data-stat="y2" csk="0"></td><td data-stat="remain_gtd" csk="2000000">\$2,000,000</td></tr>
        </tbody>
        </table>
        """
        parsed = Basketball._parse_bref_contracts_html(sample_html; season = 2027)
        @test validate_nba_contracts(parsed)
        @test nrow(parsed) == 2
        krow = filter(r -> r.bref_id == "kuminjo01", parsed)[1, :]
        @test krow.salary_y1 == 6_064_000.0
        @test krow.y2_option == "player"
        wrow = filter(r -> r.bref_id == "waived01", parsed)[1, :]
        @test wrow.salary_y1 == 7_000_000.0
        @test wrow.team_abbreviation == "ATL"

        mktempdir() do tmp
            cpath = joinpath(tmp, "contracts.parquet")
            save_nba_contracts(cpath, parsed)
            c_loaded = load_nba_contracts(cpath)
            @test nrow(c_loaded) == 2
            @test c_loaded.salary_y1 == parsed.salary_y1
        end
    end

    @testset "Offline End-to-End Kuminga & Valuation Pipeline" begin
        sim = simulate_player_eval_dataset(; seed = 2027)
        data = sim.profiles
        contracts = sim.contracts
        @test validate_player_profiles(data)
        @test validate_nba_contracts(contracts)

        mktempdir() do tmp
            pdir = joinpath(tmp, "profiles")
            save_player_profiles(pdir, data)
            loaded = load_player_profiles(pdir)
            @test nrow(loaded.player_base) == nrow(data.player_base)
            @test nrow(loaded.synergy_off) == nrow(data.synergy_off)
        end

        stints = build_kuminga_stint_splits(data)
        @test nrow(stints) == 8
        @test "2025-26 GSW" in stints.stint_label
        @test "2025-26 ATL (Reg)" in stints.stint_label
        @test "2026-27 MIN" in stints.stint_label
        min_stint = filter(r -> r.stint_label == "2026-27 MIN", stints)[1, :]
        @test min_stint.usg_pct < 0.21
        @test min_stint.net_rating > 5.0

        playtypes = build_playtype_evolution(data)
        @test nrow(playtypes.summary) == 6
        @test nrow(playtypes.details) >= 30

        sg = build_kuminga_shot_gravity_profile(data)
        @test nrow(sg.shot_diet) == 6
        @test sg.shot_quality_2027.observed
        @test sg.gravity_2027.observed
        @test sg.gravity_2027.off_ball_perimeter > sg.gravity_2027.on_ball_perimeter

        eco = build_team_ecosystem_comparison(data)
        @test nrow(eco.team_history) == 7
        @test nrow(eco.with_without) >= 5
        @test nrow(eco.min_peers) >= 5

        wowy = build_wowy_lineup_audit(data; min_poss_duo = 100.0, min_poss_5man = 30.0)
        @test nrow(wowy.kuminga_duos) >= 6
        @test nrow(wowy.kuminga_5man) >= 1
        @test isfinite(wowy.duo_model_r2)

        lmm = fit_role_efficiency_models(data; seasons = 2022:2027, min_minutes = 200.0)
        @test lmm.n_obs >= 200
        @test nrow(lmm.coefficients) >= 15
        @test nrow(lmm.usage_ts_curve) == 10

        gdec = fit_kuminga_game_decomposition(data)
        @test gdec.n_games >= 150
        @test nrow(gdec.decomposition) == 12
        oax_all = filter(r -> r.comparison == "2022_26_GSW_to_2027_MIN", gdec.decomposition)
        base_pm = filter(r -> startswith(r.component, "1."), oax_all).value[1]
        tgt_pm = filter(r -> startswith(r.component, "6."), oax_all).value[1]
        contribs = sum(filter(r -> r.component[1] in ('2', '3', '4', '5'), oax_all).value)
        @test isapprox(base_pm + contribs, tgt_pm; atol = 1e-10)
        oax26 = filter(r -> r.comparison == "2026_GSW_to_2027_MIN", gdec.decomposition)
        @test filter(r -> startswith(r.component, "6."), oax26).value[1] >
              filter(r -> startswith(r.component, "1."), oax26).value[1]

        chg = analyze_league_team_changers(data; seasons = 2022:2027, min_minutes_prev = 200.0, min_minutes_curr = 150.0)
        @test chg.n_changers >= 2
        @test isfinite(chg.kuminga_gsw_to_min.delta_net)

        panels = build_salary_modeling_panel(data, contracts)
        @test panels.n_vet_2026 >= 40
        @test panels.n_vet_2027 >= 40
        k27 = filter(r -> r.player_id == KUMINGA_PLAYER_ID, panels.panel_2027)
        @test nrow(k27) == 1
        @test k27.is_rookie_scale_bool[1] == false

        sal_models = fit_salary_valuation_models(panels; k_folds = 5, lambda = 8.0)
        @test nrow(sal_models.cv_summary) == 3
        @test all(isfinite, sal_models.cv_summary.r2_log_cv)

        comps = find_salary_comparables(panels.panel_2027; k = 8)
        @test nrow(comps.comparables) == 8
        @test comps.median_salary_m > 0.0

        vals = evaluate_kuminga_valuations(sal_models, comps, stints, panels)
        @test nrow(vals) >= 6
        @test all(v -> v > 0.0 && v < 80.0, vals.fair_salary_m)
    end
end
