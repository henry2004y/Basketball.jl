# English prose, tables, and captions for Topic 2: Single Ball-Handler Possession Time vs. Team Offense & Winning

function _poss_bin_en(name::AbstractString)
    startswith(name, "Q1") && return "Group 1 (Lowest 25%)"
    startswith(name, "Q2") && return "Group 2 (25%–50%)"
    startswith(name, "Q3") && return "Group 3 (50%–75%)"
    startswith(name, "Q4") && return "Group 4 (Top 25%)"
    return name
end

function possession_content_en(res::AbstractDict, fig_dir::AbstractString)
    ds = res["dataset"]
    diag = res["diagnostics"]
    mods = res["models"]
    cases = res["case_studies"]
    figs = res["figures"]

    trends = diag["era_trends"]
    t_first = trends[1]
    t_last = trends[end]

    q_top = diag["quartiles_top1_top"]
    q1 = q_top[1]
    q2 = q_top[2]
    q4 = q_top[end]

    quads = diag["quadrants"]
    q_motion = _poss_find_by(quads, "quadrant", "Balanced Motion")
    q_helio = _poss_find_by(quads, "quadrant", "Heliocentric Iso")

    hv_sum = diag["hub_vs_heliocentric_summary"]
    arch_hub = _poss_find_by(hv_sum, "archetype", "Quick-Touch Hub")
    arch_bal = _poss_find_by(hv_sum, "archetype", "Balanced Creator")
    arch_hel = _poss_find_by(hv_sum, "archetype", "Heliocentric")

    po_tiers = diag["playoff_tiers"]
    tier_low = po_tiers[1]
    tier_high = po_tiers[end]
    cvf = diag["champion_vs_field"]

    off_cmp = mods["offense_comparison"]
    m_m3 = _poss_find_by(off_cmp, "spec", "style_multi")
    m_m4 = _poss_find_by(off_cmp, "spec", "talent_only")
    m_m5 = _poss_find_by(off_cmp, "spec", "full_linear")

    fe_naive = _poss_find_fe(mods["naive_linear_fe"], "z_top1_top_pg")
    fe_full_top = _poss_find_fe(mods["full_linear_fe"], "z_top1_top_pg")
    fe_full_quad_sq = _poss_find_fe(mods["full_quad_fe"], "z_top1_top_pg_sq")
    fe_full_dist = _poss_find_fe(mods["full_linear_fe"], "z_team_dist_off_pg")
    fe_hhi = _poss_find_fe(mods["hhi_full_fe"], "z_top_hhi")
    fe_share = _poss_find_fe(mods["share_full_fe"], "z_top1_top_share")
    fe_notrade = _poss_find_fe(mods["notrade_linear_fe"], "z_top1_top_pg")

    ff = mods["four_factors_suite"]
    ff_win_top = _poss_find_ff(ff, "w_pct_100", "z_top1_top_pg")
    ff_net_top = _poss_find_ff(ff, "net_rating", "z_top1_top_pg")
    ff_fta_top = _poss_find_ff(ff, "r_fta_rate", "z_top1_top_pg")
    ff_efg_top = _poss_find_ff(ff, "r_efg", "z_top1_top_pg")
    ff_efg_pass = _poss_find_ff(ff, "r_efg", "z_team_passes_pg")
    ff_tov_pass = _poss_find_ff(ff, "r_tov", "z_team_passes_pg")
    ff_ast_pass = _poss_find_ff(ff, "r_ast_pct", "z_team_passes_pg")
    ff_fta_pass = _poss_find_ff(ff, "r_fta_rate", "z_team_passes_pg")

    po_d_top = _poss_find_fe(mods["playoff_delta_full_fe"], "z_rs_top1_top_pg")
    po_d_pass = _poss_find_fe(mods["playoff_delta_full_fe"], "z_rs_team_passes_pg")
    po_w_top = _poss_find_fe(mods["playoff_wins_fe"], "z_rs_top1_top_pg")
    po_w_pass = _poss_find_fe(mods["playoff_wins_fe"], "z_rs_team_passes_pg")

    w_fe = mods["within_player_fe"]
    w_in = _poss_find_fe(w_fe, "top_within")

    hero = DOM.section(
        DOM.span("Topic 2 · Possession & Ball Movement"; class = "topic-badge"),
        DOM.h1(
            "Ball-Dominant Stars vs. Multi-Player Synergy: Which Style Wins Games?";
            class = "article-title",
        ),
        DOM.p(
            "One of basketball's enduring strategic debates pits egalitarian ball movement—constant passing, cutting, and five-player creation—against heliocentric offense, where a team hands the ball to its elite creator for long stretches to drive everything. Using $(ds["n_seasons"]) seasons of NBA optical player-tracking and team efficiency data ($(ds["season_min"] - 1)–$(ds["season_max"])), multi-dimensional possession metrics, mixed-effects modeling, and within-player longitudinal decomposition, we offer an empirical reference beyond intuition.";
            class = "article-subtitle",
        ),
        DOM.div(
            DOM.span("Window: $(ds["season_min"] - 1)–$(ds["season_max"]) ($(ds["n_seasons"]) full seasons)"),
            DOM.span("Sample: $(ds["n_rs_team_seasons"]) Regular Season teams · $(ds["n_po_team_seasons"]) Playoff teams"),
            DOM.span("Players: $(_poss_fmt_int(ds["n_qualified_player_seasons"])) qualified player-seasons");
            class = "article-meta",
        );
        class = "hero",
    )

    kpis = kpi_grid(
        [
            (
                label = "League TOP Evolution",
                value = "$(_poss_fmt_num(t_first["top1_top_pg_mean"])) → $(_poss_fmt_num(t_last["top1_top_pg_mean"])) min",
                note = "Primary handler TOP/game (2014 vs. 2026); share $(_poss_fmt_pct(t_first["top1_top_share_mean"])) → $(_poss_fmt_pct(t_last["top1_top_share_mean"]))",
            ),
            (
                label = "Talent-Controlled RS Effect",
                value = "$(_poss_fmt_num(fe_full_top["estimate"]; signed = true)) rORtg/SD",
                note = "Offense p = $(_poss_fmt_pval(fe_full_top["p_value"])); Win% p = $(_poss_fmt_pval(ff_win_top["p_value"])) (n.s.)",
            ),
            (
                label = "Within-Star Slope (Mundlak)",
                value = "$(_poss_fmt_num(w_in["estimate"]; signed = true)) rORtg/min",
                note = "When the same star holds +1 min/g more, team rORtg drops (p = $(_poss_fmt_pval(w_in["p_value"])))",
            ),
            (
                label = "Playoff Retention Driver",
                value = "$(_poss_fmt_num(po_d_pass["estimate"]; signed = true)) rORtg / +$(_poss_fmt_num(po_w_pass["estimate"])) W",
                note = "Per +1 SD RS team passes: significantly boosts PO retention & wins (p = $(_poss_fmt_pval(po_w_pass["p_value"])))",
            ),
        ]
    )

    verdict = callout_box(
        "Core Verdict: Single-Handler Dominance Raises Regular-Season Floors via Free Throws, While Ball Movement & Quick Decisions Align More Closely With Playoff Ceilings",
        [
            "At first glance, teams with higher primary-handler possession time post stronger regular-season offenses (the top 25% group averages an rORtg of $(_poss_fmt_num(q4["r_ortg_mean"]; signed = true)) vs. $(_poss_fmt_num(q1["r_ortg_mean"]; signed = true)) for the lowest 25%). Two deeper mechanisms explain why: first, the primary confounder is star talent itself—star caliber (NBA's Player Impact Estimate, PIE, and core TS%, defined in Section 2) alone explain $(_poss_fmt_pct(m_m4["marginal_r2"])) of team rORtg variance, shrinking the possession-time slope from $(_poss_fmt_num(fe_naive["estimate"]; signed = true)) to $(_poss_fmt_num(fe_full_top["estimate"]; signed = true)) ($(tex("p $(_poss_fmt_pval_eq(fe_full_top["p_value"]))"))). That residual lift comes mainly from drawing free throws ($(_poss_fmt_pp(ff_fta_top["estimate"]))) and translates into zero statistically significant regular-season win-percentage gain ($(tex("p $(_poss_fmt_pval_eq(ff_win_top["p_value"]))"))).",
            "Second, when we apply a Mundlak within-player model to track the exact same star across seasons, the within-player slope turns sharply negative ($(tex("\\hat{\\beta}_{\\text{within}} = $(_poss_fmt_num(w_in["estimate"]; signed = true))")) pts/100 per min/g, $(tex("p $(_poss_fmt_pval_eq(w_in["p_value"]))"))): holding the ball +1 extra minute per game relative to a star's own career mean coincides with worse team offense (often reflecting thin secondary creation). In the playoffs, heliocentric teams reach Conference Finals ($(_poss_fmt_pct(tier_high["conf_finals_rate"]))) and win titles ($(_poss_fmt_pct(tier_high["champion_rate"]))) at roughly half the rate of low-dominance teams ($(_poss_fmt_pct(tier_low["conf_finals_rate"])) / $(_poss_fmt_pct(tier_low["champion_rate"]))), and among the regular-season style metrics tested, team passing is the sole predictor that significantly associates with playoff offense retention and playoff wins.",
        ];
        kind = :verdict,
    )

    sec1 = [
        DOM.h2("1. Motivation: Five-Man Motion vs. Heliocentric Dominance"),
        DOM.p(
            "Whether in pickup games or the NBA Finals, basketball minds divide over how an offense should allocate the ball. Motion purists champion rapid passing, off-ball screening, and five-man involvement so every possession creates collective advantages. Pragmatists counter that when a team possesses an elite shot-creator, letting that player dominate the clock via pick-and-rolls and isolations minimizes wasted motion, protects the ball, and forces defensive rotations on demand.",
        ),
        DOM.p(
            "Since the 2013–14 season, NBA optical player tracking has measured every player's ",
            DOM.strong("actual time of possession (in minutes)"),
            ", touches, seconds per touch, passes made, and offensive distance covered. Unlike usage rate (USG%)—which conflates a quick catch-and-shoot finisher with a floor-pounding ball-handler—optical tracking records ball-handling duration alongside touches and passing.",
        ),
        callout_box(
            "Definition: What Is Usage Rate (USG%), and Why Doesn't It Measure Possession Time?",
            [
                "In traditional box-score analytics, Usage Rate (USG%) estimates the percentage of a team's offensive plays finished by a player while on the floor—counting only field-goal attempts (FGA), free-throw trips (weighted at 0.44 × FTA), and turnovers (TOV):",
                "Because USG% only captures who ended the possession—ignoring dribbling, playmaking, and assists—a catch-and-shoot finisher firing within one second can post a high USG%, whereas a primary creator who dribbles for seven seconds before assisting a teammate records zero USG% on that possession. That is why isolating true ball dominance requires optical tracking's Time of Possession.",
            ];
            kind = :insight,
        ),
        tex_block(
            "\\mathrm{USG\\%} = 100 \\times \\frac{(\\mathrm{FGA} + 0.44\\,\\mathrm{FTA} + \\mathrm{TOV}) \\times (\\mathrm{Team\\;MIN} / 5)}{\\mathrm{MIN} \\times (\\mathrm{Team\\;FGA} + 0.44\\,\\mathrm{Team\\;FTA} + \\mathrm{Team\\;TOV})}",
        ),
        DOM.p(
            "Still, raw tracking correlations conceal a statistical trap: ",
            DOM.strong("star-talent confounding"),
            ". Franchises hand the ball to Luka Dončić, James Harden, or LeBron James because they are generational offensive engines. Without controlling for roster talent, separating between-team selection from within-star shifts, and testing against playoff defenses, it is easy to mistake superstar talent for a universal benefit of holding the ball.",
        ),
    ]

    sec2 = [
        DOM.h2("2. Data, Multi-Dimensional Metrics & Mixed-Effects Framework"),
        DOM.p(
            "From SportsDataverse's NBA Stats Parquet releases, we assembled $(ds["n_seasons"]) complete seasons ($(ds["season_min"] - 1)–$(ds["season_min"]) through $(ds["season_max"] - 1)–$(ds["season_max"])) of player optical tracking (possessions, passing, speed/distance), player advanced stats, and team advanced + Four Factors stats across all $(ds["n_rs_team_seasons"]) Regular Season and $(ds["n_po_team_seasons"]) Playoff teams (including $(length(diag["champions"])) NBA Champions). We measure offensive style across five complementary metrics:",
        ),
        DOM.p(
            "• ",
            DOM.strong("Primary-Handler Load"),
            ": Minutes of possession per game by the team's #1 qualified handler (",
            tex("\\mathrm{TOP}_1"),
            ") and share of team total possession time (",
            tex("s_{\\mathrm{TOP},1}"),
            ").",
        ),
        DOM.p(
            "• ",
            DOM.strong("Team-Wide Concentration"),
            ": Roster-wide Herfindahl–Hirschman Index (",
            tex("\\mathrm{HHI} = \\sum_i s_i^2"),
            "), where ",
            tex("s_i = \\mathrm{TOP}_i / \\sum_j \\mathrm{TOP}_j"),
            " denotes player ",
            tex("i"),
            "'s share of the team's total possession time across the season (with ",
            tex("\\sum_i s_i = 1"),
            "; higher ",
            tex("\\mathrm{HHI}"),
            " indicates greater concentration in fewer ball-handlers), alongside its reciprocal, the effective number of ball-handlers (",
            tex("N_{\\mathrm{eff}} = 1 / \\mathrm{HHI}"),
            ").",
        ),
        DOM.p(
            "• ",
            DOM.strong("Decision Tempo"),
            ": Average seconds per touch for the #1 handler (",
            tex("\\mathrm{Sec/Touch}"),
            "), cleanly separating deliberate iso engines (Harden, Dončić) from quick-decision hubs (Jokić, Sabonis).",
        ),
        DOM.p(
            "• ",
            DOM.strong("Ball & Player Movement"),
            ": Minutes-normalized team passes made per game (",
            tex("\\mathrm{Pass}"),
            ") and offensive miles traveled per game (",
            tex("\\mathrm{Dist}_{\\mathrm{off}}"),
            ").",
        ),
        DOM.p(
            "• ",
            DOM.strong("Era-Adjusted Outcomes & Talent Controls"),
            ": All outcomes are centered by same-season, same-stage league averages (relative ORtg ",
            tex("\\mathrm{rORtg}"),
            ", relative eFG% ",
            tex("\\Delta\\mathrm{eFG\\%}"),
            ", relative turnover rate ",
            tex("\\Delta\\mathrm{TOV\\%}"),
            ", relative free-throw rate ",
            tex("\\Delta\\mathrm{FTr}"),
            "), while models control for top star impact (",
            tex("\\mathrm{PIE}_{\\max}"),
            ") and top-two usage-weighted true shooting (",
            tex("\\mathrm{TS\\%}_{\\mathrm{core}}"),
            ").",
        ),
        callout_box(
            "Definition: What Is Player Impact Estimate (PIE)?",
            [
                "PIE (Player Impact Estimate) is the NBA's official all-in-one box-score impact metric. It measures the share of total game events (combined across both teams) that a player generates while on the floor—aggregating points, field goals and free throws made/missed, offensive and defensive rebounds, assists, steals, blocks, personal fouls, and turnovers relative to the game total.",
                "Because PIE sums to 1 (100%) across all players in a game and ten players share the court at any moment, an average rotation player sits near 0.10 (10%), All-Star caliber starts around 0.15, and MVP candidates typically reach 0.18–0.22. In our models, each team's top qualified-player PIE (" * tex("\\mathrm{PIE}_{\\max}") * ") serves as an explicit star-talent control to separate superstar ability from ball-holding duration, defined officially as:",
            ];
            kind = :insight,
        ),
        tex_block(
            "\\mathrm{PIE} = \\frac{\\mathrm{PTS} + \\mathrm{FGM} + \\mathrm{FTM} - \\mathrm{FGA} - \\mathrm{FTA} + \\mathrm{DREB} + \\tfrac{1}{2}\\mathrm{OREB} + \\mathrm{AST} + \\mathrm{STL} + \\tfrac{1}{2}\\mathrm{BLK} - \\mathrm{PF} - \\mathrm{TOV}}{\\mathrm{GmPTS} + \\mathrm{GmFGM} + \\mathrm{GmFTM} - \\mathrm{GmFGA} - \\mathrm{GmFTA} + \\mathrm{GmDREB} + \\tfrac{1}{2}\\mathrm{GmOREB} + \\mathrm{GmAST} + \\mathrm{GmSTL} + \\tfrac{1}{2}\\mathrm{GmBLK} - \\mathrm{GmPF} - \\mathrm{GmTOV}}",
        ),
        tex_block(
            "\\begin{aligned}\n" *
                "\\text{Team LMM:}\\quad \\mathrm{rORtg}_{kt} &= \\beta_0 + \\beta_1 z_{\\text{TOP},kt} + \\beta_2 z_{\\text{TOP},kt}^2 + \\beta_3 z_{\\text{Sec/Touch},kt} + \\beta_4 z_{\\text{Pass},kt} + \\beta_5 z_{\\text{Dist},kt} + \\boldsymbol{\\theta}^\\top \\mathbf{z}_{\\text{Talent},kt} + u_k + \\varepsilon_{kt} \\\\[6pt]\n" *
                "\\text{Mundlak Within-Star LMM:}\\quad \\mathrm{rORtg}^{\\text{team}}_{it} &= \\alpha_0 + \\gamma_{\\text{within}}(\\mathrm{TOP}_{it} - \\overline{\\mathrm{TOP}}_i) + \\gamma_{\\text{between}}\\overline{\\mathrm{TOP}}_i + \\delta_1 z_{\\text{TS},it} + \\delta_2 z_{\\text{PIE},it} + v_i + \\epsilon_{it}\n" *
                "\\end{aligned}",
        ),
        callout_box(
            "Method Note: Why Pair Team LMMs with a Mundlak Within-Star Decomposition?",
            [
                "Cross-sectional regressions reveal whether ball-dominant teams score more, but cannot separate tactical causation from roster construction. Team-level Linear Mixed Models (with franchise random intercepts and explicit star-talent proxies) help control for static franchise traits and star quality;",
                "The Mundlak decomposition goes one step further for repeat primary handlers (≥3 seasons, ≥3.5 min/g TOP): it splits each star's seasonal possession time into their career average (" * tex("\\gamma_{\\text{between}}") * ") and year-to-year deviations from their own norm (" * tex("\\gamma_{\\text{within}}") * "), testing whether team offense improves or worsens when the exact same star holds the ball longer.",
            ];
            kind = :insight,
        ),
    ]

    sec3 = [
        DOM.h2("3. Era Evolution: The NBA Has Quietly Decentralized Ball-Handling"),
        DOM.p(
            "Contrary to the popular impression that modern basketball has grown steadily more ball-dominant, tracking data reveals the opposite league-wide trajectory (Figure 1): from 2013–14 to 2025–26, the league-average primary handler's time of possession fell from $(_poss_fmt_num(t_first["top1_top_pg_mean"])) to $(_poss_fmt_num(t_last["top1_top_pg_mean"])) minutes per game, their share of team possession dropped from $(_poss_fmt_pct(t_first["top1_top_share_mean"])) to $(_poss_fmt_pct(t_last["top1_top_share_mean"])), and team-wide HHI concentration declined from $(_poss_fmt_num(t_first["top_hhi_mean"]; digits = 3)) to $(_poss_fmt_num(t_last["top_hhi_mean"]; digits = 3)).",
        ),
        DOM.p(
            "Over the same span, average seconds per touch for primary handlers shortened from $(_poss_fmt_num(t_first["top1_sec_per_touch_mean"]))s to $(_poss_fmt_num(t_last["top1_sec_per_touch_mean"]))s while offensive movement speed climbed ($(_poss_fmt_num(t_first["team_avg_speed_off_mean"])) → $(_poss_fmt_num(t_last["team_avg_speed_off_mean"])) mph). Although individual outliers (John Wall, James Harden, Luka Dončić) exceeded 9 minutes per game between 2017 and 2023, the structural baseline of the NBA has shifted toward ",
            DOM.strong("faster decisions, shared creation, and brisker off-ball speed"),
            ".",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig1_era_possession_trends"]);
            number = "Figure 1",
            title = "Evolution of NBA Ball Dominance and Movement Across the Tracking Era (2014–2026)",
            caption = "Panel A tracks league-mean primary handler TOP (±1 SD band) and single-season maximum; Panel B shows team passes made per game (left) and average offensive speed in mph (right).",
        ),
    ]

    q_rows = [
        [
            _poss_bin_en(r["bin_label"]),
            string(r["n_teams"]),
            "$(_poss_fmt_num(r["metric_mean"])) min",
            _poss_fmt_num(r["r_ortg_mean"]; signed = true),
            _poss_fmt_pct(r["w_pct_mean"]),
            _poss_fmt_pp(r["r_efg_mean"]),
            _poss_fmt_pp(r["r_tov_mean"]),
            _poss_fmt_pp(r["r_ast_pct_mean"]),
            _poss_fmt_num(r["star_pie_mean"]; digits = 3),
        ] for r in q_top
    ]

    cmp_rows = [
        [
            r["model"],
            string(r["dof"]),
            _poss_fmt_num(r["aic"]; digits = 1),
            _poss_fmt_num(r["delta_aic"]; digits = 1),
            _poss_fmt_pct(r["marginal_r2"]),
            _poss_fmt_pct(r["conditional_r2"]),
            _poss_fmt_pval(r["lrt_p_vs_base"]),
        ] for r in off_cmp
    ]

    sec4 = [
        DOM.h2("4. The Regular-Season Heliocentric Illusion: Talent Confounding & Four Factors"),
        DOM.p(
            "Sorting all $(ds["n_rs_team_seasons"]) regular-season teams from lowest to highest primary-handler possession time into four equal groups (Table 1) initially seems to favor heliocentric play: Group 4 (top 25%, mean $(_poss_fmt_num(q4["metric_mean"])) min/g) posts the highest mean rORtg ($(_poss_fmt_num(q4["r_ortg_mean"]; signed = true))) and win percentage ($(_poss_fmt_pct(q4["w_pct_mean"]))), whereas Group 2 (25%–50%, mean $(_poss_fmt_num(q2["metric_mean"])) min/g) dips to $(_poss_fmt_num(q2["r_ortg_mean"]; signed = true))—caught between lacking an elite isolation engine and lacking high-volume ball movement.",
        ),
        data_table(
            ["TOP Group (Low to High)", "Teams", "Mean #1 TOP", "rORtg", "Win%", "Rel. eFG%", "Rel. TOV%", "Rel. AST%", "Star PIE"],
            q_rows;
            caption = "Table 1: Regular-season team offense, Four Factors, and star talent across four equal-size groups sorted from lowest to highest primary-handler TOP ($(tex("\\mathrm{TOP}_1")), 2014–2026, $(tex("n = $(ds["n_rs_team_seasons"])"))).",
        ),
        DOM.p(
            "Look at the rightmost column of Table 1, however: ",
            DOM.strong("star talent ($(tex("\\mathrm{PIE}_{\\max}")) ) rises monotonically with possession time"),
            " (from $(_poss_fmt_num(q1["star_pie_mean"]; digits = 3)) in Group 1 to $(_poss_fmt_num(q4["star_pie_mean"]; digits = 3)) in Group 4). Table 2's nested LMMs quantify this confounding: possession and movement variables alone (M3) explain $(_poss_fmt_pct(m_m3["marginal_r2"])) of rORtg variance, whereas star PIE and core TS% alone (M4) explain ",
            DOM.strong(_poss_fmt_pct(m_m4["marginal_r2"])),
            ". Adding style covariates (M5) lifts marginal R² to $(_poss_fmt_pct(m_m5["marginal_r2"])), attenuating the 1-SD TOP slope from $(_poss_fmt_num(fe_naive["estimate"]; signed = true)) (naive) to $(_poss_fmt_num(fe_full_top["estimate"]; signed = true)) ($(tex("p $(_poss_fmt_pval_eq(fe_full_top["p_value"]))"))). Results remain consistent when excluding $(ds["n_rs_traded_top1"]) mid-season traded-leader teams ($(_poss_fmt_num(fe_notrade["estimate"]; signed = true)), $(tex("p $(_poss_fmt_pval_eq(fe_notrade["p_value"]))"))) or substituting roster HHI ($(_poss_fmt_num(fe_hhi["estimate"]; signed = true))) and #1 share ($(_poss_fmt_num(fe_share["estimate"]; signed = true))).",
        ),
        data_table(
            ["Model Specification", "DoF", "AIC", "ΔAIC", "Marginal R²", "Conditional R²", "LRT p (vs. M0)"],
            cmp_rows;
            caption = "Table 2: Nested Linear Mixed-Effects Models of regular-season relative offensive rating (rORtg) with franchise random intercepts ($(tex("u_k"))).",
        ),
        callout_box(
            "Reading Table 2: What Do These Model-Comparison Metrics Mean?",
            [
                "• Degrees of Freedom (DoF): The number of parameters estimated by the model; higher DoF indicates greater model complexity.",
                "• AIC & " * tex("\\Delta\\mathrm{AIC}") * ": Akaike Information Criterion, balancing goodness-of-fit against complexity—lower is better. " * tex("\\Delta\\mathrm{AIC} = \\mathrm{AIC} - \\mathrm{AIC}_{\\min}") * " measures distance from the best-fitting model in the table (< 2 is essentially tied; > 10 is clearly inferior—note M5 vs. M6 differs by only 1.96, so the quadratic term is unnecessary).",
                "• Marginal " * tex("R^2") * " & Conditional " * tex("R^2") * ": Variance explained in mixed-effects models. Marginal " * tex("R^2") * " measures the share of rORtg variance explained by fixed predictors alone (style and talent), while Conditional " * tex("R^2") * " also includes franchise-level random intercepts (" * tex("u_k") * ").",
                "• LRT " * tex("p") * "-value (vs. M0): Likelihood Ratio Test assessing whether the model's fit improvement over the null baseline (M0) is statistically significant (" * tex("p < 0.05") * " conventional threshold; " * tex("p < 0.0001") * " strong statistical evidence).",
            ];
            kind = :insight,
        ),
        DOM.p(
            "Adding a quadratic TOP term (M6 vs. M5) reveals no significant regular-season inverted-U curvature ($(_poss_fmt_num(fe_full_quad_sq["estimate"]; signed = true)), $(tex("p $(_poss_fmt_pval_eq(fe_full_quad_sq["p_value"]))"))). As Figure 2B shows, holding star talent at league average flattens the naive curve substantially.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig2_dominance_vs_offense"]);
            number = "Figure 2",
            title = "Primary Handler TOP vs. Team Offense: Raw Association vs. Talent-Controlled Marginal Effect",
            caption = "Panel A plots team-seasons, quartile means (±95% CI), and the uncontrolled quadratic fit; Panel B holds star PIE, core TS%, and passing at league average to isolate the controlled slope (teal) against the confounded naive curve (dashed vermilion).",
        ),
        DOM.p(
            "Why does controlled primary-handler TOP retain a modest regular-season rORtg edge ($(_poss_fmt_num(fe_full_top["estimate"]; signed = true)) pts/100) yet produce zero statistically significant regular-season winning gain (Win% $(_poss_fmt_pp(ff_win_top["estimate"])), $(tex("p $(_poss_fmt_pval_eq(ff_win_top["p_value"]))")); NetRtg $(_poss_fmt_num(ff_net_top["estimate"]; signed = true)), $(tex("p $(_poss_fmt_pval_eq(ff_net_top["p_value"]))")))? Figure 3 decomposes the Four Factors trade-off:",
        ),
        DOM.p(
            "• ",
            DOM.strong("Ball dominance manufactures free throws"),
            ": A +1 SD higher primary TOP associates with $(_poss_fmt_pp(ff_fta_top["estimate"])) higher relative FTA rate ($(tex("p $(_poss_fmt_pval_eq(ff_fta_top["p_value"]))"))), while its direct association with shot quality (eFG%) is insignificant ($(_poss_fmt_pp(ff_efg_top["estimate"])), $(tex("p $(_poss_fmt_pval_eq(ff_efg_top["p_value"]))"))). Pick-and-roll heavy engines act as low-turnover foul-drawing floor-raisers.",
        ),
        DOM.p(
            "• ",
            DOM.strong("Passing aligns with higher shot quality and assists, with a turnover/foul trade-off"),
            ": Controlling for talent proxies, each +1 SD higher team passes associates with $(_poss_fmt_pp(ff_efg_pass["estimate"])) higher relative eFG% ($(tex("p $(_poss_fmt_pval_eq(ff_efg_pass["p_value"]))"))) and $(_poss_fmt_pp(ff_ast_pass["estimate"])) higher AST% ($(tex("p $(_poss_fmt_pval_eq(ff_ast_pass["p_value"]))"))), offset by slightly higher turnovers ($(_poss_fmt_pp(ff_tov_pass["estimate"])), $(tex("p $(_poss_fmt_pval_eq(ff_tov_pass["p_value"]))"))) and lower FTA rate ($(_poss_fmt_pp(ff_fta_pass["estimate"])), $(tex("p $(_poss_fmt_pval_eq(ff_fta_pass["p_value"]))"))).",
        ),
        DOM.p(
            "• ",
            DOM.strong("Why raw offensive distance correlates negatively with rORtg"),
            ": Holding passing and talent fixed, total offensive miles traveled (",
            tex("z_{\\mathrm{Dist}}"),
            ") enters negatively (",
            tex("\\mathrm{rORtg}"),
            " slope $(_poss_fmt_num(fe_full_dist["estimate"]; signed = true)), $(tex("p $(_poss_fmt_pval_eq(fe_full_dist["p_value"]))"))). Longer distance per game often reflects stalled half-court possessions that force late-clock perimeter loops—purposeful cuts and crisp passes finish plays faster rather than accumulating raw mileage.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig3_four_factors_forest"]);
            number = "Figure 3",
            title = "Standardized Effects of Possession & Ball-Movement Dimensions on Four Factors and Winning",
            caption = "Point estimates and 95% Wald confidence intervals per 1-SD increase in each predictor from full linear mixed-effects models controlling for star PIE and core TS%.",
        ),
    ]

    quad_rows = [
        [
            "$(r["quadrant"]) ($(r["quadrant_short"]))",
            string(r["n_teams"]),
            "$(_poss_fmt_num(r["top1_top_pg_mean"])) min",
            "$(_poss_fmt_num(r["team_passes_pg_mean"]; digits = 1))",
            _poss_fmt_num(r["r_ortg_mean"]; signed = true),
            _poss_fmt_pct(r["w_pct_mean"]),
            _poss_fmt_num(r["po_r_ortg_delta_mean"]; signed = true),
            "$(r["n_conf_finals"]) / $(r["n_champions"])",
        ] for r in quads
    ]

    hv_rows = [
        [
            r["archetype"],
            string(r["n_player_seasons"]),
            "$(_poss_fmt_num(r["avg_sec_per_touch_mean"])) s",
            "$(_poss_fmt_num(r["time_of_poss_pg_mean"])) min",
            "$(_poss_fmt_num(r["passes_made_pg_mean"]; digits = 1))",
            _poss_fmt_num(r["team_r_ortg_mean"]; signed = true),
            _poss_fmt_pct(r["team_w_pct_mean"]),
        ] for r in hv_sum
    ]

    sec5 = [
        DOM.h2("5. Style Quadrants & Quick-Touch Hubs vs. Heliocentric Engines"),
        DOM.p(
            "Splitting all regular-season teams along the sample medians of primary handler TOP and team passes per game yields four distinct offensive archetypes (Table 3 & Figure 4), exposing a stark regular-season-to-playoffs divergence:",
        ),
        data_table(
            ["Style Quadrant", "Teams", "Mean #1 TOP", "Team Passes/G", "RS rORtg", "RS Win%", "PO rORtg Delta", "CF / Titles"],
            quad_rows;
            caption = "Table 3: Four offensive style quadrants split by sample medians of primary TOP and team passing (2014–2026).",
        ),
        DOM.p(
            "Heliocentric Iso teams (High TOP / Low Pass) post the highest regular-season offensive rating ($(_poss_fmt_num(q_helio["r_ortg_mean"]; signed = true))), yet suffer a severe ",
            DOM.strong("$(_poss_fmt_num(q_helio["po_r_ortg_delta_mean"]; signed = true)) pts/100 playoff drop-off"),
            ", producing only $(q_helio["n_conf_finals"]) Conference Finals trips and $(q_helio["n_champions"]) titles across $(q_helio["n_teams"]) team-seasons. Conversely, Balanced Motion teams (Low TOP / High Pass)—even though their RS mean is weighed down by rebuilding motion squads—drop only $(_poss_fmt_num(q_motion["po_r_ortg_delta_mean"]; signed = true)) pts/100 in the playoffs while capturing ",
            DOM.strong("$(q_motion["n_conf_finals"]) Conference Finals appearances and $(q_motion["n_champions"]) NBA Championships"),
            " (nearly half of all titles in the dataset).",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig4_style_quadrant"]);
            number = "Figure 4",
            title = "Offensive Style Quadrant Map: Ball Dominance vs. Ball Movement (2014–2026)",
            caption = "Dashed lines mark sample medians; points are colored by regular-season rORtg, gold stars mark NBA Champions, and selected iconic teams are annotated.",
        ),
        DOM.p(
            "More interestingly, shared ball movement does not require lacking a central hub. Filtering to high-touch offensive engines (≥ 65 touches/game) and stratifying by ",
            DOM.strong("average seconds per touch"),
            " (Table 4 & Figure 5) reveals that ",
            DOM.strong("Quick-Touch Hubs"),
            " like Nikola Jokić and Domantas Sabonis average just $(_poss_fmt_num(arch_hub["avg_sec_per_touch_mean"])) seconds per touch and $(_poss_fmt_num(arch_hub["time_of_poss_pg_mean"])) minutes of possession (less than half the clock time of Heliocentric stars at $(_poss_fmt_num(arch_hel["time_of_poss_pg_mean"])) min), yet still drive $(_poss_fmt_num(arch_hub["team_r_ortg_mean"]; signed = true)) team rORtg and a ",
            DOM.strong(_poss_fmt_pct(arch_hub["team_w_pct_mean"])),
            " win rate. As Figure 5B shows, without controlling for player and roster talent, raw regular-season win rates ($(_poss_fmt_pct(arch_hub["team_w_pct_mean"])), $(_poss_fmt_pct(arch_bal["team_w_pct_mean"])), and $(_poss_fmt_pct(arch_hel["team_w_pct_mean"]))) and rORtg means (with overlapping 95% confidence intervals) show no sharp monotonic separation across the three archetypes. The key takeaway is equivalence at half the clock cost—a Quick-Touch Hub matches Heliocentric regular-season team output with less than half the possession time—while isolating net style effects from talent confounding requires the mixed-effects models above plus the within-star longitudinal and playoff analyses below.",
        ),
        data_table(
            ["Engine Archetype (≥65 Touches/G)", "Player-Seasons", "Sec/Touch", "TOP/Game", "Passes/Game", "Team rORtg", "Team Win%"],
            hv_rows;
            caption = "Table 4: Comparison of high-touch offensive engines stratified by average seconds per touch ($(tex("\\mathrm{Sec/Touch}"))).",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig5_hub_vs_heliocentric"]);
            number = "Figure 5",
            title = "High-Touch Offensive Engines: Quick-Touch Hubs vs. Heliocentric Stars",
            caption = "Panel A plots seconds per touch against team rORtg for ≥65-touch/g players (thresholds at 3.5s and 5.0s); Panel B compares group mean team rORtg (±95% CI) and win%.",
        ),
    ]

    within_rows = [
        [
            r["term"] == "(Intercept)" ? "Intercept" :
            r["term"] == "top_within" ? "Within-Star TOP Deviation ($(tex("\\mathrm{TOP}_{it} - \\overline{\\mathrm{TOP}}_i")), min/g)" :
            r["term"] == "top_between" ? "Between-Star Career Mean TOP ($(tex("\\overline{\\mathrm{TOP}}_i")), min/g)" :
            r["term"] == "z_player_ts" ? "Player TS% ($(tex("z_{\\mathrm{TS}}")))" :
            "Player PIE ($(tex("z_{\\mathrm{PIE}}")))",
            _poss_fmt_num(r["estimate"]; digits = 3, signed = true),
            _poss_fmt_num(r["std_error"]; digits = 3),
            _poss_fmt_num(r["z_value"]; digits = 2, signed = true),
            _poss_fmt_pval(r["p_value"]),
            "[$(_poss_fmt_num(r["ci_low"]; digits = 2, signed = true)), $(_poss_fmt_num(r["ci_high"]; digits = 2, signed = true))]",
        ] for r in w_fe
    ]

    iconic_rows = [
        [
            r["tag"],
            r["top1_player_name"],
            "$(_poss_fmt_num(r["top1_top_pg"])) min",
            "$(_poss_fmt_num(r["top1_sec_per_touch"])) s",
            "$(_poss_fmt_num(r["team_passes_pg"]; digits = 1))",
            _poss_fmt_num(r["r_ortg"]; signed = true),
            _poss_fmt_pct(r["w_pct"]),
            r["po_round"],
        ] for r in cases["iconic_teams"]
    ]

    sec6 = [
        DOM.h2("6. Within-Star Longitudinal Comparison: Mundlak Decomposition & Franchise Transitions"),
        DOM.p(
            "To eliminate residual cross-team and cross-player confounding, Table 5 fits the Mundlak within-between LMM across $(mods["within_player_n_players"]) repeat primary ball-handlers ($(mods["within_player_n_obs"]) player-seasons). Controlling for the star's own scoring efficiency (",
            tex("z_{\\mathrm{TS}}"),
            ") and overall box impact (",
            tex("z_{\\mathrm{PIE}}"),
            "), the within-player deviation term ",
            tex("\\mathrm{TOP}_{it} - \\overline{\\mathrm{TOP}}_i"),
            " has a slope of ",
            DOM.strong("$(_poss_fmt_num(w_in["estimate"]; signed = true)) rORtg per min/game"),
            " ($(tex("z = $(_poss_fmt_num(w_in["z_value"]; signed = true)),\\; p $(_poss_fmt_pval_eq(w_in["p_value"]))"))).",
        ),
        data_table(
            ["Mundlak LMM Term", "Estimate", "Std. Error", "z-value", "p-value", "95% CI"],
            within_rows;
            caption = "Table 5: Mundlak within-between longitudinal LMM predicting team rORtg for repeat ball-handlers (Marginal R² = $(_poss_fmt_pct(mods["within_player_r2m"]))).",
        ),
        DOM.p(
            "The pattern is consistent: ",
            DOM.strong("giving the same superstar even more clock time does not boost team offense—rather, when a star is forced to shoulder extra possession minutes due to thin secondary creation, team efficiency declines"),
            ". Figure 6A illustrates three franchise transitions:",
        ),
        DOM.p(
            "• ",
            DOM.strong("Golden State Warriors (2014 → 2019)"),
            ": Under Mark Jackson in 2013–14, Stephen Curry held the ball 7.39 min/g on 262.7 team passes/g for a +0.62 rORtg. Under Steve Kerr's motion system (2015–2019), Curry's TOP fell to 4.77–5.79 min/g while passes jumped to 306.6–323.3/g, lifting team rORtg to +4.96–+7.94 alongside three championships.",
        ),
        DOM.p(
            "• ",
            DOM.strong("Dallas Mavericks (2020 → 2024)"),
            ": Solo-engine Luka Dončić peaked at 8.92–9.34 min/g TOP (2021–2023) with positive but taxed offenses (+1.12 to +2.89 rORtg). Once Kyrie Irving integrated as a full co-creator in 2023–24, Dončić's TOP eased to 8.35 min/g and Dallas reached the NBA Finals.",
        ),
        DOM.p(
            "• ",
            DOM.strong("Houston Rockets & James Harden (2017–2026)"),
            ": Harden pushed heliocentric efficiency to historic heights in 2017–2019 (8.81–9.26 min/g TOP, 5.78–6.37 s/touch, +5.18 to +6.26 rORtg), yet his highest-winning season (79.3% W%, Game 7 of the WCF in 2018) coincided with Chris Paul trimming Harden's TOP to 8.81 min/g.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig6_within_star_trajectories"]);
            number = "Figure 6",
            title = "Longitudinal Style Shifts: Franchise Transitions & Within-Star Mundlak Slope",
            caption = "Panel A traces connected season paths for Golden State (14–19), Dallas (20–26), and Denver (18–26); Panel B plots within-player TOP deviations against team rORtg deviations with the fitted Mundlak slope.",
        ),
        data_table(
            ["Iconic Team-Season", "Primary Handler", "#1 TOP", "Sec/Touch", "Passes/G", "rORtg", "Win%", "Playoff Finish"],
            iconic_rows;
            caption = "Table 6: Reference profiles of iconic offensive archetypes across the 2014–2026 tracking era.",
        ),
    ]

    tier_rows = [
        [
            r["tier_label"],
            string(r["n_teams"]),
            "$(_poss_fmt_num(r["rs_top1_top_pg_mean"])) min",
            _poss_fmt_num(r["rs_r_ortg_mean"]; signed = true),
            _poss_fmt_num(r["po_r_ortg_mean"]; signed = true),
            _poss_fmt_num(r["po_r_ortg_delta_mean"]; signed = true),
            _poss_fmt_pct(r["conf_finals_rate"]),
            _poss_fmt_pct(r["champion_rate"]),
        ] for r in po_tiers
    ]

    po_lmm_rows = [
        [
            "RS Primary Handler TOP (1 SD)",
            _poss_fmt_num(po_d_top["estimate"]; signed = true),
            _poss_fmt_pval(po_d_top["p_value"]),
            _poss_fmt_num(po_w_top["estimate"]; signed = true),
            _poss_fmt_pval(po_w_top["p_value"]),
        ],
        [
            "RS Team Passes / Game (1 SD)",
            _poss_fmt_num(po_d_pass["estimate"]; signed = true),
            _poss_fmt_pval(po_d_pass["p_value"]),
            _poss_fmt_num(po_w_pass["estimate"]; signed = true),
            _poss_fmt_pval(po_w_pass["p_value"]),
        ],
    ]

    champ_rows = [
        [
            string(r["season"]),
            r["team_abbreviation"],
            r["top1_player_name"],
            "$(_poss_fmt_num(r["rs_top1_top_pg"])) min ($(round(Int, 100 * r["top1_top_pctile"]))%)",
            _poss_fmt_num(r["rs_top_hhi"]; digits = 3),
            "$(_poss_fmt_num(r["rs_team_passes_pg"]; digits = 1)) ($(round(Int, 100 * r["passes_pctile"]))%)",
            _poss_fmt_num(r["rs_r_ortg"]; signed = true),
            _poss_fmt_num(r["po_r_ortg"]; signed = true),
            _poss_fmt_num(r["po_r_ortg_delta"]; signed = true),
        ] for r in diag["champions"]
    ]

    sec7 = [
        DOM.h2("7. Playoff Translation & Profiles of All 13 NBA Champions"),
        DOM.p(
            "Seven-game playoff series strip away regular-season comfort through tailored traps, switching, and fatigue. Stratifying all $(ds["n_paired_playoff_teams"]) playoff teams into tertiles of regular-season #1 TOP (Table 7 & Figure 7) reveals a steep advancement gap:",
        ),
        data_table(
            ["RS Dominance Tertile", "Teams", "RS #1 TOP", "RS rORtg", "PO rORtg", "PO rORtg Delta", "Conf Finals%", "Title%"],
            tier_rows;
            caption = "Table 7: Regular-season vs. playoff offensive translation and advancement rates across $(ds["n_paired_playoff_teams"]) playoff teams.",
        ),
        DOM.p(
            "Although High-Dominance teams enter the postseason with the strongest regular-season rORtg ($(_poss_fmt_num(tier_high["rs_r_ortg_mean"]; signed = true))), their Conference Finals rate is just ",
            DOM.strong(_poss_fmt_pct(tier_high["conf_finals_rate"])),
            " and their Championship rate is ",
            DOM.strong(_poss_fmt_pct(tier_high["champion_rate"])),
            "—roughly half the Low-Dominance tier ($(_poss_fmt_pct(tier_low["conf_finals_rate"])) / $(_poss_fmt_pct(tier_low["champion_rate"]))). In full playoff LMMs controlling for RS ",
            tex("\\mathrm{rORtg}"),
            " and star ",
            tex("\\mathrm{PIE}_{\\max}"),
            " (Table 8), ",
            DOM.strong("among the tested style predictors, regular-season team passing is the sole metric that significantly associates with playoff offensive retention and wins"),
            ": +1 SD in RS passes corresponds to $(_poss_fmt_num(po_d_pass["estimate"]; signed = true)) rORtg retention ($(tex("p $(_poss_fmt_pval_eq(po_d_pass["p_value"]))"))) and $(_poss_fmt_num(po_w_pass["estimate"]; signed = true)) higher playoff wins ($(tex("p $(_poss_fmt_pval_eq(po_w_pass["p_value"]))"))).",
        ),
        data_table(
            ["RS Style Predictor (Controlling RS $(tex("\\mathrm{rORtg}")) & $(tex("\\mathrm{PIE}_{\\max}")) )", "PO rORtg Delta Est.", "p-value", "Playoff Wins Est.", "p-value"],
            po_lmm_rows;
            caption = "Table 8: Key regular-season style coefficients predicting playoff offensive retention ($(tex("\\Delta\\mathrm{rORtg}_{\\mathrm{PO}}"))) and playoff wins ($(tex("W_{\\mathrm{PO}}")), $(tex("n = $(ds["n_paired_playoff_teams"])"))).",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig7_playoff_translation"]);
            number = "Figure 7",
            title = "Playoff Translation: RS Ball Dominance vs. Offensive Retention and Advancement",
            caption = "Panel A plots RS primary handler TOP against playoff rORtg change (gold stars = Champions); Panel B shows RS-to-PO rORtg shifts and advancement rates by dominance tertile.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig8_concentration_vs_winning"]);
            number = "Figure 8",
            title = "Effective Ball-Handlers (1 / HHI) & Possession Concentration Across Playoff Rounds",
            caption = "Panel A shows regular-season win% peaking around 6–7 effective handlers (with starless extreme-dispersion teams dropping below 45%); Panel B shows Champions post the lowest mean HHI across all playoff rounds.",
        ),
        DOM.p(
            "Comparing all $(cvf["n_champions"]) NBA Champions (2014–2026) against the $(cvf["n_non_champion_playoff"]) non-champion playoff teams (Table 9) sharpens the picture:",
        ),
        DOM.p(
            "Champions average lower primary-handler TOP (",
            DOM.strong("$(_poss_fmt_num(cvf["champ_mean_top1_top_pg"])) vs. $(_poss_fmt_num(cvf["field_mean_top1_top_pg"])) min/g"),
            "), lower roster HHI ($(_poss_fmt_num(cvf["champ_mean_top_hhi"]; digits = 3)) vs. $(_poss_fmt_num(cvf["field_mean_top_hhi"]; digits = 3))), more passes ($(_poss_fmt_num(cvf["champ_mean_team_passes_pg"]; digits = 1)) vs. $(_poss_fmt_num(cvf["field_mean_team_passes_pg"]; digits = 1))/g), and actually ",
            DOM.strong("improve their relative offense by $(_poss_fmt_num(cvf["champ_mean_po_r_ortg_delta"]; signed = true)) pts/100 in the playoffs"),
            " (vs. $(_poss_fmt_num(cvf["field_mean_po_r_ortg_delta"]; signed = true)) for the field).",
        ),
        DOM.p(
            "Yet we must also note a recent shift: from 2014 to 2024, 10 of 11 Champions ranked at or below the 40th percentile in primary handler TOP (with only 2020 LeBron James at the 83rd percentile). Over the last two seasons, however, ",
            DOM.strong("2025 Oklahoma City (Shai Gilgeous-Alexander, 6.64 min, 73rd pctile)"),
            " and ",
            DOM.strong("2026 New York (Jalen Brunson, 8.00 min, 100th pctile, +6.45 playoff rORtg surge)"),
            " showed that high-usage guards with low turnover rates, strong midrange scoring, and modern five-out spacing can also succeed in the postseason. Across the 2014–2026 distribution, however, such paths remain less common and place demanding requirements on personnel and shooting.",
        ),
        data_table(
            ["Season", "Team", "Primary Handler", "RS TOP (Pctile)", "RS HHI", "RS Passes (Pctile)", "RS rORtg", "PO rORtg", "PO Delta"],
            champ_rows;
            caption = "Table 9: Possession concentration and playoff offensive profiles of all 13 NBA Champions (2014–2026).",
        ),
    ]

    sec8 = [
        DOM.h2("8. Limitations & Takeaways"),
        DOM.p(
            "This study is based on season-aggregated optical tracking data, and two statistical boundaries warrant note. First, seasonal tracking totals attribute traded players' full-season counts to their final team (affecting $(ds["n_rs_traded_top1"]) regular-season team leaders); while we scaled team totals by team minutes and verified that excluding traded-leader seasons preserves our regression results, play-by-play lineup tracking remains finer-grained. Second, time of possession (",
            tex("\\mathrm{TOP}"),
            ") aggregates clock duration without separating elite pick-and-roll advantage creation from stagnant dribbling—which is why pairing it with seconds per touch (",
            tex("\\mathrm{Sec/Touch}"),
            ") and passing volume is essential.",
        ),
        callout_box(
            "On-Court Synthesis: Why Five-Man Motion Is Usually More Effective—And How to Absorb On-Ball Core Strengths",
            [
                "The data does not endorse directionless passing without a threat: as Figure 8A shows, extreme ball dispersion without a primary advantage creator (right tail of 1/HHI) drops below 45% winning. In the historical sample, competitive offenses typically pair creation gravity with rapid, shared decision-making:",
                "1) A Jokić/Warriors-style multi-pass, off-ball movement attack tends to show stronger historical playoff resilience and title odds—provided passes are paired with real screening, cutting, and shooting pressure rather than passive perimeter swings;",
                "2) Even with a dominant on-ball star, the larger upside often comes not from holding the ball for eight seconds every trip, but from collapsing the shell and triggering quick 0.5-second reads so all five players attack the advantage.",
            ];
            kind = :verdict,
        ),
        DOM.div(
            "# Run unit tests, recompute 2014–2026 tracking models, and build the bilingual site:\n" *
                "julia --project=. -e 'using Pkg; Pkg.test()'\n" *
                "julia --project=articles articles/possession/run.jl\n" *
                "julia --project=site site/build.jl",
            ;
            class = "formula-box",
        ),
    ]

    return [
        hero,
        kpis,
        verdict,
        DOM.article(sec1..., sec2..., sec3..., sec4..., sec5..., sec6..., sec7..., sec8...),
    ]
end
