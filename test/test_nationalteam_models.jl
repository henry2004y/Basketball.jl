@testset "Basketball.NationalTeam Statistical Models" begin
    @testset "Crosswalk & Pinyin Normalization" begin
        @test normalize_pinyin_key("Guo Ailun") == normalize_pinyin_key("Ailun Guo")
        @test normalize_pinyin_key("Hu, Jinqiu") == "hu jinqiu"
        @test is_prc_domestic_player("jinqiu-hu-1", "Jinqiu Hu", "CHN", false) == true
        @test is_prc_domestic_player("ying-chun-chen-1", "Ying-Chun Chen", "TPE", false) == false
        @test is_prc_domestic_player("adonis-arms-1", "Adonis Arms", "USA", true) == false
        @test is_prc_domestic_player("unknown-import-1", "John Doe", "", true) == false
        @test is_powerhouse_club("guangdong-southern-tigers") == true
        @test is_powerhouse_club("zhejiang-lions") == true
        @test is_powerhouse_club("nanjing-monkey-kings") == false
        @test opponent_info("SRB").tier == "Tier 1: World / Oceania"
        @test opponent_info("JPN").tier == "Tier 2: Asia Contender"
        @test opponent_info("MGL").tier == "Tier 3: Qualifier Lower"
    end

    @testset "Offline End-to-End Pipeline on Synthetic Data" begin
        sim = simulate_nationalteam_data(; seed = 2026, n_seasons = 8, n_domestic_per_season = 90)
        @test validate_cba_seasons(sim.cba_players, sim.cba_teams)
        @test validate_cba_bios(sim.cba_bios)
        @test validate_fiba_china_games(sim.fiba_boxscores, sim.fiba_games, sim.fiba_rosters)

        # Parquet round-trip check
        mktempdir() do tmp
            cp_p = joinpath(tmp, "cba_p.parquet")
            ct_p = joinpath(tmp, "cba_t.parquet")
            cb_p = joinpath(tmp, "cba_b.parquet")
            fb_p = joinpath(tmp, "fiba_b.parquet")
            fg_p = joinpath(tmp, "fiba_g.parquet")
            fr_p = joinpath(tmp, "fiba_r.parquet")

            save_cba_seasons(cp_p, ct_p, sim.cba_players, sim.cba_teams)
            save_cba_bios(cb_p, sim.cba_bios)
            save_fiba_china_games(fb_p, fg_p, fr_p, sim.fiba_boxscores, sim.fiba_games, sim.fiba_rosters)

            p2, t2 = load_cba_seasons(cp_p, ct_p)
            b2 = load_cba_bios(cb_p)
            fb2, fg2, fr2 = load_fiba_china_games(fb_p, fg_p, fr_p)
            @test nrow(p2) == nrow(sim.cba_players)
            @test nrow(t2) == nrow(sim.cba_teams)
            @test nrow(b2) == nrow(sim.cba_bios)
            @test nrow(fb2) == nrow(sim.fiba_boxscores)
            @test nrow(fg2) == nrow(sim.fiba_games)
            @test nrow(fr2) == nrow(sim.fiba_rosters)
        end

        cba_df = compute_cba_metrics(sim.cba_players, sim.cba_teams, sim.cba_bios; min_games = 15, min_minutes = 250.0)
        # Foreign imports & TPE players excluded from PRC domestic pool
        @test all(x -> !startswith(x, "import-player"), cba_df.player_slug)
        @test all(x -> !startswith(x, "tpe-player"), cba_df.player_slug)
        @test all(x -> 0.0 <= x <= 1.0, cba_df.team_import_usg_share)
        @test mean(cba_df.team_import_usg_share) > 0.15

        fiba_df = compute_fiba_metrics(sim.fiba_boxscores, sim.fiba_games, sim.fiba_rosters)
        @test nrow(fiba_df) == nrow(sim.fiba_boxscores)

        sel_panel = build_selection_panel(cba_df, fiba_df, sim.fiba_rosters)
        @test nrow(sel_panel) > 100
        @test sum(sel_panel.selected) > 20

        trans_panel = build_translation_panel(cba_df, fiba_df)
        @test nrow(trans_panel) > 50
        # Non-CBA player (Kaier Li, pid 999001) should not be in CBA translation panel
        @test !("li-kaier" in trans_panel.canonical_id)

        audit_res = audit_selection_coverage(sel_panel)
        @test nrow(audit_res.position_summary) >= 4
        @test nrow(audit_res.competition_summary) == 5

        sel_res = fit_selection_models(sel_panel)
        @test 0.5 < sel_res.m2_all.auc <= 1.0
        @test nrow(sel_res.prob_curves) > 50

        trans_res = fit_translation_models(trans_panel, fiba_df)
        @test nrow(trans_res.tier_summary) == 3
        @test nrow(trans_res.skill_slopes) == 24

        cf_df = compute_counterfactual_rosters(sel_panel, trans_res)
        @test nrow(cf_df) == 5
        @test all(isfinite, cf_df.actual_pred_eff40)
        @test all(isfinite, cf_df.optimal_pred_eff40)
        @test all(x -> x >= -1e-9, cf_df.selection_gap_eff40)

        cases = build_player_case_studies(sel_panel, trans_panel, fiba_df)
        @test nrow(cases.nt_profiles) > 0
        @test nrow(cases.non_cba_profiles) > 0
    end
end
