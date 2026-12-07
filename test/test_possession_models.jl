@testset "Possession Panel, Diagnostics & LMM Parameter Recovery" begin
    @testset "ASCII Diacritic Folding" begin
        @test ascii_fold("Luka Dončić") == "Luka Doncic"
        @test ascii_fold("Nikola Jokić") == "Nikola Jokic"
        @test ascii_fold("Kristaps Porziņģis") == "Kristaps Porzingis"
        @test ascii_fold("Dennis Schröder") == "Dennis Schroder"
        @test ascii_fold("Stephen Curry") == "Stephen Curry"
    end

    @testset "Panel Construction, Diagnostics & LMM Inference" begin
        rng = MersenneTwister(2026)
        bundle = simulate_possession_seasons(;
            n_teams = 30,
            n_seasons = 10,
            players_per_team = 10,
            beta_top = 0.8,
            beta_top_sq = -0.95,
            beta_passes = 0.9,
            beta_talent = 2.6,
            beta_po_dropoff = -1.25,
            rng = rng,
        )

        p_panel = build_player_possession_panel(bundle.player_tracking, bundle.player_advanced)
        rs_panel = build_team_possession_panel(bundle.player_tracking, bundle.player_advanced, bundle.team_stats; season_type = "Regular Season")
        po_panel = build_team_possession_panel(bundle.player_tracking, bundle.player_advanced, bundle.team_stats; season_type = "Playoffs")
        paired = build_playoff_paired_panel(rs_panel, po_panel)

        @test nrow(rs_panel) == 300
        @test nrow(po_panel) == 160
        @test nrow(paired) == 160
        @test nrow(p_panel) > 1500

        # Season-centered r_ortg must have zero mean per season
        for sdf in groupby(rs_panel, :season)
            @test isapprox(mean(sdf.r_ortg), 0.0; atol = 1e-10)
        end

        # Concentration invariants
        @test all(0.0 .< rs_panel.top_hhi .<= 1.0)
        @test all(rs_panel.eff_handlers .>= 1.0)
        @test all(0.0 .< rs_panel.top1_top_share .<= 1.0)

        # Diagnostics
        trends = era_possession_trends(rs_panel)
        @test nrow(trends) == 10

        bins = style_bin_summary(rs_panel; by_col = :top1_top_pg, n_bins = 4)
        @test nrow(bins) == 4
        @test sum(bins.n_teams) == nrow(rs_panel)

        quad = quadrant_summary(rs_panel, paired)
        @test nrow(quad) == 4
        @test sum(quad.n_teams) == nrow(rs_panel)

        champs = champion_profiles(rs_panel, paired)
        @test nrow(champs) == 10
        @test all(champs.po_w .== 16)

        tiers = playoff_dropoff_by_tier(paired; n_bins = 3)
        @test nrow(tiers) == 3

        hv = hub_vs_heliocentric_summary(p_panel, rs_panel; min_touches_pg = 50.0)
        @test nrow(hv.players) > 0
        @test nrow(hv.summary) >= 2

        cases = extract_case_studies(rs_panel, paired, p_panel)
        @test nrow(cases.iconic_teams) >= 1

        # LMM suite on team offense
        m_null = fit_offense_lmm(rs_panel; outcome = :r_ortg, spec = :null)
        m_naive = fit_offense_lmm(rs_panel; outcome = :r_ortg, spec = :naive_linear)
        m_talent = fit_offense_lmm(rs_panel; outcome = :r_ortg, spec = :talent_only)
        m_full_lin = fit_offense_lmm(rs_panel; outcome = :r_ortg, spec = :full_linear)
        m_full = fit_offense_lmm(rs_panel; outcome = :r_ortg, spec = :full)
        m_hhi = fit_offense_lmm(rs_panel; outcome = :r_ortg, spec = :hhi_full)
        m_share = fit_offense_lmm(rs_panel; outcome = :r_ortg, spec = :share_full)

        @test m_null.converged
        @test m_full.converged
        @test m_hhi.converged
        @test m_share.converged
        @test m_full.marginal_r2 > m_naive.marginal_r2

        fe_full = fixed_effects_table(m_full)
        row_sq = filter(r -> r.term == "z_top1_top_pg_sq", fe_full)[1, :]
        row_pass = filter(r -> r.term == "z_team_passes_pg", fe_full)[1, :]
        row_pie = filter(r -> r.term == "z_star_pie", fe_full)[1, :]
        @test row_sq.estimate < -0.3
        @test row_sq.p_value < 0.01
        @test row_pass.estimate > 0.2
        @test row_pie.estimate > 1.0

        cmp = compare_possession_models(
            "Null" => m_null,
            "Naive Linear" => m_naive,
            "Talent Only" => m_talent,
            "Full Linear" => m_full_lin,
            "Full Quad" => m_full,
        )
        @test nrow(cmp) == 5
        @test cmp.lrt_p_vs_base[5] < 1e-6

        curve = marginal_top_curve(m_full, rs_panel; grid_n = 30)
        @test nrow(curve) == 30
        @test all(curve.lower .<= curve.pred .<= curve.upper)

        ff = fit_four_factors_suite(rs_panel; spec = :full_linear)
        @test nrow(ff) > 30
        @test "r_efg" in ff.outcome
        @test "w_pct_100" in ff.outcome

        # Playoff drop-off LMM recovers negative dominance drop-off
        po_mod = fit_playoff_dropoff_lmm(paired; outcome = :po_r_ortg_delta, spec = :full)
        @test po_mod.converged
        fe_po = fixed_effects_table(po_mod)
        po_top = filter(r -> r.term == "z_rs_top1_top_pg", fe_po)[1, :]
        @test po_top.estimate < -0.4
        @test po_top.p_value < 0.01

        # Within-player longitudinal Mundlak model
        w_mod = fit_within_player_lmm(p_panel, rs_panel; min_seasons = 3, min_top_pg = 3.0)
        @test w_mod.converged
        fe_w = fixed_effects_table(w_mod)
        @test "top_within" in fe_w.term
        @test "top_between" in fe_w.term
    end
end
