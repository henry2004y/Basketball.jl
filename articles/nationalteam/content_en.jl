# English article builder for Topic 5 (strictly synchronized with content_zh.jl):
# Chinese Men's National Basketball Team Selection & CBA-to-FIBA Translation

function _nt_en_pos(p::AbstractString)
    p == "Guard" && return "Guard"
    p == "Forward" && return "Forward"
    p == "Center" && return "Center"
    p == "All" && return "All Positions"
    return String(p)
end

function _nt_en_ev(e::AbstractString)
    e == "Major" && return "Major Tournaments"
    e == "Qualifier" && return "Qualifiers"
    e == "All" && return "All Events"
    return String(e)
end

function _nt_en_tier(t::AbstractString)
    startswith(t, "Tier 1") && return "Tier 1 (World / Oceania)"
    startswith(t, "Tier 2") && return "Tier 2 (Asia Contenders)"
    startswith(t, "Tier 3") && return "Tier 3 (Qualifier Lower)"
    return String(t)
end

function _nt_en_pval(v)
    isnothing(v) && return "—"
    x = Float64(v)
    x < 0.001 && return "< 0.001"
    return string(round(x; digits = 3))
end

function _nt_en_term(t::AbstractString)
    t == "z_vorp" && return "CBA Positional VORP (z-score)"
    t == "z_eff" && return "CBA Empirical Bayes EFF/40 (z-score)"
    t == "z_ppg" && return "CBA Points Per Game (z-score)"
    t == "has_prior_nt" && return "Prior National Team Experience (Yes vs. No)"
    t == "team_win_pct" && return "Club Regular-Season Win Percentage"
    t == "is_powerhouse" && return "Traditional Powerhouse Club Dummy"
    t == "age_c" && return "Age Centered (at 25 Years)"
    t == "age_c_sq" && return "Age Squared (Quadratic Term)"
    t == "team_import_usg_share" && return "Club Foreign-Import Usage Share"
    t == "position_group: Forward" && return "Position: Forward vs. Guard"
    t == "position_group: Center" && return "Position: Center vs. Guard"
    t == "(Intercept)" && return "Intercept"
    return String(t)
end

function _nt_en_comp(cslug::AbstractString, fallback::AbstractString)
    cslug == "fiba-basketball-world-cup-9472" && return "2019 World Cup"
    cslug == "fiba-asia-cup-2021-qualifiers-208126" && return "2021 Asia Cup Qualifiers"
    cslug == "fiba-olympic-qualifying-tournament-victoria-canada-208180" && return "2021 OQT (Victoria)"
    cslug == "fiba-basketball-world-cup-2023-asian-qualifiers-208423" && return "2023 WC Asian Qualifiers"
    cslug == "fiba-asia-cup-9554" && return "2022 Asia Cup"
    cslug == "fiba-basketball-world-cup-208182" && return "2023 World Cup"
    cslug == "fiba-asiacup-2025-qualifiers" && return "2025 Asia Cup Qualifiers"
    cslug == "fiba-asiacup-2025" && return "2025 Asia Cup"
    cslug == "fiba-basketball-world-cup-2027-asian-qualifiers" && return "2027 WC Asian Qualifiers"
    return String(fallback)
end

function _nt_en_rank(v)
    isnothing(v) && return "—"
    x = round(Float64(v); digits = 1)
    return isinteger(x) ? string(round(Int, x)) : string(x)
end

function _nt_en_find_coef(coefs, model::AbstractString, term::AbstractString)
    return _nt_find_by2(coefs, "model", model, "term", term)
end

function nationalteam_content_en(res::AbstractDict, fig_dir::AbstractString)
    ds = res["dataset"]
    audit = res["selection_audit"]
    pos_sum = audit["position_summary"]
    comp_sum = audit["competition_summary"]
    sens = audit["threshold_sensitivity"]
    snubs = audit["top_snubs"]
    unavail = audit["unavailable_stars"]
    reaches = audit["top_reaches"]

    smod = res["selection_models"]
    scoefs = smod["coefficients"]
    tmod = res["translation_models"]
    tiers = tmod["tier_summary"]
    slopes = tmod["skill_slopes"]
    tcoefs = tmod["coefficients"]

    cf = res["counterfactual_rosters"]
    cf_rows = cf["by_competition"]
    cases = res["case_studies"]
    nt_prof = cases["nt_profiles"]
    rec_snubs = cases["recurring_snubs"]
    non_cba = cases["non_cba_profiles"]
    latest_cba = cases["latest_cba_top15"]
    figs = res["figures"]

    # Key summary lookups (identical to content_zh.jl)
    maj_all = _nt_find_by2(pos_sum, "event_class", "Major", "position_group", "All")
    qual_all = _nt_find_by2(pos_sum, "event_class", "Qualifier", "position_group", "All")
    maj_g = _nt_find_by2(pos_sum, "event_class", "Major", "position_group", "Guard")
    maj_f = _nt_find_by2(pos_sum, "event_class", "Major", "position_group", "Forward")
    maj_c = _nt_find_by2(pos_sum, "event_class", "Major", "position_group", "Center")

    t1_row = _nt_find_by(tiers, "opponent_tier", "Tier 1: World / Oceania")
    t3_row = _nt_find_by(tiers, "opponent_tier", "Tier 3: Qualifier Lower")

    c_prior_all = _nt_en_find_coef(scoefs, "M2_Full_All", "has_prior_nt")
    c_prior_maj = _nt_en_find_coef(scoefs, "M2_Full_Major", "has_prior_nt")
    c_vorp_maj = _nt_en_find_coef(scoefs, "M2_Full_Major", "z_vorp")
    c_vorp_qual = _nt_en_find_coef(scoefs, "M2_Full_Qualifier", "z_vorp")
    c_win_all = _nt_en_find_coef(scoefs, "M2_Full_All", "team_win_pct")
    c_pwr_all = _nt_en_find_coef(scoefs, "M2_Full_All", "is_powerhouse")
    c_pwr_maj = _nt_en_find_coef(scoefs, "M2_Full_Major", "is_powerhouse")

    t_tier1_main = _nt_en_find_coef(tcoefs, "T1_EFF_Tier", "opponent_tier: Tier 1: World / Oceania")
    t_tier1_inter = _nt_en_find_coef(tcoefs, "T1_EFF_Tier", "cba_eff_c & opponent_tier: Tier 1: World / Oceania")
    t_ts_center = _nt_en_find_coef(tcoefs, "T2_TS_Crowding", "position_group: Center")

    wc23_row = _nt_find_by(comp_sum, "competition_slug", "fiba-basketball-world-cup-208182")

    s_trb = _nt_find_by2(slopes, "regime", "Tier 1: World / Oceania", "skill", "TRB / 40")
    s_ft = _nt_find_by2(slopes, "regime", "Tier 1: World / Oceania", "skill", "FT%")
    s_ast = _nt_find_by2(slopes, "regime", "Tier 1: World / Oceania", "skill", "AST / 40")
    s_fg3 = _nt_find_by2(slopes, "regime", "Tier 1: World / Oceania", "skill", "3P%")
    s_fg3_t3 = _nt_find_by2(slopes, "regime", "Tier 3: Qualifier Lower", "skill", "3P%")

    oqt21_cf = _nt_find_by(cf_rows, "competition_slug", "fiba-olympic-qualifying-tournament-victoria-canada-208180")
    wc23_cf = _nt_find_by(cf_rows, "competition_slug", "fiba-basketball-world-cup-208182")
    ac25_cf = _nt_find_by(cf_rows, "competition_slug", "fiba-asiacup-2025")

    hjq_prof = _nt_find_by(nt_prof, "canonical_id", "hu-jinqiu")
    wjj_prof = _nt_find_by2(non_cba, "canonical_id", "wang-junjie", "competition_name", "2025 FIBA Asia Cup")
    snub_zn = _nt_find_by(snubs, "canonical_id", "zhang-ning")
    snub_ys = _nt_find_by(snubs, "canonical_id", "yuan-shuai")
    rec_thl = _nt_find_by(rec_snubs, "canonical_id", "tao-hanlin")
    rec_jyx = _nt_find_by(rec_snubs, "canonical_id", "jiang-yuxing")

    # Hero block
    hero = DOM.section(
        DOM.span("Topic 05 · National Team Selection & League Translation"; class = "topic-badge"),
        DOM.h1("Did Team China Pick the Best Domestic CBA Players?"; class = "article-title"),
        DOM.p(
            "An empirical audit of positional selection deviations, incumbency inertia, and the CBA-to-FIBA efficiency drop-off across eight CBA seasons (2018–19 to 2025–26) and all nine official FIBA senior men's competitions involving China (2019–2026).";
            class = "article-subtitle",
        ),
        DOM.div(
            string(
                "Coverage: CBA ",
                ds["cba_seasons_min"],
                "–",
                ds["cba_seasons_max"],
                " (",
                _nt_fmt_int(ds["n_cba_domestic_rows"]),
                " PRC player-seasons / ",
                _nt_fmt_int(ds["n_cba_unique_domestic_players"]),
                " domestic players) × ",
                ds["n_fiba_competitions"],
                " FIBA competitions (",
                ds["n_fiba_games"],
                " games, ",
                ds["n_fiba_wins"],
                "W–",
                ds["n_fiba_losses"],
                "L)",
            );
            class = "article-meta",
        );
        class = "hero",
    )

    kpis = kpi_grid([
        (
            label = "Major Top-5 CBA Selection Rate",
            value = _nt_fmt_pct(maj_all["top5_vorp_avail_hit"]),
            note = string(
                "Median selected CBA positional VORP rank of ",
                _nt_fmt_int(maj_all["median_rank_vorp"]),
                " in Majors (vs. ",
                _nt_fmt_pct(qual_all["top5_vorp_avail_hit"]),
                " in Qualifiers)",
            ),
        ),
        (
            label = "Prior National Team Tenure Odds Ratio",
            value = string(_nt_fmt_num(c_prior_maj["odds_ratio"]; digits = 2), "×"),
            note = string(
                "Selection odds multiplier in Majors holding performance & age fixed (95% CI: ",
                _nt_fmt_num(c_prior_maj["or_ci_low"]; digits = 2),
                "–",
                _nt_fmt_num(c_prior_maj["or_ci_high"]; digits = 2),
                ", p ",
                _nt_en_pval(c_prior_maj["p_value"]),
                ")",
            ),
        ),
        (
            label = "Tier-1 World Efficiency Gap",
            value = string(
                _nt_fmt_num(
                    Float64(t1_row["fiba_eff_per40"]) - Float64(t1_row["cba_eff_per40"]);
                    digits = 2,
                    signed = true,
                ),
                " EFF/40",
            ),
            note = string(
                "Drops from ",
                _nt_fmt_num(t1_row["cba_eff_per40"]; digits = 2),
                " in CBA to ",
                _nt_fmt_num(t1_row["fiba_eff_per40"]; digits = 2),
                " against Tier-1 contenders (China win rate ",
                _nt_fmt_pct(t1_row["win_pct"]),
                ")",
            ),
        ),
        (
            label = "Optimal CBA Roster Efficiency Gain",
            value = string(_nt_fmt_num(cf["major_mean_selection_gap_eff40"]; digits = 2, signed = true), " EFF/40"),
            note = string(
                "Mean roster overlap ",
                _nt_fmt_pct(cf["mean_roster_overlap_pct"]),
                ", yet optimal domestic swaps barely dent the ",
                _nt_fmt_num(Float64(t1_row["cba_eff_per40"]) - Float64(t1_row["fiba_eff_per40"]); digits = 1),
                " Tier-1 gap",
            ),
        ),
    ])

    verdict = callout_box(
        "Executive Verdict: Selection Data Matches Fan Skepticism — Yet Domestic Swaps Face Structural Limits",
        [
            string(
                "1. Selection noticeably deviates from domestic CBA meritocracy — heavily concentrated on the perimeter:",
                " Across the five Major tournaments (2019 & 2023 World Cups, 2021 Victoria OQT, 2022 & 2025 Asia Cups), only ",
                _nt_fmt_pct(maj_all["top5_vorp_avail_hit"]),
                " of healthy, available CBA top-5 positional leaders made the final roster. Coverage is relatively faithful at Center (",
                _nt_fmt_pct(maj_c["top5_vorp_avail_hit"]),
                " top-5 selection rate, median CBA rank ",
                _nt_en_rank(maj_c["median_rank_vorp"]),
                "), but falls sharply for Guards (",
                _nt_fmt_pct(maj_g["top5_vorp_avail_hit"]),
                ", median rank ",
                _nt_en_rank(maj_g["median_rank_vorp"]),
                ") and Forwards (",
                _nt_fmt_pct(maj_f["top5_vorp_avail_hit"]),
                ", median rank ",
                _nt_en_rank(maj_f["median_rank_vorp"]),
                "). Even after separating documented injuries and overseas assignments for Yi Jianlian, Guo Ailun, Hu Jinqiu, and Zhou Qi, numerous healthy domestic performers were omitted despite strong league production.",
            ),
            string(
                "2. Perceived 'club favoritism' reflects incumbency inertia plus winning-team prestige rather than club nameplates:",
                " Adding team records and national-team history substantially improves how accurately the model distinguishes selected from omitted players. In Majors, prior national-team tenure carries an odds ratio of ",
                _nt_fmt_num(c_prior_maj["odds_ratio"]; digits = 2),
                "× (p ",
                _nt_en_pval(c_prior_maj["p_value"]),
                ") alongside strong club winning-percentage effects (p ",
                _nt_en_pval(c_win_all["p_value"]),
                "). Meanwhile, domestic CBA VORP—strongly predictive in Qualifiers (",
                _nt_fmt_num(c_vorp_qual["odds_ratio"]; digits = 2),
                "×, p ",
                _nt_en_pval(c_vorp_qual["p_value"]),
                ")—loses conventional statistical significance in Major tournaments (",
                _nt_fmt_num(c_vorp_maj["odds_ratio"]; digits = 2),
                "×, p = ",
                _nt_en_pval(c_vorp_maj["p_value"]),
                "), while the label for belonging to one of the traditional powerhouse clubs has no independent effect once win rate and prior caps are controlled (p = ",
                _nt_en_pval(c_pwr_maj["p_value"]),
                ").",
            ),
            string(
                "3. Optimal-roster simulations show domestic swaps raise Asia/Qualifier floors, not World ceilings:",
                " Against Tier-1 World/Oceania opponents (average FIBA rank ",
                _nt_fmt_num(t1_row["avg_opp_rank"]; digits = 1),
                "), Team China suffers a ",
                _nt_fmt_num(Float64(t1_row["cba_eff_per40"]) - Float64(t1_row["fiba_eff_per40"]); digits = 2),
                " EFF/40 drop (",
                _nt_fmt_num(t1_row["cba_eff_per40"]; digits = 2),
                " CBA vs. ",
                _nt_fmt_num(t1_row["fiba_eff_per40"]; digits = 2),
                " FIBA), a ",
                _nt_fmt_num(100.0 * (Float64(t1_row["cba_ts_pct"]) - Float64(t1_row["fiba_ts_pct"])); digits = 1),
                "-percentage-point slide in true shooting, and virtually zero correlation between players' CBA 3-point percentage and their Tier-1 FIBA 3-point percentage (r = ",
                _nt_fmt_num(s_fg3["pearson_r"]; digits = 3),
                ", ",
                _nt_fmt_num(s_fg3["delta_pct"]; digits = 1, signed = true),
                "% relative drop). Replacing every omitted player with the highest-ranked healthy domestic snub adds only ",
                _nt_fmt_num(cf["major_mean_selection_gap_eff40"]; digits = 2, signed = true),
                " projected EFF/40 under Tier-1 intensity—worthwhile for fairness and Asian competition, but far short of closing a nearly 8-point league-intensity chasm.",
            ),
        ];
        kind = :verdict,
    )

    sens_table_rows = [
        [
            string(round(Int, Float64(r["min_minutes"])), " min"),
            _nt_fmt_int(r["n_pool_all"]),
            _nt_fmt_pct(r["all_top5_avail_hit"]),
            _nt_fmt_num(r["all_median_rank"]; digits = 1),
            _nt_fmt_pct(r["major_top5_avail_hit"]),
            _nt_fmt_num(r["major_median_rank"]; digits = 1),
        ] for r in sens
    ]

    # Section 1
    sec1 = [
        DOM.h2("1. Data Engineering, Confounders & Metric Framework"),
        DOM.p(
            string(
                "Evaluating whether China's national team selected the best CBA players requires separating domestic productivity from playing-time distortions, foreign-import ball dominance, injuries, and non-CBA eligibility pathways. We combine two independent official pipelines: eight CBA regular seasons (",
                ds["cba_seasons_min"],
                "–",
                ds["cba_seasons_max"],
                ") covering ",
                _nt_fmt_int(ds["n_cba_raw_rows"]),
                " player-season lines and ",
                _nt_fmt_int(ds["n_cba_teams_seasons"]),
                " team records—enriched by parsing the official CBA league player registry for Chinese names, birth years, registered positions, and association status—and all ",
                ds["n_fiba_competitions"],
                " official senior men's FIBA competitions involving China from 2019 to 2026 (",
                ds["n_fiba_games"],
                " completed games and ",
                _nt_fmt_int(ds["n_fiba_player_games"]),
                " active player-game box scores).",
            ),
        ),
        DOM.p(
            string(
                "Four confounder controls govern every downstream model: (1) filtering out all foreign imports and TPE/HKG/MAC players yields ",
                _nt_fmt_int(ds["n_cba_unique_domestic_players"]),
                " PRC-eligible domestic players (",
                _nt_fmt_int(ds["n_cba_domestic_rows"]),
                " rows, ",
                _nt_fmt_int(ds["n_cba_qualified_rows"]),
                " meeting ≥ 15 games and ≥ 300 minutes); (2) grouping players into Guard / Forward / Center while retaining 5-position metadata avoids double-counting hybrid wings; (3) stratifying Non-CBA national team contributors—naturalized forward Kyle Anderson (2023 World Cup) and NCAA forward Wang Junjie (2025 Asia Cup & 2027 WC Qualifiers)—into a separate pathway track while resolving same-name collisions with domestic CBA guards; and (4) flagging documented major injuries, retirements, NBA workouts, and Tokyo 3x3 Olympic duties (such as Hu Jinqiu in 2021 and his 2022 ruptured spleen) to isolate genuine statistical snubs. Across all 139 active CBA-pathway player-competitions in FIBA play, our audited crosswalk achieves a ",
                _nt_fmt_pct(ds["crosswalk_match_rate"]; digits = 1),
                " match rate.",
            ),
        ),
        DOM.p(
            string(
                "Within each CBA season and position group, we evaluate both rate quality and total volume via Empirical Bayes shrinkage of per-40 FIBA-formula efficiency ",
                tex("\\mathrm{EFF}/40"),
                " into positional z-scores ",
                tex("z_{\\mathrm{EB}}"),
                ", and domestic Value Over Replacement Player ",
                tex("\\mathrm{VORP}_{\\mathrm{dom}}"),
                " benchmarked against the positional 40th–75th minute-tier baseline:",
            ),
        ),
        tex_block(
            "\\mathrm{EFF}_{i,s} = \\mathrm{PTS} + \\mathrm{TRB} + \\mathrm{AST} + \\mathrm{STL} + \\mathrm{BLK} - \\mathrm{TOV} - (\\mathrm{FGA} - \\mathrm{FGM}) - (\\mathrm{FTA} - \\mathrm{FTM})",
        ),
        tex_block(
            "z_{\\mathrm{EB},i,s} = \\frac{\\hat{e}^{\\mathrm{EB}}_{i,s} - \\mu_{p,s}}{\\sigma_{p,s}}, \\qquad \\hat{e}^{\\mathrm{EB}}_{i,s} = \\frac{M_{i,s}}{M_{i,s} + M_0}\\cdot \\mathrm{EFF}/40_{i,s} + \\frac{M_0}{M_{i,s} + M_0}\\mu_{p,s}",
        ),
        tex_block(
            "\\mathrm{VORP}_{\\mathrm{dom},i,s} = \\frac{M_{i,s}}{40} \\cdot \\left(\\hat{e}^{\\mathrm{EB}}_{i,s} - e^{\\mathrm{repl}}_{p,s}\\right)",
        ),
        DOM.p("Each symbol in the three equations is defined below:"),
        DOM.ul(
            DOM.li(string(tex("\\mathrm{EFF}_{i,s}"), ": FIBA-formula total efficiency for player ", tex("i"), " in CBA season ", tex("s"), ";")),
            DOM.li(string(tex("\\mathrm{PTS}"), ": total points;")),
            DOM.li(string(tex("\\mathrm{TRB}"), ": total rebounds;")),
            DOM.li(string(tex("\\mathrm{AST}"), ": total assists;")),
            DOM.li(string(tex("\\mathrm{STL}"), ": total steals;")),
            DOM.li(string(tex("\\mathrm{BLK}"), ": total blocks;")),
            DOM.li(string(tex("\\mathrm{TOV}"), ": total turnovers;")),
            DOM.li(string(tex("\\mathrm{FGA}"), " and ", tex("\\mathrm{FGM}"), ": field-goal attempts and makes, so ", tex("\\mathrm{FGA}-\\mathrm{FGM}"), " gives missed field goals;")),
            DOM.li(string(tex("\\mathrm{FTA}"), " and ", tex("\\mathrm{FTM}"), ": free-throw attempts and makes, so ", tex("\\mathrm{FTA}-\\mathrm{FTM}"), " gives missed free throws;")),
            DOM.li(string(tex("M_{i,s}"), ": total CBA minutes played by player ", tex("i"), " in season ", tex("s"), ";")),
            DOM.li(string(tex("\\mathrm{EFF}/40_{i,s}"), ": raw per-40-minute efficiency rate (", tex("40 \\cdot \\mathrm{EFF}_{i,s} / M_{i,s}"), ");")),
            DOM.li(string(tex("M_0 = 240"), " minutes: Empirical Bayes prior weight shrinking low-minute samples toward the positional mean;")),
            DOM.li(string(tex("\\mu_{p,s}"), " and ", tex("\\sigma_{p,s}"), ": mean and standard deviation of per-40 efficiency among qualified domestic players in position group ", tex("p"), " and season ", tex("s"), ";")),
            DOM.li(string(tex("\\hat{e}^{\\mathrm{EB}}_{i,s}"), ": Empirical Bayes shrunk per-40 efficiency estimate;")),
            DOM.li(string(tex("z_{\\mathrm{EB},i,s}"), ": positional z-score measuring standard deviations above or below positional peers;")),
            DOM.li(string(tex("e^{\\mathrm{repl}}_{p,s}"), ": positional replacement baseline (average per-40 efficiency of players in the 40th–75th minute tier);")),
            DOM.li(string(tex("M_{i,s}/40"), ": equivalent 40-minute games played across the season;")),
            DOM.li(string(tex("\\mathrm{VORP}_{\\mathrm{dom},i,s}"), ": cumulative domestic value produced above a replacement-level rotation player.")),
        ),
        DOM.p(
            "Each FIBA tournament is paired strictly with its preceding or concurrent completed CBA season to prevent look-ahead bias. Table 1 confirms that varying the qualification floor between 200 and 500 minutes leaves overall top-5 selection rates virtually unchanged.",
        ),
        data_table(
            ["Minute Threshold", "Panel Rows", "Overall Top-5 Avail. Sel.", "Overall Median Rank", "Major Top-5 Avail. Sel.", "Major Median Rank"],
            sens_table_rows;
            caption = "Table 1: Sensitivity of positional selection coverage metrics across CBA qualification thresholds (baseline: ≥ 15 games, ≥ 300 min).",
        ),
    ]

    # Section 2
    pos_table_rows = [
        [
            _nt_en_ev(r["event_class"]),
            _nt_en_pos(r["position_group"]),
            _nt_fmt_int(r["n_pool"]),
            _nt_fmt_int(r["n_selected"]),
            _nt_fmt_num(r["median_rank_vorp"]; digits = 1),
            _nt_fmt_num(r["median_rank_eff"]; digits = 1),
            _nt_fmt_pct(r["top5_vorp_avail_hit"]),
            _nt_fmt_pct(r["top8_vorp_avail_hit"]),
        ] for r in pos_sum
    ]

    sec2 = [
        DOM.h2("2. Positional Selection Audit: Well-Aligned at Center, Skewed on the Perimeter"),
        DOM.p(
            string(
                "Breaking down all ",
                _nt_fmt_int(ds["n_selection_panel_rows"]),
                " qualified player-competition records exposes a clear positional asymmetry. In Major tournaments, Center selections closely track CBA production: selected bigs carry a median positional ",
                tex("\\mathrm{VORP}_{\\mathrm{dom}}"),
                " rank of ",
                _nt_en_rank(maj_c["median_rank_vorp"]),
                ", capturing ",
                _nt_fmt_pct(maj_c["top5_vorp_avail_hit"]),
                " of available top-5 CBA centers (",
                _nt_fmt_pct(_nt_find_by2(pos_sum, "event_class", "All", "position_group", "Center")["top5_vorp_avail_hit"]),
                " across all events). Consistent with fans' everyday consensus—where Center spots rarely spark major controversy—the data also show big-man selection aligns closely with domestic league output.",
            ),
        ),
        DOM.p(
            string(
                "By contrast, Guards and Forwards exhibit severe omission of statistical leaders during Major events. Selected Guards slip to a median positional VORP rank of ",
                _nt_en_rank(maj_g["median_rank_vorp"]),
                " with a ",
                _nt_fmt_pct(maj_g["top5_vorp_avail_hit"]),
                " available top-5 selection rate, while Forwards drop to a median rank of ",
                _nt_en_rank(maj_f["median_rank_vorp"]),
                " and just ",
                _nt_fmt_pct(maj_f["top5_vorp_avail_hit"]),
                " top-5 selection coverage. Meanwhile, Qualifier windows reach ",
                _nt_fmt_pct(qual_all["top5_vorp_avail_hit"]),
                " overall—revealing a two-tier selection regime where high-scoring CBA breakouts get auditioned in Qualifiers before coaches revert to smaller, familiar circles under tournament pressure.",
            ),
        ),
        data_table(
            ["Event Class", "Position Group", "Pool Size", "Selected", "Median VORP Rank", "Median EB-EFF Rank", "Top-5 Avail. Sel.", "Top-8 Avail. Sel."],
            pos_table_rows;
            caption = "Table 2: Within-position CBA rank coverage of China National Team selections (2019–2026).",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig1"]);
            number = "Figure 1",
            title = "Distribution of Selected National Team Players Across CBA Positional VORP Ranks",
            caption = "Dashed vertical lines mark the domestic Top-5 threshold. Center selections cluster tightly at the elite left tail, whereas Major-tournament Guard and Forward distributions exhibit heavy right tails.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig2"]);
            number = "Figure 2",
            title = "Predicted National Team Selection Probability by CBA Value and Prior NT Tenure",
            caption = "Predictions from logistic model M2 holding age, club win%, and import usage share at sample means across standardized CBA within-season VORP. The strongest statistical association is prior national-team experience (solid curves vs. dashed curves), while powerhouse vs. non-powerhouse club curves nearly overlap once win% is controlled.",
        ),
    ]

    # Section 3
    coef_table_rows = Any[]
    for term_key in (
        "has_prior_nt",
        "team_win_pct",
        "z_vorp",
        "z_eff",
        "is_powerhouse",
        "team_import_usg_share",
        "age_c",
        "age_c_sq",
        "position_group: Forward",
        "position_group: Center",
    )
        ra = _nt_en_find_coef(scoefs, "M2_Full_All", term_key)
        rm = _nt_en_find_coef(scoefs, "M2_Full_Major", term_key)
        rq = _nt_en_find_coef(scoefs, "M2_Full_Qualifier", term_key)
        push!(
            coef_table_rows,
            [
                _nt_en_term(term_key),
                string(_nt_fmt_ci_or(ra["odds_ratio"], ra["or_ci_low"], ra["or_ci_high"]), " (p=", _nt_en_pval(ra["p_value"]), ")"),
                string(_nt_fmt_ci_or(rm["odds_ratio"], rm["or_ci_low"], rm["or_ci_high"]), " (p=", _nt_en_pval(rm["p_value"]), ")"),
                string(_nt_fmt_ci_or(rq["odds_ratio"], rq["or_ci_low"], rq["or_ci_high"]), " (p=", _nt_en_pval(rq["p_value"]), ")"),
            ],
        )
    end

    sec3 = [
        DOM.h2("3. What Drives Selection? Incumbency Inertia vs. Club Prestige"),
        DOM.p(
            string(
                "To adjudicate competing explanations—pure meritocracy versus veteran lock-in, powerhouse bias, or foreign-import usage crowding—we compare a performance-only logistic baseline ",
                tex("M_1"),
                " (",
                tex("z_{\\mathrm{VORP}},\\ z_{\\mathrm{EB}},\\ z_{\\mathrm{PPG}}"),
                ", position) against full structural model ",
                tex("M_2"),
                " adding prior national-team tenure ",
                tex("\\mathbb{I}_{\\mathrm{prior}}"),
                ", club regular-season win percentage ",
                tex("W_{\\mathrm{team}}"),
                ", traditional powerhouse club indicator ",
                tex("\\mathbb{I}_{\\mathrm{pwr}}"),
                ", team foreign-import usage share ",
                tex("U_{\\mathrm{imp}}"),
                ", and quadratic age:",
            ),
        ),
        tex_block(
            "\\operatorname{logit}\\Pr(\\text{Selected}_{i,t} = 1) = \\beta_0 + \\beta_1 z_{\\mathrm{VORP}} + \\beta_2 z_{\\mathrm{EB}} + \\gamma_1 \\mathbb{I}_{\\mathrm{prior}} + \\gamma_2 W_{\\mathrm{team}} + \\gamma_3 \\mathbb{I}_{\\mathrm{pwr}} + \\gamma_4 U_{\\mathrm{imp}} + \\theta_1 (\\mathrm{Age}-25) + \\theta_2 (\\mathrm{Age}-25)^2 + \\alpha_{p}",
        ),
        DOM.p(
            string(
                "We evaluate model discrimination using ROC-AUC (the area under the receiver operating characteristic curve, spanning 0.5 for random guessing to 1.0 for perfect separation between selected and omitted players). Adding non-performance predictors lifts ROC-AUC from ",
                _nt_fmt_num(smod["auc_m1_all"]; digits = 3),
                " to ",
                _nt_fmt_num(smod["auc_m2_all"]; digits = 3),
                " overall; the Major-tournament and Qualifier sub-samples round identically to ",
                _nt_fmt_num(smod["auc_m2_major"]; digits = 3),
                " and ",
                _nt_fmt_num(smod["auc_m2_qualifier"]; digits = 3),
                ", showing virtually equal overall predictability even though the dominant selection drivers shift sharply between event types. Two structural patterns stand out:",
            ),
        ),
        DOM.p(
            string(
                "First, prior national-team tenure is the strongest statistical predictor in the model: holding CBA output, efficiency, age, and club record fixed, previously capped players carry ",
                _nt_fmt_num(c_prior_all["odds_ratio"]; digits = 2),
                "× higher selection odds overall (p ",
                _nt_en_pval(c_prior_all["p_value"]),
                "), rising to ",
                _nt_fmt_num(c_prior_maj["odds_ratio"]; digits = 2),
                "× in Major tournaments (p ",
                _nt_en_pval(c_prior_maj["p_value"]),
                "). Second, while domestic VORP strongly predicts Qualifier selection (",
                _nt_fmt_num(c_vorp_qual["odds_ratio"]; digits = 2),
                "×, p ",
                _nt_en_pval(c_vorp_qual["p_value"]),
                "), its independent effect fades in Majors (",
                _nt_fmt_num(c_vorp_maj["odds_ratio"]; digits = 2),
                "×, p = ",
                _nt_en_pval(c_vorp_maj["p_value"]),
                ") once incumbency and club win percentage (p ",
                _nt_en_pval(c_win_all["p_value"]),
                ") enter. Conversely, when comparing players from clubs with similar win rates and identical prior national-team tenure, wearing one of the five traditional powerhouse jerseys adds no extra statistical boost (all-event OR = ",
                _nt_fmt_num(c_pwr_all["odds_ratio"]; digits = 2),
                ", p = ",
                _nt_en_pval(c_pwr_all["p_value"]),
                "; Majors p = ",
                _nt_en_pval(c_pwr_maj["p_value"]),
                "). In plain terms, perceived big-club favoritism reflects the combined prestige of high regular-season team win rates and incumbent national-team familiarity rather than franchise nameplates alone. Club foreign-import usage share (averaging ",
                _nt_fmt_pct(ds["mean_import_usg_share"]; digits = 1),
                ") shows no statistically significant penalty on domestic candidates.",
            ),
        ),
        data_table(
            ["Predictor", "All Events OR (95% CI, p)", "Major Tournaments OR (95% CI, p)", "Qualifiers OR (95% CI, p)"],
            coef_table_rows;
            caption = string(
                "Table 3: Full logistic regression odds ratios on available PRC pool (n = ",
                _nt_fmt_int(smod["n_m2_all"]),
                ", selected = ",
                _nt_fmt_int(smod["n_pos_m2_all"]),
                ").",
            ),
        ),
        DOM.p(
            "Figure 3 compares these predictors on the log-odds coefficient scale (where the odds ratio in Table 3 equals e raised to the coefficient). Zero (vertical dashed line) denotes no effect: points to the right raise selection probability, points to the left lower it, and any horizontal 95% confidence interval crossing zero is statistically indistinguishable from chance. Because CBA Club Win % is coded on a 0–1 proportion scale, a +10% (+0.10) win-rate difference corresponds to one-tenth of the plotted coefficient.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig3"]);
            number = "Figure 3",
            title = "Selection Driver Forest Plot: Prior Tenure & Club Win Rate vs. CBA Production",
            caption = "Log-odds coefficients (0 = no effect; 95% CI crossing 0 is insignificant). Prior NT tenure and club win % show the clearest positive associations in Major selections, while CBA VORP loses statistical significance.",
        ),
    ]

    # Section 4
    unavail_rows = [
        [
            string(r["player_name"], " (", r["player_name_zh"], ")"),
            _nt_en_comp(r["competition_slug"], r["competition_name"]),
            _nt_en_pos(r["position_group"]),
            string("#", Int(round(Float64(r["rank_vorp"])))),
            _nt_fmt_num(r["vorp_dom"]; digits = 1),
            r["unavailability_note"],
        ] for r in first(unavail, min(10, length(unavail)))
    ]

    snub_rows = [
        [
            string(r["player_name"], " (", r["player_name_zh"], ")"),
            _nt_en_comp(r["competition_slug"], r["competition_name"]),
            _nt_en_pos(r["position_group"]),
            r["team_name"],
            string("#", Int(round(Float64(r["rank_vorp"]))), " VORP / #", Int(round(Float64(r["rank_eff"]))), " Eff"),
            _nt_fmt_num(r["ppg"]; digits = 1),
            _nt_fmt_pct(r["ts_pct"]),
            _nt_fmt_num(r["vorp_dom"]; digits = 1),
        ] for r in first(snubs, min(10, length(snubs)))
    ]

    reach_rows = [
        [
            string(r["player_name"], " (", r["player_name_zh"], ")"),
            _nt_en_comp(r["competition_slug"], r["competition_name"]),
            _nt_en_pos(r["position_group"]),
            r["team_name"],
            string("#", Int(round(Float64(r["rank_vorp"])))),
            _nt_fmt_num(r["eff_per40"]; digits = 1),
            _nt_fmt_num(r["pos_z_eff"]; digits = 2, signed = true),
            _nt_fmt_num(r["fiba_minutes"]; digits = 1),
        ] for r in first(reaches, min(8, length(reaches)))
    ]

    sec4 = [
        DOM.h2("4. Separating Documented Unavailability from Genuine Statistical Snubs"),
        DOM.p(
            "Major injuries and external tournament conflicts must also be separated explicitly in this analysis. Table 4 isolates elite CBA leaders excluded due to documented medical, NBA, retirement, or 3x3 Olympic obligations—from Han Dejun (2019 elbow fracture), Hu Jinqiu (2021 Tokyo 3x3 assignment; 2022 ruptured spleen), and Guo Ailun (recurrent foot and leg injuries) to the wave of simultaneous injuries and NBA commitments hitting China's 2025 Asia Cup pool.",
        ),
        data_table(
            ["Player", "Competition", "Pos.", "CBA VORP Rank", "VORP", "Documented Reason"],
            unavail_rows;
            caption = "Table 4: Top CBA performers absent due to documented injury, 3x3 Olympic duty, retirement, or NBA prep.",
        ),
        DOM.p(
            string(
                "Once those constraints are cleared, Table 5 and Figure 4 still reveal high-impact healthy exclusions: Zhang Ning led all CBA guards in 2023 World Cup cycle VORP (#",
                Int(round(Float64(snub_zn["rank_vorp"]))),
                ", ",
                _nt_fmt_num(snub_zn["ppg"]; digits = 1),
                " PPG on ",
                _nt_fmt_pct(snub_zn["ts_pct"]),
                " TS%) yet missed the squad; elite perimeter shooter Yuan Shuai (",
                _nt_fmt_num(snub_ys["ppg"]; digits = 1),
                " PPG, ",
                _nt_fmt_pct(snub_ys["fg3_pct"]),
                " 3P%) topped the 2025 ACQ guard board; Shanghai wings Li Tianrong and Li Hongquan paced Major 2025 Asia Cup metrics; and workhorses Tao Hanlin (",
                Int(round(Float64(rec_thl["n_snub_windows"]))),
                " snubbed windows) and Jiang Yuxing (",
                Int(round(Float64(rec_jyx["n_snub_windows"]))),
                " windows) repeatedly missed cuts while coaches opted for low-rank defensive specialists or familiar veterans (Table 6).",
            ),
        ),
        figure_block(
            joinpath(fig_dir, figs["fig4"]);
            number = "Figure 4",
            title = "Positional Selection Quadrant Map Across Major Tournaments",
            caption = "Gold triangles indicate documented injured/unavailable stars; orange diamonds mark healthy top-6 positional snubs; blue circles show actual selections.",
        ),
        data_table(
            ["Player", "Competition", "Pos.", "Club", "CBA Rank", "PPG", "TS%", "VORP"],
            snub_rows;
            caption = "Table 5: Highest-VORP healthy, available domestic CBA stars omitted from final FIBA rosters.",
        ),
        data_table(
            ["Player", "Competition", "Pos.", "Club", "VORP Rank", "CBA EFF/40", "Pos. z", "FIBA Mins"],
            reach_rows;
            caption = "Table 6: Lowest-ranked CBA domestic selections chosen for FIBA competitions (statistical reaches).",
        ),
    ]

    # Section 5
    tier_table_rows = [
        [
            _nt_en_tier(r["opponent_tier"]),
            string(Int(round(Float64(r["n_games"]))), " g / ", Int(round(Float64(r["n_player_games"]))), " p-g"),
            _nt_fmt_num(r["avg_opp_rank"]; digits = 1),
            _nt_fmt_pct(r["win_pct"]),
            _nt_fmt_num(r["avg_margin"]; digits = 1, signed = true),
            _nt_fmt_num(r["cba_eff_per40"]; digits = 2),
            _nt_fmt_num(r["fiba_eff_per40"]; digits = 2),
            _nt_fmt_num(Float64(r["fiba_eff_per40"]) - Float64(r["cba_eff_per40"]); digits = 2, signed = true),
            string(_nt_fmt_pct(r["cba_ts_pct"]), " → ", _nt_fmt_pct(r["fiba_ts_pct"])),
        ] for r in tiers
    ]

    slope_rows = [
        [
            r["skill"],
            _nt_fmt_num(r["cba_mean"]; digits = 2),
            _nt_fmt_num(r["fiba_mean"]; digits = 2),
            string(_nt_fmt_num(r["delta_pct"]; digits = 1, signed = true), "%"),
            _nt_fmt_num(r["slope"]; digits = 2),
            _nt_fmt_num(r["pearson_r"]; digits = 2),
            _nt_en_pval(r["p_value"]),
        ] for r in filter(x -> x["regime"] == "Tier 1: World / Oceania", slopes)
    ]

    sec5 = [
        DOM.h2("5. CBA-to-FIBA Translation & Tier-1 Efficiency Drop-Off"),
        DOM.p(
            "Whether selecting better CBA stars would transform international outcomes depends on how domestic production survives FIBA defensive pressure. Matching active player-games (excluding sub-8-minute stints) to each player's preceding CBA baseline, we fit linear mixed-effects translation models with player and competition random intercepts:",
        ),
        tex_block(
            "Y^{\\mathrm{FIBA}}_{i,g} = \\alpha_0 + \\beta_1 (\\mathrm{EFF}/40^{\\mathrm{CBA}}_{i,s} - \\bar{e}) + \\sum_{k\\in\\{\\mathrm{T2},\\mathrm{T1}\\}} \\delta_k \\mathbb{I}_{\\mathrm{tier}=k} + \\sum_{k\\in\\{\\mathrm{T2},\\mathrm{T1}\\}} \\lambda_k (\\mathrm{EFF}/40^{\\mathrm{CBA}}_{i,s} - \\bar{e})\\mathbb{I}_{\\mathrm{tier}=k} + \\alpha_{\\mathrm{pos}} + u_i + v_c + \\varepsilon_{i,g}",
        ),
        DOM.p(
            string(
                "Here ",
                tex("Y^{\\mathrm{FIBA}}_{i,g}"),
                " is player ",
                tex("i"),
                "'s FIBA game-level outcome (EFF/40 or TS% in game ",
                tex("g"),
                "); ",
                tex("\\mathrm{EFF}/40^{\\mathrm{CBA}}_{i,s} - \\bar{e}"),
                " is the mean-centered domestic CBA baseline with Tier-3 slope ",
                tex("\\beta_1"),
                "; ",
                tex("\\mathbb{I}_{\\mathrm{tier}=k}"),
                " indicates Tier-2 Asia contenders (",
                tex("\\mathrm{T2}"),
                ") and Tier-1 World/Oceania contenders (",
                tex("\\mathrm{T1}"),
                "), capturing level shifts via ",
                tex("\\delta_k"),
                " and slope compression via interaction terms ",
                tex("\\lambda_k"),
                "; ",
                tex("\\alpha_{\\mathrm{pos}}"),
                " controls for Guard/Forward/Center differences; ",
                tex("u_i"),
                " and ",
                tex("v_c"),
                " are player and competition random intercepts; and ",
                tex("\\varepsilon_{i,g}"),
                " is the game-level residual.",
            ),
        ),
        DOM.p(
            string(
                "Table 7 and Figure 5 expose a sharp non-linear drop-off. Against Tier-3 Qualifier lower-ranked teams (mean rank ",
                _nt_fmt_num(t3_row["avg_opp_rank"]; digits = 1),
                "), China won ",
                _nt_fmt_pct(t3_row["win_pct"]),
                " by ",
                _nt_fmt_num(t3_row["avg_margin"]; digits = 1, signed = true),
                " points per game, outperforming CBA baselines (",
                _nt_fmt_num(t3_row["fiba_eff_per40"]; digits = 2),
                " vs. ",
                _nt_fmt_num(t3_row["cba_eff_per40"]; digits = 2),
                "). Against Tier-1 World/Oceania opponents (mean rank ",
                _nt_fmt_num(t1_row["avg_opp_rank"]; digits = 1),
                "), China won just ",
                _nt_fmt_pct(t1_row["win_pct"]),
                " with a ",
                _nt_fmt_num(t1_row["avg_margin"]; digits = 1, signed = true),
                " scoring margin, and efficiency suffers a ",
                _nt_fmt_num(t_tier1_main["estimate"]; digits = 2),
                " EFF/40 main LMM drop (p ",
                _nt_en_pval(t_tier1_main["p_value"]),
                "). Crucially, the Tier-1 interaction slope is significantly negative (",
                tex(string("\\lambda_{\\mathrm{T1}} = ", _nt_fmt_num(t_tier1_inter["estimate"]; digits = 2))),
                ", p = ",
                _nt_en_pval(t_tier1_inter["p_value"]),
                "): elite CBA rate advantage flattens under world-level athleticism.",
            ),
        ),
        DOM.p(
            string(
                "Skill-level decomposition (Table 8, Figure 6) shows stark asymmetry: rebounding per 40 minutes (",
                tex(string("r = ", _nt_fmt_num(s_trb["pearson_r"]; digits = 2))),
                ", p ",
                _nt_en_pval(s_trb["p_value"]),
                ") and free-throw accuracy (",
                tex(string("r = ", _nt_fmt_num(s_ft["pearson_r"]; digits = 2))),
                ") translate reliably, and Centers retain a ",
                _nt_fmt_pct(t_ts_center["estimate"]),
                " TS% advantage over Guards (p ",
                _nt_en_pval(t_ts_center["p_value"]),
                ") in mixed-effects efficiency models. Playmaking (",
                tex("AST/40"),
                ") preserves rank correlation (",
                tex(string("r = ", _nt_fmt_num(s_ast["pearson_r"]; digits = 2))),
                ") despite ",
                _nt_fmt_num(s_ast["delta_pct"]; digits = 1, signed = true),
                "% volume compression, whereas CBA 3-point shooting retains essentially zero cross-league correlation in Tier-1 games (",
                tex(string("r = ", _nt_fmt_num(s_fg3["pearson_r"]; digits = 3), ",\\ p = ", _nt_en_pval(s_fg3["p_value"]))),
                "), falling from ",
                _nt_fmt_pct(s_fg3["cba_mean"]),
                " to ",
                _nt_fmt_pct(s_fg3["fiba_mean"]),
                " (",
                _nt_fmt_num(s_fg3["delta_pct"]; digits = 1, signed = true),
                "%).",
            ),
        ),
        data_table(
            ["Opponent Tier", "Sample", "Mean FIBA Rank", "Win Rate", "Margin", "CBA EFF/40", "FIBA EFF/40", "EFF Delta", "TS% Shift"],
            tier_table_rows;
            caption = "Table 7: Team China results and CBA-to-FIBA translation across three opponent strength tiers.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig5"]);
            number = "Figure 5",
            title = "CBA-to-FIBA Efficiency Regression Slopes and Tier-1 Drop-Off",
            caption = "Left: regression lines flatten progressively below the 1:1 parity line as opponent tier escalates. Right: minutes-weighted CBA baseline vs. realized FIBA EFF/40 across tiers.",
        ),
        data_table(
            ["Metric (Tier-1 World Sample)", "CBA Mean", "FIBA Tier-1 Mean", "Relative Change", "Slope", "Pearson r", "p-value"],
            slope_rows;
            caption = "Table 8: Skill-specific CBA-to-FIBA retention and correlation against Tier-1 World/Oceania competition.",
        ),
        DOM.p(
            string(
                "When reading Figure 6A, note the sign and magnitude of the Pearson correlation ",
                tex("r"),
                " between each player's CBA season average and FIBA output across the two parallel regimes—High Intensity (Tier 1–2) and Low Intensity (Tier 3). Positive correlations close to 1 (",
                tex("r > 0"),
                ", such as rebounding and free-throw accuracy) mean domestic rankings transfer reliably; values near 0 indicate no predictive link (",
                tex("r = " * _nt_fmt_num(s_fg3["pearson_r"]; digits = 3)),
                " for Tier-1 3P%); and the slight negative bar for Tier-3 3P% (",
                tex(string("r = ", _nt_fmt_num(s_fg3_t3["pearson_r"]; digits = 2), ",\\ p = ", _nt_en_pval(s_fg3_t3["p_value"]))),
                ") reflects small-sample noise from open-look variance in blowout wins rather than a true inverse relationship.",
            ),
        ),
        figure_block(
            joinpath(fig_dir, figs["fig6"]);
            number = "Figure 6",
            title = "Cross-League Skill Transferability: Rebounding & Free Throws Hold While 3P% Drops Sharply",
            caption = "Panel A compares CBA-to-FIBA ranking correlation (r) across High Intensity (Tier 1–2) and Low Intensity (Tier 3) regimes; Panel B plots mean percentage shifts vs. CBA against Tier-1 contenders.",
        ),
    ]

    # Section 6
    cf_table_rows = Any[]
    for r in cf_rows
        cs = _nt_find_by(comp_sum, "competition_slug", r["competition_slug"])
        coach_str = isnothing(cs) ? "—" : string(cs["coach_en"])
        hit_str = isnothing(cs) ? "—" : _nt_fmt_pct(cs["top5_vorp_avail_hit"])
        push!(
            cf_table_rows,
            [
                _nt_en_comp(r["competition_slug"], r["competition_name"]),
                coach_str,
                string(Int(round(Float64(r["n_cba_slots"])))),
                string(Int(round(Float64(r["roster_overlap"]))), " (", _nt_fmt_pct(r["overlap_pct"]), ")"),
                _nt_fmt_num(r["actual_mean_vorp"]; digits = 1),
                _nt_fmt_num(r["optimal_mean_vorp"]; digits = 1),
                _nt_fmt_num(r["actual_pred_eff40"]; digits = 2),
                _nt_fmt_num(r["optimal_pred_eff40"]; digits = 2),
                _nt_fmt_num(r["selection_gap_eff40"]; digits = 2, signed = true),
                hit_str,
            ],
        )
    end

    sec6 = [
        DOM.h2("6. Optimal-Roster Simulations & Coaching Eras"),
        DOM.p(
            string(
                "Holding each tournament's actual Guard/Forward/Center quota fixed and excluding unavailable injured stars, we assemble the VORP-optimal domestic CBA squad and project both actual and optimal rosters through the Empirical Bayes-calibrated Tier-1 translation model (Table 9, Figure 7). While average roster overlap is only ",
                _nt_fmt_pct(cf["mean_roster_overlap_pct"]),
                "—falling to ",
                Int(round(Float64(wc23_cf["roster_overlap"]))),
                "/",
                Int(round(Float64(wc23_cf["n_cba_slots"]))),
                " in the 2023 World Cup (",
                _nt_fmt_pct(wc23_row["top5_vorp_avail_hit"]),
                " top-5 selection rate) and ",
                Int(round(Float64(ac25_cf["roster_overlap"]))),
                "/",
                Int(round(Float64(ac25_cf["n_cba_slots"]))),
                " in the injury-hit 2025 Asia Cup—substituting omitted perimeter stars lifts mean CBA VORP substantially (e.g., ",
                _nt_fmt_num(oqt21_cf["actual_mean_vorp"]; digits = 1),
                " → ",
                _nt_fmt_num(oqt21_cf["optimal_mean_vorp"]; digits = 1),
                " in 2021 OQT; ",
                _nt_fmt_num(wc23_cf["actual_mean_vorp"]; digits = 1),
                " → ",
                _nt_fmt_num(wc23_cf["optimal_mean_vorp"]; digits = 1),
                " in 2023 WC). Yet projected Tier-1 FIBA efficiency rises by only ",
                _nt_fmt_num(cf["mean_selection_gap_eff40"]; digits = 2, signed = true),
                " EFF/40 overall (",
                _nt_fmt_num(cf["major_mean_selection_gap_eff40"]; digits = 2, signed = true),
                " in Majors): assuming omitted players follow a comparable translation slope, because China already selects its top Centers and World defense compresses CBA perimeter differentials, fixing domestic selection alone raises regional consistency without closing the Tier-1 gap (Figure 8).",
            ),
        ),
        data_table(
            ["Competition", "Head Coach", "CBA Slots", "Overlap", "Actual VORP", "Optimal VORP", "Pred. EFF (Act.)", "Pred. EFF (Opt.)", "EFF Gap", "Top-5 Sel."],
            cf_table_rows;
            caption = "Table 9: Competition-by-competition optimal available CBA roster simulation comparison.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig7"]);
            number = "Figure 7",
            title = "Actual vs. Optimal Available CBA Roster Projected Tier-1 FIBA Efficiency",
            caption = "Optimal available CBA selection yields consistent positive gains (+0.13 to +0.26 EFF/40), meaningful on margins yet modest relative to the ~8.0 EFF/40 Tier-1 structural deficit.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig8"]);
            number = "Figure 8",
            title = "Coaching Eras, Median Selected CBA Rank, and Win Rate vs. Opponent Rank",
            caption = "Left: chronological trajectory of selected median VORP rank across coaching tenures. Right: tournament win percentage correlates strongly with opponent world rank relative to China (~29).",
        ),
    ]

    # Section 7
    prof_rows = [
        [
            string(r["player_name"], " (", r["player_name_zh"], ")"),
            _nt_en_pos(r["position_group"]),
            string(Int(round(Float64(r["n_hi_games"]))), " g (", _nt_fmt_num(r["total_hi_mins"]; digits = 0), " m)"),
            string("#", Int(round(Float64(r["cba_rank_vorp"])))),
            _nt_fmt_num(r["cba_eff40"]; digits = 1),
            _nt_fmt_num(r["fiba_hi_eff40"]; digits = 1),
            _nt_fmt_num(r["eff40_diff"]; digits = 1, signed = true),
            string(_nt_fmt_pct(r["cba_ts"]), " → ", _nt_fmt_pct(r["fiba_hi_ts"])),
        ] for r in first(nt_prof, min(14, length(nt_prof)))
    ]

    rec_rows = [
        [
            string(r["player_name"], " (", r["player_name_zh"], ")"),
            _nt_en_pos(r["position_group"]),
            string(Int(round(Float64(r["n_snub_windows"])))),
            string("#", Int(round(Float64(r["best_rank_vorp"]))), " / #", Int(round(Float64(r["best_rank_eff"])))),
            _nt_fmt_num(r["mean_ppg"]; digits = 1),
            _nt_fmt_pct(r["mean_ts"]),
            _nt_fmt_num(r["mean_vorp"]; digits = 1),
        ] for r in first(rec_snubs, min(8, length(rec_snubs)))
    ]

    non_cba_rows = [
        [
            string(r["player_name"], " (", r["player_name_zh"], ")"),
            r["pathway"] == "Naturalized" ? "Naturalized (NBA)" : "Overseas (NCAA)",
            r["competition_name"],
            _nt_en_pos(r["position_group"]),
            string(Int(round(Float64(r["games"]))), " g / ", _nt_fmt_num(r["mpg"]; digits = 1), " mpg"),
            _nt_fmt_num(r["ppg"]; digits = 1),
            _nt_fmt_pct(r["ts_pct"]),
            _nt_fmt_num(r["eff_per40"]; digits = 1),
        ] for r in non_cba
    ]

    top26_rows = [
        [
            string(r["player_name"], " (", r["player_name_zh"], ")"),
            _nt_en_pos(r["position_group"]),
            r["team_name"],
            string("#", Int(round(Float64(r["rank_vorp"]))), " / #", Int(round(Float64(r["rank_eff"])))),
            _nt_fmt_num(r["ppg"]; digits = 1),
            _nt_fmt_pct(r["ts_pct"]),
            _nt_fmt_num(r["pos_z_eff"]; digits = 2, signed = true),
            _nt_fmt_num(r["vorp_dom"]; digits = 1),
        ] for r in first(latest_cba, min(10, length(latest_cba)))
    ]

    sec7 = [
        DOM.h2("7. Player Profiles, Non-CBA Pathways & Latest 2025–26 Standouts"),
        DOM.p(
            string(
                "Table 10 profiles national-team regulars specifically against high-intensity Tier-1 and Tier-2 opposition. Only a handful maintain or exceed CBA efficiency: Hu Jinqiu improves by ",
                _nt_fmt_num(hjq_prof["eff40_diff"]; digits = 1, signed = true),
                " to ",
                _nt_fmt_num(hjq_prof["fiba_hi_eff40"]; digits = 1),
                " EFF/40 on ",
                _nt_fmt_pct(hjq_prof["fiba_hi_ts"]),
                " TS%, joined at the rim by Yang Hansen and Zhou Qi, and off-ball finishers Li Hongquan and Zhao Jiayi, whereas nearly every high-usage perimeter creator drops sharply. Table 11 logs the most frequently snubbed healthy domestic leaders, while Table 12 highlights the value of Non-CBA pathways: NBA veteran Kyle Anderson carried 2023 World Cup creation, and NCAA forward Wang Junjie posted ",
                _nt_fmt_num(wjj_prof["eff_per40"]; digits = 1),
                " EFF/40 on ",
                _nt_fmt_pct(wjj_prof["ts_pct"]),
                " TS% in the 2025 Asia Cup. Table 13 closes with the latest ",
                ds["cba_seasons_max"],
                " CBA domestic top 10 led by ",
                latest_cba[1]["player_name"],
                ", ",
                latest_cba[2]["player_name"],
                ", ",
                latest_cba[3]["player_name"],
                ", ",
                latest_cba[4]["player_name"],
                ", and ",
                latest_cba[5]["player_name"],
                ".",
            ),
        ),
        data_table(
            ["Player", "Pos.", "Tier 1+2 Sample", "Best CBA Rank", "CBA EFF/40", "FIBA Tier 1+2 EFF/40", "Diff", "TS% Shift"],
            prof_rows;
            caption = "Table 10: High-intensity FIBA (Tier 1+2) translation profiles for core CBA-pathway national team players.",
        ),
        data_table(
            ["Recurring Healthy Snub", "Pos.", "Snub Windows", "Best CBA Rank", "Mean PPG", "Mean TS%", "Mean VORP"],
            rec_rows;
            caption = "Table 11: Healthy available top-5 domestic CBA performers omitted most frequently (2019–2026).",
        ),
        data_table(
            ["Player", "Pathway", "Competition", "Pos.", "Sample", "PPG", "TS%", "FIBA EFF/40"],
            non_cba_rows;
            caption = "Table 12: Stratified FIBA performance of Non-CBA national team players.",
        ),
        data_table(
            ["Player", "Pos.", "CBA Club", "VORP / Eff Rank", "PPG", "TS%", "Pos. z", "Domestic VORP"],
            top26_rows;
            caption = string("Table 13: Top 10 PRC domestic CBA performers in the latest ", ds["cba_seasons_max"], " (2025–26) season."),
        ),
    ]

    # Section 8
    sec8 = [
        DOM.h2("8. Methodological Limitations & Takeaways"),
        callout_box(
            "Scope Boundaries & Practical Implications",
            [
                "1. Unobserved defensive metrics: CBA box scores do not measure point-of-attack containment, screen navigation, or switchability—traits that legitimately weigh on FIBA coaches choosing defensive wings over undersized scorers.",
                "2. Final 12-man rosters vs. training camps: Our binary selection target audits official FIBA game rosters and dressed players rather than preliminary 20-man camp cuts.",
                "3. Policy takeaway: Selecting strictly by domestic CBA meritocracy would curb incumbency lock-in, improve transparency, and meaningfully raise China's consistency in Asian play. Yet closing the Tier-1 World gap hinges far less on reshuffling the 10th–12th CBA roster spots than on raising domestic league defensive pace, on-ball pressure, and overseas player development.",
            ];
            kind = :caution,
        ),
    ]

    return vcat(
        [hero],
        [DOM.article(kpis, verdict, sec1..., sec2..., sec3..., sec4..., sec5..., sec6..., sec7..., sec8...)],
    )
end
