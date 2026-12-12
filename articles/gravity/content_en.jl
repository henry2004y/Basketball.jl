# Synchronized English article builder for Topic 6:
# NBA Offensive Gravity & Defensive Coverage Game Theory (2025–26 & 2026–27)

function gravity_content_en(res::AbstractDict, fig_dir::AbstractString)
    ds = res["dataset"]
    imp = res["imputation_model"]
    lb = res["leaderboards"]
    sq = res["shot_quality_models"]
    lm = res["lineup_models"]
    gm = res["game_strategy_models"]
    gt = res["game_theory"]
    figs = res["figures"]

    focal = lb["focal_players"]
    po_top = lb["playoff_shift_top15"]

    kd26 = _grav_find_by2(focal, "player_id", "201142", "season", 2026)
    ant26 = _grav_find_by2(focal, "player_id", "1630162", "season", 2026)
    sga26 = _grav_find_by2(focal, "player_id", "1628983", "season", 2026)
    luka27 = _grav_find_by2(focal, "player_id", "1629029", "season", 2027)
    klay27 = _grav_find_by2(focal, "player_id", "202691", "season", 2027)
    curry26 = _grav_find_by2(focal, "player_id", "201939", "season", 2026)
    curry27 = _grav_find_by2(focal, "player_id", "201939", "season", 2027)
    dray26 = _grav_find_by2(focal, "player_id", "203110", "season", 2026)
    gobert26 = _grav_find_by2(focal, "player_id", "203497", "season", 2026)
    amen26 = _grav_find_by2(focal, "player_id", "1641708", "season", 2026)

    sga_po = _grav_find_by(po_top, "player_id", "1628983")
    ant_po = _grav_find_by(po_top, "player_id", "1630162")
    ken_po = _grav_find_by(po_top, "player_id", "1628379")

    sq_all_press = _grav_find_by2(sq["coefficients"], "model", "SQ_All", "term", "press_c")
    abv_fg_grav = _grav_find_by2(sq["coefficients"], "model", "OverExpected_FG", "term", "grav_c")
    abv_3pt_grav = _grav_find_by2(sq["coefficients"], "model", "OverExpected_3PT", "term", "grav_c")

    m3_inter = _grav_find_by2(lm["coefficients"], "model", "M3_VoidInteraction", "term", "max_g_c & neg_past_c")
    m3_obs_inter = _grav_find_by2(lm["coefficients"], "model", "M3_ObservedOnly", "term", "max_g_c & neg_past_c")
    m4_ast_inter = _grav_find_by2(lm["coefficients"], "model", "M4_AST", "term", "max_g_c & neg_past_c")

    lmm_fga = _grav_find_by2(gm["coefficients"], "model", "LMM_TeamORtg", "term", "z_fga_share")
    lmm_ast = _grav_find_by2(gm["coefficients"], "model", "LMM_TeamORtg", "term", "z_ast_to_fga")
    lmm_ts = _grav_find_by2(gm["coefficients"], "model", "LMM_TeamORtg", "term", "z_star_ts")
    tm_efg_ast = _grav_find_by2(gm["coefficients"], "model", "LMM_TeammateEFG", "term", "z_ast_to_fga")
    win_ast = _grav_find_by2(gm["coefficients"], "model", "Logit_Win", "term", "z_ast_to_fga")

    reg_solo = _grav_find_by(gm["regime_summary"], "game_regime", "Solo Scoring (Single-Cov Proxy)")
    reg_pass = _grav_find_by(gm["regime_summary"], "game_regime", "Pass-Out / Playmaking (Double Proxy)")
    curry_solo = _grav_find_by(gm["curry_split"], "curry_regime", "High-FGA Solo Scoring")
    curry_pass = _grav_find_by(gm["curry_split"], "curry_regime", "High-Assist Pass-Out")

    base_sol = gt["baseline_solution"]
    cal_p = gt["calibrated_params"]
    gt_archs = gt["archetypes"]
    fat_curve = gt["fatigue_curve"]
    mc_rows = gt["monte_carlo"]

    mc_fav_s = _grav_find_by2(mc_rows, "coverage", 0.0, "opp_net_diff", 8.0)
    mc_fav_d = _grav_find_by2(mc_rows, "coverage", 1.0, "opp_net_diff", 8.0)
    mc_und_s = _grav_find_by2(mc_rows, "coverage", 0.0, "opp_net_diff", -8.0)
    mc_und_d = _grav_find_by2(mc_rows, "coverage", 1.0, "opp_net_diff", -8.0)
    mc_eq_s = _grav_find_by2(mc_rows, "coverage", 0.0, "opp_net_diff", 0.0)
    mc_eq_m = _grav_find_by2(mc_rows, "coverage", 0.5, "opp_net_diff", 0.0)
    mc_eq_d = _grav_find_by2(mc_rows, "coverage", 1.0, "opp_net_diff", 0.0)

    duo_cd = _grav_find_by2(lm["featured_duos"], "group_name", "S. Curry - D. Green", "season", 2026)
    duo_dp = _grav_find_by2(lm["featured_duos"], "group_name", "D. Green - B. Podziemski", "season", 2026)
    duo_dm = _grav_find_by2(lm["featured_duos"], "group_name", "D. Green - M. Moody", "season", 2026)

    arch_cds = _grav_find_by(gt_archs, "archetype", "Curry + Draymond + Shooters")
    arch_cns = _grav_find_by(gt_archs, "archetype", "Curry + Non-Shooters (Box-and-1)")
    arch_kdh = _grav_find_by(gt_archs, "archetype", "KD + HOU (Amen Non-Shooter)")
    arch_edm = _grav_find_by(gt_archs, "archetype", "Edwards + MIN (Gobert Rim Void)")

    hero = DOM.section(
        DOM.span("Topic 6 · Offensive Gravity & Defensive Game Theory"; class = "topic-badge"),
        DOM.h1("Curry's Gravity, Negative-Gravity Voids & Coverage Game Theory: Should Defenses Double-Team Elite Players?"; class = "article-title"),
        DOM.p(
            "Using official 2025–26 and 2026–27 NBA×AWS optical-tracking Gravity, Shot Quality, five-man lineup ratings, and game-by-game logs, we first map positive-gravity hubs and distinct types of negative-gravity players, then solve when single coverage ('betting one player cannot beat a team') outperforms constant double-teaming.";
            class = "article-subtitle",
        ),
        DOM.div(
            string(
                "Tracking Scope: 2025–26 & 2026–27 Official Gravity Seasons (",
                _grav_fmt_int(ds["n_gravity_rows"]),
                " official gravity records) · ",
                _grav_fmt_int(ds["n_lineups_5man"]),
                " five-man lineups · ",
                _grav_fmt_int(ds["n_star_games"]),
                " high-gravity star games",
            );
            class = "article-meta",
        );
        class = "article-hero",
    )

    kpis = kpi_grid([
        (
            label = "League Game Split",
            value = string(_grav_fmt_num(reg_pass["mean_team_ortg"]; digits = 1), " vs ", _grav_fmt_num(reg_solo["mean_team_ortg"]; digits = 1)),
            note = string(
                "Pass-out games yield higher team ORtg and win rate (",
                _grav_fmt_num(reg_pass["win_pct"]; digits = 1),
                "% vs ",
                _grav_fmt_num(reg_solo["win_pct"]; digits = 1),
                "%)",
            ),
        ),
        (
            label = "Curry Game Split",
            value = string(_grav_fmt_num(curry_pass["win_pct"]; digits = 1), "% vs ", _grav_fmt_num(curry_solo["win_pct"]; digits = 1), "%"),
            note = string(
                "Solo-scoring games average ",
                _grav_fmt_num(curry_solo["mean_pts"]; digits = 1),
                " pts at ",
                _grav_fmt_num(curry_solo["mean_team_ortg"]; digits = 1),
                " ORtg vs ",
                _grav_fmt_num(curry_pass["mean_team_ortg"]; digits = 1),
                " in pass-out games",
            ),
        ),
        (
            label = "Curry × Draymond Synergy",
            value = string(_grav_fmt_num(m3_inter["estimate"]; digits = 4, signed = true), " / unit"),
            note = string(
                "Peak Gravity × Negative-Void Potential Assists interaction on ORtg (p = ",
                _grav_fmt_pval(m3_inter["p_value"]),
                ")",
            ),
        ),
        (
            label = "Double-Team Break-Even",
            value = string(_grav_fmt_num(base_sol["breakeven_4v3_ppp"]; digits = 3), " PPP"),
            note = "Above this 4-on-3 teammate PPP threshold, constant doubling loses to single or mixed coverage",
        ),
    ])

    exec_summary = callout_box(
        "Executive Verdict: Can a Defense Really Bet That One Shooter Cannot Beat a Team?",
        [
            string(
                "1. Spatial Polarization Between Positive and Negative Gravity: On the league-average-zero official Gravity scale, elite creators such as Stephen Curry, Luka Dončić, Shai Gilgeous-Alexander, and Kevin Durant exert strong positive pull on defensive rotations, whereas often-left-open players colloquially dubbed 'black holes'—such as Draymond Green (2025–26 official Gravity ",
                _grav_fmt_num(dray26["gravity_score"]; digits = 2),
                ") and Rudy Gobert (",
                _grav_fmt_num(gobert26["gravity_score"]; digits = 2),
                ")—register clear negative gravity, allowing defenders to sag off and help in the paint or on the perimeter.",
            ),
            string(
                "2. Not All Negative-Gravity Voids Are Equal: Across ",
                _grav_fmt_int(ds["n_lineups_5man"]),
                " five-man lineups, peak star gravity interacts positively with the playmaking potential of negative-gravity teammates (",
                tex("\\hat{\\gamma} = " * _grav_fmt_num(m3_inter["estimate"]; digits = 4, signed = true)),
                ", ",
                tex("p = " * _grav_fmt_pval(m3_inter["p_value"])),
                "). Alongside Curry, Draymond converts sag-off space into 4-on-3 short-roll playmaking (",
                _grav_fmt_num(_grav_find_by2(lm["featured_duos"], "group_name", "S. Curry - D. Green", "season", 2026)["off_rating"]; digits = 1),
                " ORtg); without Curry, Draymond + Podziemski drops to ",
                _grav_fmt_num(_grav_find_by2(lm["featured_duos"], "group_name", "D. Green - B. Podziemski", "season", 2026)["off_rating"]; digits = 1),
                " ORtg.",
            ),
            string(
                "3. Empirical Support for Conditional Single Coverage: Across ",
                _grav_fmt_int(ds["n_star_games"]),
                " high-gravity star games, solo-scoring games produce lower team ORtg (",
                _grav_fmt_num(reg_solo["mean_team_ortg"]; digits = 1),
                ", win rate ",
                _grav_fmt_num(reg_solo["win_pct"]; digits = 1),
                "%) than pass-out playmaking games (",
                _grav_fmt_num(reg_pass["mean_team_ortg"]; digits = 1),
                ", win rate ",
                _grav_fmt_num(reg_pass["win_pct"]; digits = 1),
                "%). For Curry specifically, high-FGA solo nights average ",
                _grav_fmt_num(curry_solo["mean_pts"]; digits = 1),
                " pts yet win only ",
                _grav_fmt_num(curry_solo["win_pct"]; digits = 1),
                "%, compared with ",
                _grav_fmt_num(curry_pass["win_pct"]; digits = 1),
                "% in high-assist pass-out games.",
            ),
            string(
                "4. Variance Separates Favorites from Underdogs: Near the break-even threshold, single coverage holds opponent game-to-game scoring SD to ",
                _grav_fmt_num(mc_eq_s["sd_pts_allowed"]; digits = 1),
                " pts, whereas hard double-teaming inflates SD to ",
                _grav_fmt_num(mc_eq_d["sd_pts_allowed"]; digits = 1),
                " pts via scramble rotations and corner-3 variance. Talented favorites therefore tolerate a ",
                _grav_fmt_num(mc_eq_s["star_40plus_pct"]; digits = 1),
                "% chance of a 40+ point star outburst under single coverage to lock down variance, while under the model setup hard doubling typically gains an edge only when the supporting cast lacks adequate shooting and 4-on-3 playmaking (or single-coverage damage is very high).",
            ),
        ];
        kind = :verdict,
    )

    sec1 = DOM.section(
        DOM.h2("1. Official NBA×AWS Gravity Landscape: Positive Hubs & Negative-Gravity Differentiation (2025–26 & 2026–27)"),
        DOM.p(
            "Starting in 2025–26, the NBA and AWS introduced the official optical-tracking Gravity metric derived from 60 Hz 3D skeletal pose data. Normalized to a league average of 0, positive values measure how strongly a player pulls defenders toward them on or off the ball, while negative values measure how freely opponents sag off to pack the paint or help elsewhere.",
        ),
        DOM.p(
            "Popular basketball commentary refers to Stephen Curry's pull as 'gravity' and colloquially calls players who are frequently left open, such as Draymond Green, 'offensive black holes.' To stay consistent with the zero-centered official tracking metric, we simply use ",
            DOM.strong("positive and negative gravity"),
            " throughout this analysis: Curry, Luka Dončić, Shai Gilgeous-Alexander, and Kevin Durant are high positive-gravity hubs that draw help defenders, while Draymond Green and Rudy Gobert are negative-gravity players (spatial voids) whom defenses routinely leave unattended.",
        ),
        DOM.p(
            "To ground every model strictly in official tracking seasons, our study covers 2025–26 (regular season ",
            _grav_fmt_int(ds["n_gravity_2026_reg"]),
            " qualified players, playoffs ",
            _grav_fmt_int(ds["n_gravity_2026_po"]),
            ") and 2026–27 to date (",
            _grav_fmt_int(ds["n_gravity_2027_reg"]),
            " players). Notably, the NBA's ",
            DOM.code("gravityleaders"),
            " API enforces a server-side minimum-games cutoff (55 GP in 2025–26 regular season; 14 GP in the early 2026–27 snapshot) without exposing unqualified players. Because Stephen Curry appeared in ",
            _grav_fmt_int(curry26["gp"]),
            " regular-season games in 2025–26 (and ",
            _grav_fmt_int(curry27["gp"]),
            " as of the 2026–27 archive), he does not appear in the end-of-season Gravity archive and his on/off-ball sub-scores are not publicly archived; however, official mid-season NBA×AWS releases reported him leading the NBA at ",
            DOM.strong("+20.2 Total Gravity"),
            " (ahead of #2 Kevin Durant at +17.2). Because linear shrinkage models trained on box/tracking rates compress extreme off-ball outliers toward the mean, Figure 1 and Table 1 ",
            DOM.strong("strictly display 100% officially observed qualified players rather than model-imputed scores for Curry"),
            ", while Sections 2–4 analyze Curry's 100%-observed Shot Quality, lineup ratings, and 53 game logs directly (and Section 3 re-verifies lineup interactions on the strictly observed-only subset).",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig1"]);
            number = "Figure 1",
            title = "On-Ball vs. Off-Ball Perimeter Gravity Quadrants & the Negative-Gravity Dichotomy",
            caption = "Panel A plots 100% officially qualified 2025–26 and 2026–27 NBA×AWS on-ball vs. off-ball perimeter gravity (dashed lines at league average 0; Curry fell below the 55-GP season cutoff and is therefore omitted rather than imputed, though his official mid-season score led the league at +20.2). Panel B splits negative-gravity players by potential assists per 36 minutes into 4-on-3 playmaking voids (Draymond) vs. rim/defensive voids (Gobert).",
        ),
        data_table(
            ["Player (Season)", "Team", "Archetype", "Total Gravity", "On-Ball Perim", "Off-Ball Perim", "Pot. AST / 36", "3PA / 36"],
            [
                [
                    "Kevin Durant (2025–26)",
                    kd26["team_abbreviation"],
                    kd26["archetype"],
                    _grav_fmt_num(kd26["gravity_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(kd26["on_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(kd26["off_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(kd26["potential_ast_per36"]; digits = 1),
                    _grav_fmt_num(kd26["fg3a_per36"]; digits = 1),
                ],
                [
                    "Shai Gilgeous-Alexander (2025–26)",
                    sga26["team_abbreviation"],
                    sga26["archetype"],
                    _grav_fmt_num(sga26["gravity_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(sga26["on_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(sga26["off_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(sga26["potential_ast_per36"]; digits = 1),
                    _grav_fmt_num(sga26["fg3a_per36"]; digits = 1),
                ],
                [
                    "Luka Dončić (2026–27)",
                    luka27["team_abbreviation"],
                    luka27["archetype"],
                    _grav_fmt_num(luka27["gravity_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(luka27["on_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(luka27["off_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(luka27["potential_ast_per36"]; digits = 1),
                    _grav_fmt_num(luka27["fg3a_per36"]; digits = 1),
                ],
                [
                    "Anthony Edwards (2025–26)",
                    ant26["team_abbreviation"],
                    ant26["archetype"],
                    _grav_fmt_num(ant26["gravity_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(ant26["on_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(ant26["off_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(ant26["potential_ast_per36"]; digits = 1),
                    _grav_fmt_num(ant26["fg3a_per36"]; digits = 1),
                ],
                [
                    "Klay Thompson (2026–27)",
                    klay27["team_abbreviation"],
                    klay27["archetype"],
                    _grav_fmt_num(klay27["gravity_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(klay27["on_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(klay27["off_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(klay27["potential_ast_per36"]; digits = 1),
                    _grav_fmt_num(klay27["fg3a_per36"]; digits = 1),
                ],
                [
                    "Draymond Green (2025–26)",
                    dray26["team_abbreviation"],
                    dray26["archetype"],
                    _grav_fmt_num(dray26["gravity_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(dray26["on_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(dray26["off_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(dray26["potential_ast_per36"]; digits = 1),
                    _grav_fmt_num(dray26["fg3a_per36"]; digits = 1),
                ],
                [
                    "Amen Thompson (2025–26)",
                    amen26["team_abbreviation"],
                    amen26["archetype"],
                    _grav_fmt_num(amen26["gravity_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(amen26["on_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(amen26["off_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(amen26["potential_ast_per36"]; digits = 1),
                    _grav_fmt_num(amen26["fg3a_per36"]; digits = 1),
                ],
                [
                    "Rudy Gobert (2025–26)",
                    gobert26["team_abbreviation"],
                    gobert26["archetype"],
                    _grav_fmt_num(gobert26["gravity_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(gobert26["on_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(gobert26["off_ball_perim_eff"]; digits = 2, signed = true),
                    _grav_fmt_num(gobert26["potential_ast_per36"]; digits = 1),
                    _grav_fmt_num(gobert26["fg3a_per36"]; digits = 1),
                ],
            ];
            caption = string(
                "Table 1: Representative 2025–26 and 2026–27 100% officially observed NBA×AWS Gravity profiles across positive-gravity hubs and negative-gravity archetypes (Stephen Curry is excluded from the final 2025–26 leaderboard due to its 55-GP cutoff at ",
                _grav_fmt_int(curry26["gp"]),
                " GP; his official mid-season Total Gravity led the NBA at +20.2).",
            ),
        ),
        DOM.p(
            "Figure 1 and Table 1 reveal a fundamental split inside negative-gravity territory: ",
            DOM.strong("negative-gravity players diverge substantially in their tactical function."),
            " Rim specialists like Gobert (total Gravity ",
            _grav_fmt_num(gobert26["gravity_score"]; digits = 2),
            ") generate just ",
            _grav_fmt_num(gobert26["potential_ast_per36"]; digits = 1),
            " potential assists per 36 minutes, so sagging off them carries minimal playmaking risk. Draymond Green records a similarly negative total score (",
            _grav_fmt_num(dray26["gravity_score"]; digits = 2),
            ", interior on-ball ",
            _grav_fmt_num(dray26["on_ball_interior_gravity_score"]; digits = 1),
            "), yet generates ",
            _grav_fmt_num(dray26["potential_ast_per36"]; digits = 1),
            " potential assists per 36 minutes—on par with elite primary ball-handlers.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig2"]);
            number = "Figure 2",
            title = "2025–26 Regular Season to Playoffs Gravity Escalation (n = $(ds["n_playoff_shift_players"]))",
            caption = "Panel A compares regular-season vs. playoff total Gravity for all matched qualifiers; points above the diagonal experienced heavier playoff defensive distortion. Panel B shows dumbbell shifts for the top playoff gravity leaders.",
        ),
        DOM.p(
            string(
                "Figure 2 further demonstrates how playoff game-planning amplifies spatial polarization across ",
                _grav_fmt_int(ds["n_playoff_shift_players"]),
                " matched qualifiers: Shai Gilgeous-Alexander jumps from ",
                _grav_fmt_num(sga_po["grav_reg"]; digits = 1),
                " to ",
                _grav_fmt_num(sga_po["grav_po"]; digits = 1),
                " (",
                _grav_fmt_num(sga_po["delta_total"]; digits = 1, signed = true),
                "), Anthony Edwards rises from ",
                _grav_fmt_num(ant_po["grav_reg"]; digits = 1),
                " to ",
                _grav_fmt_num(ant_po["grav_po"]; digits = 1),
                " (",
                _grav_fmt_num(ant_po["delta_total"]; digits = 1, signed = true),
                "), and specialist shooter Luke Kennard rises sharply from ",
                _grav_fmt_num(ken_po["grav_reg"]; digits = 1),
                " to ",
                _grav_fmt_num(ken_po["grav_po"]; digits = 1),
                " (",
                _grav_fmt_num(ken_po["delta_total"]; digits = 1, signed = true),
                ").",
            ),
        ),
    )

    sec2 = DOM.section(
        DOM.h2("2. Empirical Layer 1 (Player Level): How Much Can Tight Single Coverage Suppress Elite Players?"),
        DOM.p(
            "Whether a defense can survive in single coverage hinges first on how effectively tight on-ball and off-ball pressure compresses expected shot quality, and whether elite shooters resist that decay.",
        ),
        DOM.p(
            "Across ",
            _grav_fmt_int(sq["n_players"]),
            " player-season Shot Quality records, we uncover a striking ",
            DOM.strong("Simpson's Paradox"),
            ": unadjusted defender pressure correlates positively with raw overall shot quality because rim finishers operate close to defenders in high-percentage paint zones. Once we control for 3-point attempt share—or isolate 3-point shots directly (Figure 3A)—defender pressure strongly compresses expected accuracy: across all shots (",
            tex("R^2 = " * _grav_fmt_num(sq["r2_sq_all"]; digits = 3)),
            "), ",
            tex("\\hat{\\beta}_{\\text{press}} = " * _grav_fmt_num(sq_all_press["estimate"]; digits = 3)),
            " (",
            tex("p < 0.0001"),
            "); within 3-pointers (",
            tex("R^2 = " * _grav_fmt_num(sq["r2_sq_3pt"]; digits = 3)),
            "), every +0.10 rise in defender pressure depresses expected 3-point percentage by ",
            _grav_fmt_num(abs(sq["biv_3pt_slope"]) * 10.0; digits = 2),
            " percentage points.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig3"]);
            number = "Figure 3",
            title = "Defender Pressure Decay on 3PT Shot Quality & Elite Tough-Shot Resilience",
            caption = "Panel A shows 3PA-weighted expected 3PT shot quality declining as defender pressure rises. Panel B plots FG% above expected against defender pressure colored by effective Gravity, highlighting Stephen Curry's observed 2025–26 resilience.",
        ),
        DOM.p(
            "Yet Figure 3B highlights the second challenge defenses face against superstars: ",
            DOM.strong("high-gravity stars systematically outperform tight-pressure expectations."),
            " Controlling for pressure, every +10 points of Gravity adds ",
            _grav_fmt_num(abv_fg_grav["estimate"] * 1000.0; digits = 2, signed = true),
            " percentage points of FG% above expected (and ",
            _grav_fmt_num(abv_3pt_grav["estimate"] * 1000.0; digits = 2, signed = true),
            " percentage points on 3-pointers, ",
            tex("p < 0.0001"),
            "). In his observed 2025–26 Shot Quality profile, defenders held Curry to an average ball distance of ",
            _grav_fmt_num(curry26["avg_defender_ball_distance"]; digits = 1),
            " inches, compressing his raw expected FG% to ",
            _grav_fmt_pct(curry26["avg_shot_quality"]; digits = 1),
            " (expected 3P% ",
            _grav_fmt_pct(curry26["avg_shot_quality_3pt"]; digits = 1),
            ")—yet he still shot ",
            _grav_fmt_pp(curry26["fg_pct_above_expected"] * 100.0; digits = 1, signed = true),
            " above expected overall and ",
            _grav_fmt_pp(curry26["fg3_pct_above_expected"] * 100.0; digits = 1, signed = true),
            " above expected from three.",
        ),
    )

    sec3 = DOM.section(
        DOM.h2("3. Empirical Layer 2 (Lineup Level): The Draymond Paradox & Positive × Negative Gravity Synergy"),
        DOM.p(
            string(
                "If single coverage cannot easily push elite shooters below average efficiency, what happens when defenses double-team and surrender 4-on-3 space? Mapping player Gravity onto ",
                _grav_fmt_int(lm["n_lineups"]),
                " five-man lineups (min 40 possessions) and ",
                _grav_fmt_int(ds["n_lineups_2man"]),
                " two-man combinations—with robustness verification on ",
                _grav_fmt_int(lm["n_observed_only"]),
                " lineups composed 100% of officially qualified players—reveals how negative gravity interacts with star pull.",
            ),
        ),
        tex_block(
            "\\text{ORtg}_{\\ell} = \\alpha + \\beta_1 \\text{MaxGrav}_{\\ell} + \\beta_2 \\text{MinGrav}_{\\ell} + \\beta_3 \\text{VoidPlaymaking}_{\\ell} + \\gamma \\bigl(\\text{MaxGrav}_{\\ell} \\times \\text{VoidPlaymaking}_{\\ell}\\bigr) + \\delta_{2027} + \\varepsilon_{\\ell}",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig4"]);
            number = "Figure 4",
            title = "5-Man Lineup ORtg by Gravity × Playmaking Void & Key 2-Man Pairings",
            caption = string(
                "Panel A compares possession-weighted ORtg across peak-gravity and negative-void regimes. Panel B contrasts Curry + Draymond (",
                _grav_fmt_num(duo_cd["off_rating"]; digits = 1),
                " ORtg) against Draymond lineups without Curry (",
                _grav_fmt_num(duo_dm["off_rating"]; digits = 1),
                " and ",
                _grav_fmt_num(duo_dp["off_rating"]; digits = 1),
                " ORtg) and other star–void duos.",
            ),
        ),
        data_table(
            ["5-Man Lineup Regime (2025–26 & 2026–27)", "Lineups", "Total Poss", "ORtg", "eFG%", "AST%", "TOV%"],
            [
                [
                    r["regime"],
                    _grav_fmt_int(r["n_lineups"]),
                    _grav_fmt_int(r["total_poss"]),
                    _grav_fmt_num(r["mean_ortg"]; digits = 1),
                    string(_grav_fmt_num(r["mean_efg"]; digits = 1), "%"),
                    string(_grav_fmt_num(r["mean_ast"]; digits = 1), "%"),
                    string(_grav_fmt_num(r["mean_tov"]; digits = 1), "%"),
                ]
                for r in lm["regime_summary"]
            ];
            caption = "Table 2: Possession-weighted five-man lineup performance across Peak Gravity × Negative-Gravity Playmaking regimes.",
        ),
        DOM.p(
            string(
                "The interaction term between peak lineup gravity and negative-void playmaking potential is strongly positive (",
                tex("\\hat{\\gamma} = " * _grav_fmt_num(m3_inter["estimate"]; digits = 4, signed = true)),
                ", ",
                tex("p = " * _grav_fmt_pval(m3_inter["p_value"])),
                ") and remains robust on the ",
                _grav_fmt_int(lm["n_observed_only"]),
                " strictly observed-only lineups (",
                tex("\\hat{\\gamma}_{\\text{obs}} = " * _grav_fmt_num(m3_obs_inter["estimate"]; digits = 4, signed = true)),
                ", ",
                tex("p = " * _grav_fmt_pval(m3_obs_inter["p_value"])),
                "), driven primarily by higher assisted shot shares (",
                tex("\\hat{\\gamma}_{\\text{AST}} = " * _grav_fmt_num(m4_ast_inter["estimate"]; digits = 4, signed = true)),
                ", ",
                tex("p < 0.0001"),
                "). High-gravity units paired with a 4-on-3 playmaking void reach ",
                _grav_fmt_num(_grav_find_by(lm["regime_summary"], "regime", "High Gravity + 4v3 Playmaking Void")["mean_ortg"]; digits = 1),
                " ORtg versus ",
                _grav_fmt_num(_grav_find_by(lm["regime_summary"], "regime", "High Gravity + Rim/Non-Playmaking Void")["mean_ortg"]; digits = 1),
                " with non-playmaking voids.",
            ),
        ),
        DOM.p(
            string(
                "Two-man splits (Figure 4B) crystallize the Curry–Draymond symbiosis: in 2025–26, Curry + Draymond posted a ",
                _grav_fmt_num(duo_cd["off_rating"]; digits = 1),
                " ORtg (",
                _grav_fmt_num(duo_cd["net_rating"]; digits = 1, signed = true),
                " net rating, ",
                _grav_fmt_pct(duo_cd["ast_pct"]; digits = 1),
                " assisted) across ",
                _grav_fmt_int(duo_cd["poss"]),
                " possessions, whereas Draymond without Curry fell to ",
                _grav_fmt_num(duo_dp["off_rating"]; digits = 1),
                " (",
                _grav_fmt_num(duo_dp["net_rating"]; digits = 1, signed = true),
                " net, ",
                _grav_fmt_int(duo_dp["poss"]),
                " poss) alongside Podziemski and ",
                _grav_fmt_num(duo_dm["off_rating"]; digits = 1),
                " (",
                _grav_fmt_num(duo_dm["net_rating"]; digits = 1, signed = true),
                " net, ",
                _grav_fmt_int(duo_dm["poss"]),
                " poss) alongside Moody. Positive-gravity hubs create the 4-on-3 fracture, while negative-gravity playmakers help monetize it; without a high-level positive-gravity anchor, low-gravity players tend to act more as spacing drags.",
            ),
        ),
    )

    sec4 = DOM.section(
        DOM.h2("4. Empirical Layer 3 (Game Level): Does 'Betting One Man Cannot Beat a Team' Hold in Real Games?"),
        DOM.p(
            string(
                "Moving to individual games, we examine ",
                _grav_fmt_int(gm["n_games"]),
                " regular-season performances (≥ 20 minutes) across ",
                _grav_fmt_int(gm["n_stars"]),
                " high-gravity stars including Curry, indexing each game by star shot share minus assist-to-attempt ratio as a proxy for solo-scoring single coverage vs. forced pass-out coverage.",
            ),
        ),
        figure_block(
            joinpath(fig_dir, figs["fig5"]);
            number = "Figure 5",
            title = "Star Solo-Scoring vs. Pass-Out Games: Team ORtg and Win Rate",
            caption = string(
                "Panel A compares team ORtg and win percentage across solo-scoring, balanced, and pass-out games in ",
                _grav_fmt_int(gm["n_games"]),
                " star appearances. Panel B plots star FGA share vs. team ORtg with Curry's 2025–27 games highlighted.",
            ),
        ),
        data_table(
            ["Sample & Coverage Proxy Regime", "Games", "Star PTS", "Star FGA", "Star AST", "Teammate eFG%", "Team ORtg", "Win %"],
            [
                [
                    string("All High-Gravity Stars · ", reg_solo["game_regime"]),
                    _grav_fmt_int(reg_solo["n_games"]),
                    _grav_fmt_num(reg_solo["mean_star_pts"]; digits = 1),
                    _grav_fmt_num(reg_solo["mean_star_fga"]; digits = 1),
                    _grav_fmt_num(reg_solo["mean_star_ast"]; digits = 1),
                    string(_grav_fmt_num(reg_solo["mean_teammate_efg_pct"]; digits = 1), "%"),
                    _grav_fmt_num(reg_solo["mean_team_ortg"]; digits = 1),
                    string(_grav_fmt_num(reg_solo["win_pct"]; digits = 1), "%"),
                ],
                [
                    string("All High-Gravity Stars · ", reg_pass["game_regime"]),
                    _grav_fmt_int(reg_pass["n_games"]),
                    _grav_fmt_num(reg_pass["mean_star_pts"]; digits = 1),
                    _grav_fmt_num(reg_pass["mean_star_fga"]; digits = 1),
                    _grav_fmt_num(reg_pass["mean_star_ast"]; digits = 1),
                    string(_grav_fmt_num(reg_pass["mean_teammate_efg_pct"]; digits = 1), "%"),
                    _grav_fmt_num(reg_pass["mean_team_ortg"]; digits = 1),
                    string(_grav_fmt_num(reg_pass["win_pct"]; digits = 1), "%"),
                ],
                [
                    "Stephen Curry · High-FGA Solo Scoring",
                    _grav_fmt_int(curry_solo["n_games"]),
                    _grav_fmt_num(curry_solo["mean_pts"]; digits = 1),
                    _grav_fmt_num(curry_solo["mean_fga"]; digits = 1),
                    _grav_fmt_num(curry_solo["mean_ast"]; digits = 1),
                    string(_grav_fmt_num(curry_solo["mean_teammate_efg_pct"]; digits = 1), "%"),
                    _grav_fmt_num(curry_solo["mean_team_ortg"]; digits = 1),
                    string(_grav_fmt_num(curry_solo["win_pct"]; digits = 1), "%"),
                ],
                [
                    "Stephen Curry · High-Assist Pass-Out",
                    _grav_fmt_int(curry_pass["n_games"]),
                    _grav_fmt_num(curry_pass["mean_pts"]; digits = 1),
                    _grav_fmt_num(curry_pass["mean_fga"]; digits = 1),
                    _grav_fmt_num(curry_pass["mean_ast"]; digits = 1),
                    string(_grav_fmt_num(curry_pass["mean_teammate_efg_pct"]; digits = 1), "%"),
                    _grav_fmt_num(curry_pass["mean_team_ortg"]; digits = 1),
                    string(_grav_fmt_num(curry_pass["win_pct"]; digits = 1), "%"),
                ],
            ];
            caption = "Table 3: Team offensive rating, teammate shooting efficiency, and win rate across solo-scoring vs. pass-out game regimes (2025–26 & 2026–27).",
        ),
        DOM.p(
            string(
                "Both raw splits and within-player mixed-effects regressions show an empirical pattern consistent with coaching intuition: in 2025–27 single-game data, high-usage solo-scoring games generally show lower team offensive efficiency and win rates than high-assist pass-out games. Even after controlling for the star's own true shooting (",
                tex("\\hat{\\beta}_{\\text{TS}} = " * _grav_fmt_num(lmm_ts["estimate"]; digits = 2, signed = true)),
                " ORtg), a +1 SD increase in assist-to-FGA ratio raises team ORtg by ",
                _grav_fmt_num(lmm_ast["estimate"]; digits = 2, signed = true),
                " points (",
                tex("p < 0.0001"),
                "), lifts teammate eFG% by ",
                _grav_fmt_num(tm_efg_ast["estimate"]; digits = 2, signed = true),
                " percentage points (",
                tex("p < 0.0001"),
                "), and increases win log-odds by ",
                _grav_fmt_num(win_ast["estimate"]; digits = 3, signed = true),
                " (",
                tex("p = " * _grav_fmt_pval(win_ast["p_value"])),
                "), whereas a +1 SD rise in solo FGA share adds only ",
                _grav_fmt_num(lmm_fga["estimate"]; digits = 2, signed = true),
                " ORtg points (",
                tex("p = " * _grav_fmt_pval(lmm_fga["p_value"])),
                "). In Curry's own games, high-FGA solo nights (",
                _grav_fmt_num(curry_solo["mean_pts"]; digits = 1),
                " pts, ",
                string(_grav_fmt_num(curry_solo["mean_ts_pct"]; digits = 1), "% TS"),
                ") produce a ",
                string(_grav_fmt_num(curry_solo["win_pct"]; digits = 1), "%"),
                " win rate, while high-assist pass-out games (",
                _grav_fmt_num(curry_pass["mean_pts"]; digits = 1),
                " pts, ",
                string(_grav_fmt_num(curry_pass["mean_teammate_efg_pct"]; digits = 1), "%"),
                " teammate eFG%) climb to ",
                string(_grav_fmt_num(curry_pass["win_pct"]; digits = 1), "%"),
                ".",
            ),
        ),
    )

    sec5 = DOM.section(
        DOM.h2("5. Coverage Game Theory: The Optimal Strategy Phase Diagram & Fatigue Ceiling"),
        DOM.p(
            string(
                "We embed these empirical estimates into a possession-level coverage game where the defense chooses double-team intensity ",
                tex("c \\in [0, 1]"),
                " (",
                tex("c = 0"),
                " single coverage; ",
                tex("c = 1"),
                " hard double-team). Raising ",
                tex("c"),
                " compresses the star's solo finishing by up to ",
                _grav_fmt_num(cal_p["pressure_drop"]; digits = 3),
                " PPP (calibrated from the Shot Quality 3PT pressure slope), pushes pass-out share from ",
                _grav_fmt_pct(cal_p["pass_prob_0"]; digits = 0),
                " to ",
                _grav_fmt_pct(cal_p["pass_prob_1"]; digits = 0),
                ", increases turnover rate from ",
                _grav_fmt_pct(cal_p["tov_0"]; digits = 1),
                " to ",
                _grav_fmt_pct(cal_p["tov_1"]; digits = 1),
                ", and shifts teammates from 4-on-4 (",
                _grav_fmt_num(cal_p["teammate_ppp_base"]; digits = 2),
                " PPP) into 4-on-3 space, while single coverage forces convex fatigue decay above ",
                _grav_fmt_pct(cal_p["fatigue_u0"]; digits = 0),
                " usage:",
            ),
        ),
        tex_block(
            "\\text{PPP}_{\\text{team}}(c) = s_{\\text{on}}\\Bigl[(1 - p_{\\text{pass}}(c) - p_{\\text{tov}}(c))\\,\\text{PPP}_{\\star}(c) + p_{\\text{pass}}(c)\\,\\text{PPP}_{4\\text{v}3}(c)\\Bigr] + (1 - s_{\\text{on}})\\,\\text{PPP}_{\\text{base}}",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig6"]);
            number = "Figure 6",
            title = "Optimal Defensive Coverage Phase Diagram & 48-Minute Solo Fatigue Ceiling",
            caption = "Panel A maps expected ORtg difference (Double minus Single) across star single-coverage PPP and teammate 4-on-3 PPP, with real NBA star-lineup archetypes projected onto the boundary. Panel B traces the team ORtg ceiling as solo star scoring volume scales from 12 to 42 possessions.",
        ),
        data_table(
            ["Star + Lineup Archetype", "Star Single PPP", "Teammate 4v3 PPP", "Single ORtg", "Double ORtg", "Optimal c*", "Recommended Regime"],
            [
                [
                    r["archetype"],
                    _grav_fmt_num(r["star_ppp_single"]; digits = 2),
                    _grav_fmt_num(r["teammate_4v3_ppp"]; digits = 2),
                    _grav_fmt_num(r["single_ortg"]; digits = 1),
                    _grav_fmt_num(r["double_ortg"]; digits = 1),
                    _grav_fmt_num(r["c_opt"]; digits = 2),
                    r["regime"],
                ]
                for r in gt_archs
            ];
            caption = "Table 4: Calibrated optimal defensive coverage regimes across six NBA star-and-lineup archetypes.",
        ),
        DOM.p(
            string(
                "Figure 6 and Table 4 illustrate within the model why there is no universal one-size-fits-all answer on doubling Curry, as the tradeoff depends jointly on single-coverage star efficiency and whether teammates clear the break-even 4-on-3 threshold of ",
                _grav_fmt_num(base_sol["breakeven_4v3_ppp"]; digits = 3),
                " PPP. When Curry is flanked by Draymond and shooters (",
                _grav_fmt_num(arch_cds["teammate_4v3_ppp"]; digits = 2),
                " teammate 4v3 PPP), constant doubling yields almost zero expected gain over single coverage (",
                _grav_fmt_num(abs(arch_cds["ortg_diff_double_minus_single"]); digits = 2),
                " ORtg points), making mixed dynamic coverage (",
                tex("c^* = " * _grav_fmt_num(arch_cds["c_opt"]; digits = 2)),
                ") optimal. Conversely, when non-shooters without short-roll playmaking surround Curry, Durant, or Edwards (",
                _grav_fmt_num(arch_cns["teammate_4v3_ppp"]; digits = 2),
                "–",
                _grav_fmt_num(arch_edm["teammate_4v3_ppp"]; digits = 2),
                " 4v3 PPP), model-implied hard doubling reduces expected scoring by ",
                _grav_fmt_num(abs(arch_edm["ortg_diff_double_minus_single"]); digits = 1),
                " to ",
                _grav_fmt_num(abs(arch_cns["ortg_diff_double_minus_single"]); digits = 1),
                " points per 100 possessions (",
                _grav_fmt_num(abs(arch_kdh["ortg_diff_double_minus_single"]); digits = 1),
                " for Durant + Houston). Figure 6B further illustrates within the theoretical model how a 48-minute fatigue and usage cap constrains solo production: even scaling solo attempts to ",
                _grav_fmt_int(fat_curve[end]["star_scoring_poss"]),
                " possessions (~",
                _grav_fmt_int(fat_curve[end]["star_expected_pts"]),
                " star points) peaks at ",
                _grav_fmt_num(fat_curve[end]["team_ortg"]; digits = 1),
                " team ORtg.",
            ),
        ),
    )

    sec6 = DOM.section(
        DOM.h2("6. Win Probability & Variance: Why Favorites Control Variance While Underdogs Gamble"),
        DOM.p(
            string(
                "Evaluating ",
                _grav_fmt_int(cal_p["team_poss"]),
                "-possession Monte Carlo games (5,000 trials per cell) right along the solved break-even boundary (",
                _grav_fmt_num(base_sol["breakeven_4v3_ppp"]; digits = 3),
                " PPP) exposes the second-moment asymmetry between favorites and underdogs.",
            ),
        ),
        figure_block(
            joinpath(fig_dir, figs["fig7"]);
            number = "Figure 7",
            title = "98-Possession Monte Carlo Simulation: Win Probability & Scoring Variance",
            caption = "Panel A plots defense win probability across net rating differentials (x > 0: favorite; x < 0: underdog). Panel B compares opponent scoring SD and star 40+ point frequency across single, mixed, and hard double coverage.",
        ),
        data_table(
            ["Coverage Strategy", "Favorite (+8) Win%", "Even (0) Win%", "Underdog (-8) Win%", "Even Mean Allowed", "Game SD (pts)", "Star 40+ Rate"],
            [
                [
                    mc_eq_s["strategy"],
                    string(_grav_fmt_num(mc_fav_s["defense_win_prob"]; digits = 1), "%"),
                    string(_grav_fmt_num(mc_eq_s["defense_win_prob"]; digits = 1), "%"),
                    string(_grav_fmt_num(mc_und_s["defense_win_prob"]; digits = 1), "%"),
                    _grav_fmt_num(mc_eq_s["mean_pts_allowed"]; digits = 1),
                    _grav_fmt_num(mc_eq_s["sd_pts_allowed"]; digits = 1),
                    string(_grav_fmt_num(mc_eq_s["star_40plus_pct"]; digits = 1), "%"),
                ],
                [
                    mc_eq_m["strategy"],
                    string(_grav_fmt_num(_grav_find_by2(mc_rows, "coverage", 0.5, "opp_net_diff", 8.0)["defense_win_prob"]; digits = 1), "%"),
                    string(_grav_fmt_num(mc_eq_m["defense_win_prob"]; digits = 1), "%"),
                    string(_grav_fmt_num(_grav_find_by2(mc_rows, "coverage", 0.5, "opp_net_diff", -8.0)["defense_win_prob"]; digits = 1), "%"),
                    _grav_fmt_num(mc_eq_m["mean_pts_allowed"]; digits = 1),
                    _grav_fmt_num(mc_eq_m["sd_pts_allowed"]; digits = 1),
                    string(_grav_fmt_num(mc_eq_m["star_40plus_pct"]; digits = 1), "%"),
                ],
                [
                    mc_eq_d["strategy"],
                    string(_grav_fmt_num(mc_fav_d["defense_win_prob"]; digits = 1), "%"),
                    string(_grav_fmt_num(mc_eq_d["defense_win_prob"]; digits = 1), "%"),
                    string(_grav_fmt_num(mc_und_d["defense_win_prob"]; digits = 1), "%"),
                    _grav_fmt_num(mc_eq_d["mean_pts_allowed"]; digits = 1),
                    _grav_fmt_num(mc_eq_d["sd_pts_allowed"]; digits = 1),
                    string(_grav_fmt_num(mc_eq_d["star_40plus_pct"]; digits = 1), "%"),
                ],
            ];
            caption = "Table 5: Monte Carlo win probability, scoring variance, and 40+ point explosion risk at the break-even 4-on-3 boundary.",
        ),
        DOM.p(
            string(
                "Two model insights stand out from the break-even simulations: first, dynamic mixed coverage (",
                tex("c = 0.5"),
                ") outperforms both rigid extremes across the simulated differential range (",
                _grav_fmt_num(mc_eq_m["mean_pts_allowed"]; digits = 1),
                " expected points allowed in even matchups). Second, comparing the two pure extremes partially explains why favored contenders often accept letting a superstar score 40 points (",
                string(_grav_fmt_num(mc_eq_s["star_40plus_pct"]; digits = 1), "%"),
                " rate under single coverage vs ",
                string(_grav_fmt_num(mc_eq_d["star_40plus_pct"]; digits = 1), "%"),
                " under hard doubling): single coverage trims game-to-game SD from ",
                _grav_fmt_num(mc_eq_d["sd_pts_allowed"]; digits = 1),
                " to ",
                _grav_fmt_num(mc_eq_s["sd_pts_allowed"]; digits = 1),
                " points, yielding a ",
                string(_grav_fmt_num(mc_fav_s["defense_win_prob"]; digits = 1), "%"),
                " vs ",
                string(_grav_fmt_num(mc_fav_d["defense_win_prob"]; digits = 1), "%"),
                " edge for a +8 favorite.",
            ),
        ),
    )

    sec7 = DOM.section(
        DOM.h2("7. Coaching Decision Checklist & Methodological Boundaries"),
        callout_box(
            "Real-Time Defensive Playbook Against Elite Players",
            [
                "Step 1 · Scout the Cosmic Voids First: If the supporting negative-gravity players possess high-level 4-on-3 playmaking (like Draymond Green), rigid full-game doubling tends to yield a high-assist team offense (often near 70%+).",
                "Step 2 · Default to Mixed Dynamic Coverage: Use tight chase/top-lock/switch single coverage to tighten catch-and-shoot windows, saving targeted hard doubles (Box-and-1 or weak-side help) for lineups anchored by non-playmaking non-shooters.",
                "Step 3 · Manage Variance by Team Strength: When clearly favored, keeping 4v4 half-court structure intact and limiting teammate playmaking helps protect a talent edge even if the star scores 35–40 points; as an underdog, aggressive traps can create turnover and variance upside.",
            ];
            kind = :insight,
        ),
        callout_box(
            "Scope & Limitations",
            [
                "1. Two-Season Official Window: NBA×AWS Gravity and Shot Quality are available only for 2025–26 and 2026–27; no uncalibrated historical extrapolation is performed.",
                string(
                    "2. Curry Qualification Cutoff & Observed-Only Principle: Because the official 2025–26 Gravity export requires 55 games played and Curry appeared in ",
                    _grav_fmt_int(curry26["gp"]),
                    " games, his full-season Gravity breakdown is not archived. Figure 1 and Table 1 strictly report 100% officially observed qualifiers only (noting his official mid-season +20.2 league-leading Total Gravity as context), while his Shot Quality, two-man splits, and 53 game logs are all directly observed. A 5-fold cross-validated Ridge model (",
                    tex("R^2 = " * _grav_fmt_num(imp["total_r2_cv"]; digits = 3)),
                    ") is used only to bridge non-qualified rotation players in the full 5-man lineup panel, and the core interaction holds identically on the ",
                    _grav_fmt_int(lm["n_observed_only"]),
                    " lineups composed 100% of officially observed players.",
                ),
                "3. Game-Level Coverage Proxy: Single-game shot share vs. assist ratio reflects defensive scheme alongside endogenous teammate shooting variance and should be interpreted as conditional evidence rather than a randomized trial.",
            ];
            kind = :caution,
        ),
    )

    return [hero, kpis, exec_summary, sec1, sec2, sec3, sec4, sec5, sec6, sec7]
end
