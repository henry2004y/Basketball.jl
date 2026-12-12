# English article builder for Topic 7 (strictly synchronized with content_zh.jl):
# Jonathan Kuminga Career Fit ("Trifoliate North, Orange South") & NBA Fair Market Salary Valuation

function _kum_en_stint(lbl::AbstractString)
    lbl == "2021-22 GSW" && return "2021–22 GSW"
    lbl == "2022-23 GSW" && return "2022–23 GSW"
    lbl == "2023-24 GSW" && return "2023–24 GSW"
    lbl == "2024-25 GSW" && return "2024–25 GSW"
    lbl == "2025-26 GSW" && return "2025–26 GSW"
    lbl == "2025-26 ATL (Reg)" && return "2025–26 ATL (Reg)"
    lbl == "2025-26 ATL (PO)" && return "2025–26 ATL (PO)"
    lbl == "2026-27 MIN" && return "2026–27 MIN"
    return String(lbl)
end

function _kum_en_model(m::AbstractString)
    m == "Vet_2026_Pricing" && return "2025–26 Veteran Pricing Model"
    m == "Vet_2027_Live" && return "2026–27 Live Pricing Model"
    m == "Full_2026_RookieCtrl" && return "Full-League Rookie-Controlled Model"
    m == "Comp_Median_12" && return "12-Wing Comparable Median"
    m == "Triangulated_Consensus" && return "Three-Method Equal-Weight Mean"
    m == "Model_Consensus" && return "Two-Model Counterfactual Mean"
    return String(m)
end

function _kum_en_scenario(s::AbstractString)
    s == "1. 2023-24 GSW Breakout" && return "Scenario 1: 2023–24 GSW Breakout"
    s == "2. 2024-25 GSW Over-Usage Dip" && return "Scenario 2: 2024–25 GSW Over-Usage Dip"
    s == "2b. 2025-26 Combined (Pre-FA)" && return "Scenario 2b: 2025–26 Combined (Pre-FA)"
    s == "3. 2026-27 MIN Current (Actual)" && return "Scenario 3: 2026–27 MIN Current (Actual)"
    s == "4. 2026-27 MIN Ceiling (SQ Reversion)" && return "Scenario 4: 2026–27 MIN Ceiling (2PT SQ Reversion)"
    return String(s)
end

function kuminga_content_en(res::AbstractDict, fig_dir::AbstractString)
    ds = res["dataset"]
    car = res["career"]
    eco = res["ecosystem"]
    mods = res["models"]
    val = res["valuation"]
    figs = res["figures"]

    stints = car["stints"]
    s24 = _kum_find_by(stints, "stint_label", "2023-24 GSW")
    s25 = _kum_find_by(stints, "stint_label", "2024-25 GSW")
    s26g = _kum_find_by(stints, "stint_label", "2025-26 GSW")
    s26p = _kum_find_by(stints, "stint_label", "2025-26 ATL (PO)")
    s27 = _kum_find_by(stints, "stint_label", "2026-27 MIN")

    pt_sum = car["playtype_summary"]
    pt25 = _kum_find_by(pt_sum, "season", 2025)
    pt26 = _kum_find_by(pt_sum, "season", 2026)
    pt27 = _kum_find_by(pt_sum, "season", 2027)

    sd = car["shot_diet"]
    sd25 = _kum_find_by(sd, "season", 2025)
    sd27 = _kum_find_by(sd, "season", 2027)
    sq27 = car["shot_quality_2027"]
    gr27 = car["gravity_2027"]

    lmm_coefs = mods["role_lmm_coefs"]
    lmm_sec_w = _kum_find_by2(lmm_coefs, "model", "LMM_TS_Wings", "term", "sec_c")
    lmm_rel_ts = _kum_find_by2(lmm_coefs, "model", "LMM_RelNetRtg", "term", "ts_pp")
    lmm_rel_tov = _kum_find_by2(lmm_coefs, "model", "LMM_RelNetRtg", "term", "tov_pp")

    oax = filter(r -> r["comparison"] == "2026_GSW_to_2027_MIN", mods["oaxaca_decomposition"])
    oax_fit = _kum_find_by(oax, "component", "5. Pure MIN Tactical Fit Residual")

    gm_coefs = mods["game_decomp_coefs"]
    gm_ts_b = _kum_find_by2(gm_coefs, "model", "Game_PM", "term", "game_ts_pp")
    gm_tov_b = _kum_find_by2(gm_coefs, "model", "Game_PM", "term", "tov_per36")
    gm_min_b = _kum_find_by2(gm_coefs, "model", "Game_PM", "term", "is_min")

    chg = mods["kuminga_gsw_to_min_changer"]

    cv26 = _kum_find_by(val["cv_summary"], "model", "Vet_2026_Pricing")
    cv27 = _kum_find_by(val["cv_summary"], "model", "Vet_2027_Live")
    csum = val["comps_summary"]
    ladder = val["valuation_ladder"]
    val_24 = _kum_find_by2(ladder, "scenario", "1. 2023-24 GSW Breakout", "method", "Vet_2026_Pricing")
    val_25 = _kum_find_by2(ladder, "scenario", "2. 2024-25 GSW Over-Usage Dip", "method", "Vet_2026_Pricing")
    val_26pre = _kum_find_by2(ladder, "scenario", "2b. 2025-26 Combined (Pre-FA)", "method", "Vet_2026_Pricing")
    val_27_m26 = _kum_find_by2(ladder, "scenario", "3. 2026-27 MIN Current (Actual)", "method", "Vet_2026_Pricing")
    val_27_m27 = _kum_find_by2(ladder, "scenario", "3. 2026-27 MIN Current (Actual)", "method", "Vet_2027_Live")
    val_27_comp = _kum_find_by2(ladder, "scenario", "3. 2026-27 MIN Current (Actual)", "method", "Comp_Median_12")
    val_27_cons = _kum_find_by2(ladder, "scenario", "3. 2026-27 MIN Current (Actual)", "method", "Triangulated_Consensus")
    val_ceil_cons = _kum_find_by2(ladder, "scenario", "4. 2026-27 MIN Ceiling (SQ Reversion)", "method", "Model_Consensus")
    val_ceil_m26 = _kum_find_by2(ladder, "scenario", "4. 2026-27 MIN Ceiling (SQ Reversion)", "method", "Vet_2026_Pricing")
    val_ceil_m27 = _kum_find_by2(ladder, "scenario", "4. 2026-27 MIN Ceiling (SQ Reversion)", "method", "Vet_2027_Live")

    hero = DOM.section(
        DOM.span("Topic Study 07 · Player Fit & Market Valuation"; class = "topic-badge"),
        DOM.h1("Changed Soil or Changed Role? Auditing Jonathan Kuminga's Timberwolves Surge & Fair NBA Salary (2021–2027)"; class = "article-title"),
        DOM.p(
            "Basketball history has a sense of irony: Golden State drafted Jonathan Kuminga at No. 7 in 2021 using Minnesota's pick from the Andrew Wiggins trade. Five years later, after an uneven Warriors tenure, a mid-season stop in Atlanta, and a declined \$24.3M team option, Kuminga signed a \$6.06M deal with Minnesota and became a high-plus-minus starter. Is his turnaround an ecosystem effect (\"trifoliate in the north, orange in the south\") or genuine role adaptation, and what is he actually worth on the open NBA market?";
            class = "article-subtitle",
        ),
        DOM.div(
            string(
                "Sample Scope: 6 NBA Seasons (2021–22 to 2026–27) · ",
                _kum_fmt_int(ds["n_kuminga_reg_games"]),
                " Kuminga Regular-Season Game Logs · ",
                _kum_fmt_int(ds["n_lmm_obs"]),
                " League Tracking Observations · ",
                _kum_fmt_int(ds["n_contracts"]),
                " Official 2026–27 NBA Contracts",
            );
            class = "article-meta",
        );
        class = "hero",
    )

    kpis = kpi_grid(
        [
            (
                label = "2026–27 MIN On-Court NetRtg",
                value = string(_kum_fmt_num(s27["net_rating"]; digits = 1, signed = true)),
                note = string(
                    "Up ",
                    _kum_fmt_num(chg["delta_net"]; digits = 1, signed = true),
                    " vs. 2025–26 GSW (",
                    _kum_fmt_num(s26g["net_rating"]; digits = 1, signed = true),
                    "); team-adjusted relative lift is ",
                    _kum_fmt_num(chg["delta_rel_net"]; digits = 1, signed = true),
                ),
            ),
            (
                label = "Tactical Role Compression",
                value = string(_kum_fmt_pct(s26g["usg_pct"]; digits = 1), " → ", _kum_fmt_pct(s27["usg_pct"]; digits = 1)),
                note = string(
                    "Self-creation share cut from ",
                    _kum_fmt_pct(pt26["self_creation_share"]; digits = 1),
                    " to ",
                    _kum_fmt_pct(pt27["self_creation_share"]; digits = 1),
                    "; C&S 3P% up to ",
                    _kum_fmt_pct(sd27["cs_fg3_pct"]; digits = 1),
                ),
            ),
            (
                label = "Fair Market Valuation",
                value = string(_kum_fmt_usd_m(val_27_cons["fair_salary_m"]; digits = 2)),
                note = string(
                    _kum_fmt_pct(val_27_cons["cap_pct"]; digits = 1),
                    " of cap (Surplus Value ",
                    _kum_fmt_usd_m(val_27_cons["surplus_m"]; digits = 2, signed = true),
                    "/yr vs. \$6.06M actual)",
                ),
            ),
            (
                label = "Veteran Pricing CV Accuracy",
                value = string("log-R² = ", _kum_fmt_num(cv26["r2_log_cv"]; digits = 3)),
                note = string(
                    _kum_fmt_int(cv26["n_players"]),
                    " non-rookie-scale veterans; 12-comp wing median ",
                    _kum_fmt_usd_m(csum["median_salary_m"]; digits = 2),
                ),
            ),
        ]
    )

    exec_summary = callout_box(
        "Core Findings: Half Timberwolves Ecosystem Dividend, Half Role-Compression Fit",
        [
            string(
                "1. Real improvement with hidden cracks underneath: In 2026–27 with Minnesota, Kuminga is playing a career-high ",
                _kum_fmt_num(s27["mpg"]; digits = 1),
                " MPG, shooting a career-best ",
                _kum_fmt_pct(s27["fg3_pct"]; digits = 1),
                " from three, cutting turnover rate to ",
                _kum_fmt_pct(s27["tov_pct"]; digits = 1),
                ", and posting a ",
                _kum_fmt_num(s27["def_rating"]; digits = 1),
                " DRtg and ",
                _kum_fmt_num(s27["net_rating"]; digits = 1, signed = true),
                " Net Rating. Yet his overall True Shooting remains ",
                _kum_fmt_pct(s27["ts_pct"]; digits = 1),
                " (below league average), free-throw accuracy sits at ",
                _kum_fmt_pct(s27["ft_pct"]; digits = 1),
                ", and NBA×AWS Shot Quality reveals his 2-point FG% (",
                _kum_fmt_pct(sq27["fg2_pct"]; digits = 1),
                ") trails expected 2PT quality (",
                _kum_fmt_pct(sq27["avg_shot_quality_2pt"]; digits = 1),
                ") by ",
                _kum_fmt_pp(100.0 * sq27["fg2_pct_above_expected"]; digits = 1),
                ".",
            ),
            string(
                "2. Decomposing \"Changed Soil vs. Changed Role\": Across ",
                _kum_fmt_int(ds["n_team_changers"]),
                " NBA rotation team-changers (2022–2027), Kuminga's raw GSW→MIN jump (",
                _kum_fmt_num(chg["delta_net"]; digits = 1, signed = true),
                ", top ",
                _kum_fmt_num(100.0 * (1.0 - chg["pct_rank_delta_net"]); digits = 1),
                "% of movers) includes ",
                _kum_fmt_num(chg["delta_team_net"]; digits = 1),
                " points of pure team-baseline gap. Subtracting team baselines leaves a real ",
                _kum_fmt_num(chg["delta_rel_net"]; digits = 1, signed = true),
                " relative lift (",
                _kum_fmt_num(100.0 * chg["pct_rank_delta_rel_net"]; digits = 1),
                "th percentile). Synergy, AWS Gravity, and Oaxaca decompositions show Minnesota unlocked this by slashing his inefficient self-creation (",
                _kum_fmt_pct(pt26["self_creation_share"]; digits = 1),
                " at ",
                _kum_fmt_num(pt26["self_creation_ppp"]; digits = 2),
                " PPP in GSW→",
                _kum_fmt_pct(pt27["finishing_share"]; digits = 1),
                " off-ball/finishing in MIN, ",
                _kum_fmt_pct(sd27["cs_fg3_pct"]; digits = 1),
                " C&S 3P%) while surrounding him with Gobert, McDaniels, and LaMelo Ball.",
            ),
            string(
                "3. Fair Market Salary Valuation: Taking the equal-weighted average of 2025–26 veteran pricing (",
                _kum_fmt_usd_m(val_27_m26["fair_salary_m"]; digits = 2),
                "), 2026–27 live production pricing (",
                _kum_fmt_usd_m(val_27_m27["fair_salary_m"]; digits = 2),
                "), and 12 nearest-neighbor veteran wings (",
                _kum_fmt_usd_m(val_27_comp["fair_salary_m"]; digits = 2),
                " median) yields a composite fair valuation of ",
                _kum_fmt_usd_m(val_27_cons["fair_salary_m"]; digits = 2),
                " (",
                _kum_fmt_pct(val_27_cons["cap_pct"]; digits = 1),
                " of cap; \$16M–\$22M primary band), rising to ",
                _kum_fmt_usd_m(val_ceil_cons["fair_salary_m"]; digits = 2),
                " if 2PT finishing regresses to expected shot quality. This helps explain why Golden State balked at \$30M and Atlanta declined \$24.3M, while Minnesota captured ",
                _kum_fmt_usd_m(val_27_cons["surplus_m"]; digits = 2),
                "/yr in surplus value at \$6.06M, making it likely that Kuminga opts out of his \$6.37M 2027–28 player option.",
            ),
        ];
        kind = :verdict,
    )

    stint_rows = [
        [
            _kum_en_stint(r["stint_label"]),
            string(r["gp"]),
            _kum_fmt_num(r["mpg"]; digits = 1),
            _kum_fmt_num(r["ppg"]; digits = 1),
            _kum_fmt_pct(r["usg_pct"]; digits = 1),
            _kum_fmt_pct(r["ts_pct"]; digits = 1),
            _kum_fmt_pct(r["fg3_pct"]; digits = 1),
            _kum_fmt_pct(r["ft_pct"]; digits = 1),
            _kum_fmt_pct(r["tov_pct"]; digits = 1),
            _kum_fmt_num(r["off_rating"]; digits = 1),
            _kum_fmt_num(r["def_rating"]; digits = 1),
            _kum_fmt_num(r["net_rating"]; digits = 1, signed = true),
            _kum_fmt_num(r["rel_net_rating"]; digits = 1, signed = true),
        ] for r in stints
    ]

    sec1 = [
        DOM.h2("1. Six Seasons, Three Franchises: Where Did Kuminga Actually Improve?"),
        DOM.p(
            "Evaluating whether Kuminga has truly \"broken out\" in Minnesota requires putting all six seasons (including a game-log split of his 2025–26 mid-season trade from Golden State to Atlanta, Atlanta's 2026 playoff series, and his first 24 games in Minnesota) on a single standardized footing (Table 1).",
        ),
        data_table(
            ["Stint", "GP", "MPG", "PPG", "USG%", "TS%", "3P%", "FT%", "TOV%", "ORtg", "DRtg", "NetRtg", "Rel Net"],
            stint_rows;
            caption = "Table 1: Jonathan Kuminga's eight career stints (2025–26 regular season split by team from game logs; Rel Net = On-Court NetRtg minus team baseline NetRtg).",
        ),
        DOM.p(
            string(
                "Table 1 and Figure 1 expose a common misconception: Kuminga did not lack opportunity in Golden State; rather, he experienced an efficiency collapse when pushed into a high-usage creator role. In 2023–24 he averaged ",
                _kum_fmt_num(s24["ppg"]; digits = 1),
                " PPG in ",
                _kum_fmt_num(s24["mpg"]; digits = 1),
                " MPG on ",
                _kum_fmt_pct(s24["usg_pct"]; digits = 1),
                " usage and ",
                _kum_fmt_pct(s24["ts_pct"]; digits = 1),
                " TS%. When his usage climbed to ",
                _kum_fmt_pct(s25["usg_pct"]; digits = 1),
                " (2024–25) and ",
                _kum_fmt_pct(s26g["usg_pct"]; digits = 1),
                " (2025–26 GSW), True Shooting plunged to ",
                _kum_fmt_pct(s25["ts_pct"]; digits = 1),
                "–",
                _kum_fmt_pct(s26g["ts_pct"]; digits = 1),
                ", turnovers spiked to ",
                _kum_fmt_pct(s26g["tov_pct"]; digits = 1),
                ", and Golden State was outscored by ",
                _kum_fmt_num(s26g["net_rating"]; digits = 1),
                " per 100 possessions with him on the floor.",
            ),
        ),
        DOM.p(
            string(
                "In Minnesota, the contrast is stark in both directions. Positively, he is playing ",
                _kum_fmt_num(s27["mpg"]; digits = 1),
                " MPG, hitting ",
                _kum_fmt_pct(s27["fg3_pct"]; digits = 1),
                " from three, trimming turnovers to ",
                _kum_fmt_pct(s27["tov_pct"]; digits = 1),
                ", and anchoring a ",
                _kum_fmt_num(s27["def_rating"]; digits = 1),
                " DRtg for a ",
                _kum_fmt_num(s27["net_rating"]; digits = 1, signed = true),
                " Net Rating (",
                _kum_fmt_num(s27["total_pm"]; digits = 0, signed = true),
                " cumulative plus-minus). Yet his usage is down to ",
                _kum_fmt_pct(s27["usg_pct"]; digits = 1),
                " (",
                _kum_fmt_num(s27["pts_per36"]; digits = 1),
                " PTS/36, a career low), True Shooting sits at ",
                _kum_fmt_pct(s27["ts_pct"]; digits = 1),
                ", free-throw shooting remains ",
                _kum_fmt_pct(s27["ft_pct"]; digits = 1),
                ", and his PIE (",
                _kum_fmt_pct(s27["pie"]; digits = 1),
                ") is actually lower than in 2023–25 (",
                _kum_fmt_pct(s24["pie"]; digits = 1),
                "–",
                _kum_fmt_pct(s25["pie"]; digits = 1),
                ").",
            ),
        ),
        figure_block(
            joinpath(fig_dir, figs["fig1"]);
            number = "Figure 1",
            title = "Kuminga's Career Usage, Shooting Efficiency & Net Rating Across 8 Stints",
            caption = "Panel A tracks USG%, TS%, and 3P% across Golden State, Atlanta, and Minnesota; Panel B compares On-Court Net Rating against each team's overall Net Rating baseline.",
        ),
    ]

    pt_rows = [
        [
            string(r["season"] - 1, "–", lpad(mod(r["season"], 100), 2, '0')),
            r["team_abbreviation"],
            _kum_fmt_int(r["total_poss"]),
            _kum_fmt_pct(r["self_creation_share"]; digits = 1),
            _kum_fmt_num(r["self_creation_ppp"]; digits = 2),
            _kum_fmt_pct(r["finishing_share"]; digits = 1),
            _kum_fmt_num(r["finishing_ppp"]; digits = 2),
            _kum_fmt_num(r["overall_ppp"]; digits = 2),
        ] for r in pt_sum
    ]

    pt27_det = filter(r -> r["season"] == 2027, car["playtype_details"])
    pt27_rows = [
        [
            r["play_type"],
            _kum_fmt_int(r["poss"]),
            _kum_fmt_pct(r["poss_share"]; digits = 1),
            _kum_fmt_num(r["ppp"]; digits = 3),
            _kum_fmt_pct(r["percentile"]; digits = 1),
            _kum_fmt_pct(r["efg_pct"]; digits = 1),
            _kum_fmt_pct(r["tov_poss_pct"]; digits = 1),
        ] for r in pt27_det
    ]

    sec2 = [
        DOM.h2("2. Tactical Role Re-Engineering & Spatial Gravity Anatomy"),
        DOM.p(
            "Optical tracking and Synergy play-type logs reveal why Golden State and Minnesota look like two different players: the two coaching staffs handed Kuminga opposite offensive roles.",
        ),
        data_table(
            ["Season", "Team", "Synergy Poss", "Self-Creation Share", "Self-Creation PPP", "Off-Ball / Fin. Share", "Off-Ball / Fin. PPP", "Total PPP"],
            pt_rows;
            caption = "Table 2: Evolution of Kuminga's Synergy offensive play-type mix (Self-Creation = Isolation + P&R Ball-Handler + Post-Up; Off-Ball / Finishing = Transition + Spot-Up + Cut + Off-Rebound).",
        ),
        DOM.p(
            string(
                "During his final two Warriors years, Kuminga's self-creation share ballooned to ",
                _kum_fmt_pct(pt25["self_creation_share"]; digits = 1),
                " (2024–25) and ",
                _kum_fmt_pct(pt26["self_creation_share"]; digits = 1),
                " (2025–26), yielding just ",
                _kum_fmt_num(pt25["self_creation_ppp"]; digits = 2),
                " and ",
                _kum_fmt_num(pt26["self_creation_ppp"]; digits = 2),
                " PPP. Average touch time stretched to ",
                _kum_fmt_num(s25["sec_per_touch"]; digits = 2),
                " seconds while pull-up FGA share hit ",
                _kum_fmt_pct(sd25["pu_share_fga"]; digits = 1),
                " on ",
                _kum_fmt_pct(sd25["pu_efg_pct"]; digits = 1),
                " eFG%. In Minnesota, touch time dropped to ",
                _kum_fmt_num(s27["sec_per_touch"]; digits = 2),
                " seconds (",
                _kum_fmt_num(s27["drib_per_touch"]; digits = 2),
                " dribbles/touch), self-creation was halved to ",
                _kum_fmt_pct(pt27["self_creation_share"]; digits = 1),
                ", assisted FGM share jumped from ",
                _kum_fmt_pct(_kum_find_by(sd, "season", 2026)["pct_ast_fgm"]; digits = 1),
                "–",
                _kum_fmt_pct(sd25["pct_ast_fgm"]; digits = 1),
                " to ",
                _kum_fmt_pct(sd27["pct_ast_fgm"]; digits = 1),
                ", and catch-and-shoot threes rose to ",
                _kum_fmt_pct(sd27["cs_share_3pa"]; digits = 1),
                " of his 3PA at ",
                _kum_fmt_pct(sd27["cs_fg3_pct"]; digits = 1),
                " (",
                _kum_fmt_pct(sd27["cs_efg_pct"]; digits = 1),
                " eFG%), while pull-up share fell to ",
                _kum_fmt_pct(sd27["pu_share_fga"]; digits = 1),
                ".",
            ),
        ),
        data_table(
            ["2026–27 MIN Play-Type", "Poss", "Share", "PPP", "League Pct", "eFG%", "TOV%"],
            pt27_rows;
            caption = "Table 3: 2026–27 Minnesota Synergy play-type breakdown. Spot-up and cutting efficiency thrive while isolation/post-up remain weak.",
        ),
        DOM.p(
            string(
                "NBA×AWS Shot Quality and Gravity data (Figure 2B) sharpen this diagnosis. Minnesota generates elite look quality for Kuminga: overall Expected Shot Quality ranks at the ",
                _kum_fmt_num(100.0 * sq27["sq_pct_rank"]; digits = 1),
                "th percentile (",
                _kum_fmt_pct(sq27["avg_shot_quality"]; digits = 1),
                "), with ",
                _kum_fmt_pct(sq27["avg_shot_quality_3pt"]; digits = 1),
                " Expected 3PT SQ matching his actual ",
                _kum_fmt_pct(sq27["fg3_pct"]; digits = 1),
                " (",
                _kum_fmt_pp(100.0 * sq27["fg3_pct_above_expected"]; digits = 1, signed = true),
                "). Yet his 2-point FG% (",
                _kum_fmt_pct(sq27["fg2_pct"]; digits = 1),
                ") lags his ",
                _kum_fmt_pct(sq27["avg_shot_quality_2pt"]; digits = 1),
                " Expected 2PT SQ by ",
                _kum_fmt_pp(100.0 * sq27["fg2_pct_above_expected"]; digits = 1),
                ". Meanwhile, his AWS Gravity (",
                _kum_fmt_num(gr27["gravity_score"]; digits = 2, signed = true),
                ", ",
                _kum_fmt_num(100.0 * gr27["gravity_pct_rank"]; digits = 1),
                "th percentile) splits cleanly between positive Off-Ball Perimeter Gravity (",
                _kum_fmt_num(gr27["off_ball_perimeter"]; digits = 2, signed = true),
                ", ",
                _kum_fmt_num(100.0 * gr27["off_perim_pct_rank"]; digits = 1),
                "th pct) and deeply negative On-Ball Perimeter (",
                _kum_fmt_num(gr27["on_ball_perimeter"]; digits = 2, signed = true),
                ", ",
                _kum_fmt_num(100.0 * gr27["on_perim_pct_rank"]; digits = 1),
                "th pct) and On-Ball Interior (",
                _kum_fmt_num(gr27["on_ball_interior"]; digits = 2, signed = true),
                ") Gravity, which helps explain why Minnesota uses him as an off-ball finisher rather than an on-ball engine.",
            ),
        ),
        figure_block(
            joinpath(fig_dir, figs["fig2"]);
            number = "Figure 2",
            title = "Play-Type Mix Evolution (2021–27) & 2026–27 AWS Shot Quality / Gravity Profile",
            caption = "Panel A tracks the drop in self-creation and rebound in off-ball/finishing share; Panel B contrasts actual vs. expected 3PT and 2PT accuracy alongside Kuminga's off-ball positive / on-ball negative gravity split.",
        ),
    ]

    peer_rows = [
        [
            r["player_name"],
            string(r["gp"]),
            _kum_fmt_num(r["mpg"]; digits = 1),
            _kum_fmt_num(r["ppg"]; digits = 1),
            _kum_fmt_pct(r["usg_pct"]; digits = 1),
            _kum_fmt_pct(r["ts_pct"]; digits = 1),
            _kum_fmt_num(r["off_rating"]; digits = 1),
            _kum_fmt_num(r["def_rating"]; digits = 1),
            _kum_fmt_num(r["net_rating"]; digits = 1, signed = true),
            _kum_fmt_pct(r["pie"]; digits = 1),
            _kum_fmt_num(r["plus_minus"]; digits = 0, signed = true),
        ] for r in first(eco["min_peers"], min(10, length(eco["min_peers"])))
    ]

    duo_picks = filter(r -> r["season"] >= 2026, eco["kuminga_duos"])
    sort!(duo_picks, by = r -> (r["team_abbreviation"], -r["poss"]))
    duo_rows = [
        [
            string(r["season"] - 1, "–", lpad(mod(r["season"], 100), 2, '0')),
            r["team_abbreviation"],
            r["partner_name"],
            _kum_fmt_int(r["poss"]),
            _kum_fmt_num(r["off_rating"]; digits = 1),
            _kum_fmt_num(r["def_rating"]; digits = 1),
            _kum_fmt_num(r["net_rating"]; digits = 1, signed = true),
            _kum_fmt_num(r["partner_net"]; digits = 1, signed = true),
            _kum_fmt_num(r["partner_adj_residual"]; digits = 1, signed = true),
        ] for r in first(duo_picks, min(14, length(duo_picks)))
    ]

    oax_rows = [
        [
            r["component"],
            _kum_fmt_num(r["value"]; digits = 2, signed = true),
            isnothing(r["share_of_jump"]) ? "—" : _kum_fmt_pct(r["share_of_jump"]; digits = 1),
        ] for r in oax
    ]

    min_th = _kum_find_by2(eco["team_history"], "season", 2027, "team_abbreviation", "MIN")
    gsw_th = _kum_find_by2(eco["team_history"], "season", 2026, "team_abbreviation", "GSW")

    sec3 = [
        DOM.h2("3. Empirical Decomposition: Team Ecosystem Dividend vs. Tactical Adaptation"),
        DOM.p(
            "To avoid confusing team winning with individual transformation, we isolate ecosystem effects across four layers: (1) Minnesota vs. Golden State team baselines, (2) partner-adjusted 2-man lineup residuals, (3) a game-level Oaxaca–Blinder decomposition across 294 regular-season games, and (4) a 6-year Mixed-Effects role model and 506-player team-changer benchmark.",
        ),
        DOM.h3("3.1 Team Baselines & Timberwolves Rotation Context"),
        DOM.p(
            string(
                "In 2025–26, Golden State finished 37–45 with a ",
                _kum_fmt_num(gsw_th["net_rating"]; digits = 1),
                " Net Rating (",
                _kum_fmt_num(gsw_th["def_rating"]; digits = 1),
                " DRtg, ",
                _kum_fmt_pct(gsw_th["ast_pct"]; digits = 1),
                " AST%). Through ",
                string(min_th["gp"]),
                " games in 2026–27, Minnesota is ",
                string(min_th["w"]),
                "–",
                string(min_th["l"]),
                " with a ",
                _kum_fmt_num(min_th["def_rating"]; digits = 1),
                " DRtg and ",
                _kum_fmt_num(min_th["net_rating"]; digits = 1, signed = true),
                " Net Rating. Inside Minnesota's rotation (Table 4), Kuminga's ",
                _kum_fmt_num(s27["net_rating"]; digits = 1, signed = true),
                " Net Rating sits right alongside Gobert, McDaniels, Dosunmu, and Ball, while his TS% (",
                _kum_fmt_pct(s27["ts_pct"]; digits = 1),
                ") and PIE (",
                _kum_fmt_pct(s27["pie"]; digits = 1),
                ") rank near the bottom of the starting core.",
            ),
        ),
        data_table(
            ["MIN Player", "GP", "MPG", "PPG", "USG%", "TS%", "ORtg", "DRtg", "NetRtg", "PIE", "Cum. +/-"],
            peer_rows;
            caption = "Table 4: 2026–27 Minnesota Timberwolves top rotation peers sorted by total minutes.",
        ),
        DOM.h3("3.2 Partner-Adjusted 2-Man Lineup Audit"),
        DOM.p(
            string(
                "Fitting a league-wide 2-man Net Rating model across ",
                _kum_fmt_int(eco["n_league_duos"]),
                " pairings in 2025–27 (",
                tex("R^2 = " * _kum_fmt_num(eco["duo_model_r2"]; digits = 3)),
                ") predicts pairing Net Rating from each partner's season Net Rating and team baseline. In 2025–26 GSW (Table 5), Kuminga's duos with Curry (-2.2, residual -8.6), Podziemski (-4.8, residual -8.7), and Hield (-11.2, residual -10.9) bled points defensively; only Jimmy Butler (+9.6) meshed cleanly. In 2026–27 MIN, his raw pairings with Edwards (+21.0), Ball (+15.1), McDaniels (+10.4), Dosunmu (+10.3), and Gobert (+10.2) look dominant, but once partner quality and team baseline are controlled, residuals cluster tightly between -1.7 and +1.0.",
            ),
        ),
        data_table(
            ["Season", "Team", "Partner", "Poss", "ORtg", "DRtg", "Duo Net", "Partner Net", "Partner-Adj. Residual"],
            duo_rows;
            caption = "Table 5: Kuminga 2-man pairings (>= 100 possessions) and partner-adjusted Net Rating residuals.",
        ),
        DOM.h3("3.3 Game-Level Oaxaca–Blinder Decomposition & League LMM"),
        DOM.p(
            string(
                "Across all ",
                _kum_fmt_int(ds["n_kuminga_reg_games"]),
                " Kuminga regular-season games joined to team box scores (",
                tex("R^2 = " * _kum_fmt_num(mods["game_decomp_r2_pm"]; digits = 3)),
                "), per-game Plus-Minus responds strongly to scoring efficiency (",
                _kum_fmt_num(gm_ts_b["estimate"]; digits = 2, signed = true),
                " per +1 pp TS%, ",
                tex("p = " * _kum_fmt_pval(gm_ts_b["p_value"])),
                ") and turnover control (",
                _kum_fmt_num(gm_tov_b["estimate"]; digits = 2),
                " per TOV/36, ",
                tex("p = " * _kum_fmt_pval(gm_tov_b["p_value"])),
                "), while retaining a large Minnesota stint fit residual (",
                _kum_fmt_num(gm_min_b["estimate"]; digits = 2, signed = true),
                " pts/game, ",
                tex("p = " * _kum_fmt_pval(gm_min_b["p_value"])),
                "). Simultaneously, our 6-year Mixed-Effects model (",
                _kum_fmt_int(ds["n_lmm_players"]),
                " players, ",
                _kum_fmt_int(ds["n_lmm_obs"]),
                " player-seasons) shows wings gain ",
                _kum_fmt_num(-lmm_sec_w["estimate"]; digits = 2),
                " pp TS% per 1-second reduction in touch duration (",
                tex("p = " * _kum_fmt_pval(lmm_sec_w["p_value"])),
                "), while team-relative Net Rating is driven by TS% (",
                _kum_fmt_num(lmm_rel_ts["estimate"]; digits = 2, signed = true),
                " per +1 pp) and turnover avoidance (",
                _kum_fmt_num(lmm_rel_tov["estimate"]; digits = 2),
                " per +1 pp). Compressing touch time to ",
                _kum_fmt_num(s27["sec_per_touch"]; digits = 2),
                " s inside Minnesota's Gobert–McDaniels defensive shell unlocks ",
                _kum_fmt_num(oax_fit["value"]; digits = 2, signed = true),
                " pts/game of structural lineup fit (Table 6, Figure 3).",
            ),
        ),
        data_table(
            ["Oaxaca–Blinder Component", "Contribution (pts / game)", "Share of Jump"],
            oax_rows;
            caption = "Table 6: Oaxaca–Blinder decomposition of Kuminga's +9.10 pts/game Plus-Minus jump from 2025–26 GSW (-1.45) to 2026–27 MIN (+7.65).",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig3"]);
            number = "Figure 3",
            title = "2-Man Pairing Net Ratings & Oaxaca Game-Level Plus-Minus Decomposition",
            caption = "Panel A contrasts Kuminga's 2-man pairings across GSW, ATL, and MIN; Panel B decomposes the +9.10 pts/game leap into teammate off-court margin, role compression (+0.61), game TS% (+0.38), and Minnesota tactical fit (+7.85).",
        ),
        DOM.h3("3.4 League-Wide Team-Changers Benchmark (n = 506)"),
        DOM.p(
            string(
                "Across ",
                _kum_fmt_int(ds["n_team_changers"]),
                " rotation team-changes between 2022 and 2027 (Figure 4), raw Net Rating shifts correlate strongly with the old-to-new team baseline gap (",
                tex("r = " * _kum_fmt_num(mods["changers_corr_team_net"]; digits = 3)),
                "). Kuminga's GSW→MIN raw jump (",
                _kum_fmt_num(chg["delta_net"]; digits = 1, signed = true),
                ", ",
                _kum_fmt_num(100.0 * chg["pct_rank_delta_net"]; digits = 1),
                "th percentile) sits near the top of the entire league, but ",
                _kum_fmt_num(chg["delta_team_net"]; digits = 1),
                " points come from Minnesota's superior team baseline. Removing that team effect still leaves a ",
                _kum_fmt_num(chg["delta_rel_net"]; digits = 1, signed = true),
                " relative improvement (",
                _kum_fmt_num(100.0 * chg["pct_rank_delta_rel_net"]; digits = 1),
                "th percentile): roughly two-thirds ecosystem tide, one-third genuine role-fit lift.",
            ),
        ),
        figure_block(
            joinpath(fig_dir, figs["fig4"]);
            number = "Figure 4",
            title = "League Team-Changers Benchmark: Usage Drop vs. Raw & Team-Adjusted NetRtg",
            caption = "Panel A shows Kuminga's rare -10.1 pp usage drop paired with a +13.6 NetRtg surge; Panel B plots raw vs. team-adjusted relative NetRtg changes relative to the zero team-effect diagonal.",
        ),
    ]

    cv_rows = [
        [
            _kum_en_model(r["model"]),
            _kum_fmt_int(r["n_players"]),
            _kum_fmt_num(r["r2_log_cv"]; digits = 3),
            _kum_fmt_num(r["r2_dollar_cv"]; digits = 3),
            _kum_fmt_usd_m(r["mae_m_cv"]; digits = 2),
            _kum_fmt_usd_m(r["rmse_m_cv"]; digits = 2),
        ] for r in val["cv_summary"]
    ]

    ladder_rows = [
        [
            _kum_en_scenario(r["scenario"]),
            _kum_en_model(r["method"]),
            _kum_fmt_usd_m(r["fair_salary_m"]; digits = 2),
            _kum_fmt_pct(r["cap_pct"]; digits = 1),
            string(_kum_fmt_usd_m(r["ci80_low_m"]; digits = 1), " – ", _kum_fmt_usd_m(r["ci80_high_m"]; digits = 1)),
            _kum_fmt_usd_m(r["surplus_m"]; digits = 2, signed = true),
        ] for r in ladder
    ]

    comp_rows = [
        [
            r["player_name"],
            r["team_abbreviation"],
            string(r["age"]),
            _kum_fmt_num(r["mpg"]; digits = 1),
            _kum_fmt_num(r["ppg"]; digits = 1),
            _kum_fmt_pct(r["usg_pct"]; digits = 1),
            _kum_fmt_pct(r["ts_pct"]; digits = 1),
            _kum_fmt_pct(r["fg3_pct"]; digits = 1),
            _kum_fmt_num(r["net_rating"]; digits = 1, signed = true),
            _kum_fmt_usd_m(r["salary_m"]; digits = 2),
        ] for r in val["comparables"]
    ]

    min_sal_rows = [
        [
            r["player_name"],
            string(r["age"]),
            _kum_fmt_num(r["mpg"]; digits = 1),
            _kum_fmt_pct(r["usg_pct"]; digits = 1),
            _kum_fmt_pct(r["ts_pct"]; digits = 1),
            _kum_fmt_num(r["net_rating"]; digits = 1, signed = true),
            _kum_fmt_usd_m(r["actual_salary_m"]; digits = 2),
            _kum_fmt_usd_m(r["pred_salary_m"]; digits = 2),
            _kum_fmt_usd_m(r["surplus_m"]; digits = 2, signed = true),
        ] for r in val["min_salary_peers"]
    ]

    sec4 = [
        DOM.h2("4. Fair Market Salary Modeling: What Is Kuminga Worth Under NBA Economics?"),
        DOM.p(
            string(
                "A common pitfall in estimating NBA fair market value is pooling young rotation players on cost-controlled rookie-scale deals with free-market veterans, which biases predicted salaries downward. To price Kuminga without rookie-scale distortion, we parsed all ",
                _kum_fmt_int(ds["n_contracts"]),
                " active 2026–27 NBA contracts from Basketball-Reference (under the \$164,961,000 official cap), excluded 2023–2026 first-round rookie-scale deals, and fit standardized Ridge regressions on log(Cap%) across free-market veterans (",
                _kum_fmt_int(cv26["n_players"]),
                " in 2025–26; ",
                _kum_fmt_int(cv27["n_players"]),
                " in 2026–27):",
            ),
        ),
        tex_block(
            "\\widehat{\\text{Salary}}_i = \\text{Cap}_{2027} \\cdot \\hat{\\phi}_{\\text{Duan}} \\cdot \\exp\\!\\left(\\hat{\\beta}_0 + \\sum_k \\hat{\\beta}_k Z_{ik}\\right), \\qquad \\hat{\\phi}_{\\text{Duan}} = \\frac{1}{n}\\sum_{i=1}^n \\exp(\\hat{\\varepsilon}_i)",
        ),
        DOM.p(
            string(
                "Each term in the formula represents: ",
                tex("\\widehat{\\text{Salary}}_i"),
                ", the predicted annual salary (in USD) for player ",
                tex("i"),
                "; ",
                tex("\\text{Cap}_{2027}"),
                ", the official 2026–27 NBA salary cap (\$164,961,000), multiplied back because the model fits log cap share; ",
                tex("Z_{ik}"),
                ", player ",
                tex("i"),
                "'s standardized ",
                tex("k"),
                "-th statistical feature (minutes per game, linear and quadratic age, usage rate, True Shooting, Net Rating, and height, each scaled to mean 0 and SD 1); ",
                tex("\\hat{\\beta}_0"),
                " and ",
                tex("\\hat{\\beta}_k"),
                ", the Ridge regression intercept and standardized feature weights; ",
                tex("\\hat{\\varepsilon}_i"),
                " and ",
                tex("n"),
                ", the log-scale training residual (actual log cap share minus linear prediction) for veteran ",
                tex("i"),
                " and the veteran sample size; and ",
                tex("\\hat{\\phi}_{\\text{Duan}}"),
                ", the Duan smearing correction factor that removes downward retransformation bias when exponentiating back from log scale via ",
                tex("\\exp(\\cdot)"),
                " to dollars.",
            ),
        ),
        DOM.p(
            "In 5-fold cross-validation (Table 7), on-court production, age, and height explain 61%–64% of veteran salary variance, led by minutes per game (+0.56 standardized weight), the age-peak curve (+0.31 linear, -0.26 quadratic), usage (+0.17), Net Rating (+0.15), and height (+0.15) (Figure 5).",
        ),
        data_table(
            ["Pricing Model", "Veteran N", "5-Fold CV log-R²", "5-Fold CV Dollar R²", "5-Fold CV MAE", "5-Fold CV RMSE"],
            cv_rows;
            caption = "Table 7: 5-fold cross-validation performance for 2026–27 NBA veteran salary models.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig5"]);
            number = "Figure 5",
            title = "2026–27 Veteran Actual Salary vs. Model Fair Value & Pricing Drivers",
            caption = "Panel A compares actual 2026–27 pay against live-production predictions across 223 veterans (Kuminga sits well below parity at \$6.06M vs. \$16.3M); Panel B ranks standardized Ridge weights.",
        ),
        DOM.h3("4.1 Valuation Ladder & Contract Post-Mortem (\$30M Ask, \$24.3M Option, \$6.06M Bargain)"),
        DOM.p(
            "Evaluating Kuminga's career profiles alongside 12 nearest-neighbor 2026–27 veteran wings (Figure 6) produces the valuation ladder in Table 8:",
        ),
        data_table(
            ["Scenario", "Method", "Fair Salary", "Cap %", "80% Interval / IQR", "Surplus vs. \$6.06M"],
            ladder_rows;
            caption = "Table 8: Kuminga's fair market salary ladder across career profiles and counterfactuals (2026–27 \$164.96M cap).",
        ),
        DOM.p(
            string(
                "These estimates provide a grounded statistical reference for the contract decisions of the past two years. First, neither his 2024–25 GSW profile (",
                _kum_fmt_usd_m(val_25["fair_salary_m"]; digits = 2),
                ") nor his pre-FA 2025–26 combined output (",
                _kum_fmt_usd_m(val_26pre["fair_salary_m"]; digits = 2),
                ") supported a \$24.3M team option or \$30M+ extension (while his 2023–24 breakout priced at ",
                _kum_fmt_usd_m(val_24["fair_salary_m"]; digits = 2),
                " due to the age-21 curve). Second, as a 31.9-MPG starter in Minnesota, his production prices at ",
                _kum_fmt_usd_m(val_27_m26["fair_salary_m"]; digits = 2),
                " (2025–26 market benchmark), ",
                _kum_fmt_usd_m(val_27_m27["fair_salary_m"]; digits = 2),
                " (2026–27 live benchmark), and ",
                _kum_fmt_usd_m(val_27_comp["fair_salary_m"]; digits = 2),
                " among 12 nearest-neighbor wings (IQR ",
                _kum_fmt_usd_m(csum["q25_salary_m"]; digits = 2),
                "–",
                _kum_fmt_usd_m(csum["q75_salary_m"]; digits = 2),
                "). Taking the equal-weighted arithmetic mean of these three estimates (summing them and dividing by 3) yields a composite fair valuation of ",
                _kum_fmt_usd_m(val_27_cons["fair_salary_m"]; digits = 2),
                " (",
                _kum_fmt_pct(val_27_cons["cap_pct"]; digits = 1),
                " of cap). That places him right alongside Timberwolves teammate Ayo Dosunmu (\$19.31M) and Portland's Toumani Camara (\$18.08M). If his 2PT finishing reverts from 47.9% to 59.4% expected shot quality (+1.83 PTS/36, +2.5 NetRtg), his ceiling reaches ",
                _kum_fmt_usd_m(val_ceil_cons["fair_salary_m"]; digits = 2),
                " (",
                _kum_fmt_usd_m(val_ceil_m26["fair_salary_m"]; digits = 2),
                " / ",
                _kum_fmt_usd_m(val_ceil_m27["fair_salary_m"]; digits = 2),
                ").",
            ),
        ),
        data_table(
            ["Comparable Player", "Team", "Age", "MPG", "PPG", "USG%", "TS%", "3P%", "NetRtg", "2026–27 Salary"],
            comp_rows;
            caption = "Table 9: 12 closest 2026–27 non-rookie-scale veteran wing/forward comparables (median salary \$18.70M).",
        ),
        DOM.p(
            "Inside Minnesota's own payroll (Table 10), Kuminga delivers the largest surplus value among rotation starters (+10.22M live surplus), making his \$6.37M 2027–28 player option a likely opt-out next summer in pursuit of a \$16M–\$22M multi-year deal.",
        ),
        data_table(
            ["MIN Veteran", "Age", "MPG", "USG%", "TS%", "NetRtg", "Actual Salary", "Live Model Fair Value", "Annual Surplus"],
            min_sal_rows;
            caption = "Table 10: 2026–27 Minnesota veteran rotation salary efficiency audit.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig6"]);
            number = "Figure 6",
            title = "Kuminga Valuation Ladder & 12 Nearest-Neighbor Veteran Wing Comparables",
            caption = "Panel A plots fair value estimates and 80% intervals against his \$6.06M salary, declined \$24.3M option, and \$30.0M ask; Panel B shows the 12 closest veteran wing salaries and IQR band (\$13.9M–\$22.1M).",
        ),
    ]

    sec5 = [
        DOM.h2("5. Scope, Sample Boundaries & Playoff Stress-Test Caveat"),
        DOM.p("Three methodological boundaries should temper any premature victory lap:"),
        DOM.p(
            string(
                "1. 24-game sample variance: The 2026–27 Minnesota sample covers ",
                string(s27["gp"]),
                " regular-season games (",
                _kum_fmt_num(s27["total_min"]; digits = 0),
                " minutes). Shooting 37.5% on 96 threes carries roughly ±5 pp binomial noise, though his 1.99-second touch compression and off-ball diet shift are structural coaching changes.",
            ),
        ),
        DOM.p(
            string(
                "2. The 2026 Playoff warning: In Atlanta's 6-game 2026 playoff series (Table 1), tighter postseason help defense dropped Kuminga's 3P% to ",
                _kum_fmt_pct(s26p["fg3_pct"]; digits = 1),
                ", worsened his DRtg to ",
                _kum_fmt_num(s26p["def_rating"]; digits = 1),
                ", and produced a ",
                _kum_fmt_num(s26p["net_rating"]; digits = 1),
                " Net Rating. Holding 36%+ corner shooting against playoff rim-packing schemes will separate a \$16M role starter from a \$22M core wing.",
            ),
        ),
        DOM.p(
            "3. Reproducibility: All tracking, Synergy, AWS Gravity/Shot Quality, lineup, and contract datasets are fetched and analyzed reproducibly by the repository's Julia pipeline.",
        ),
    ]

    return [hero, kpis, exec_summary, sec1..., sec2..., sec3..., sec4..., sec5...]
end
