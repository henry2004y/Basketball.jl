# English prose, tables, and captions for Topic 1: Can NBA Shooting Be Improved?

function _fmt_pct(v; digits::Int = 1)
    isnothing(v) && return "—"
    return string(round(100.0 * Float64(v); digits = digits), "%")
end

function _fmt_delta_pct(v; digits::Int = 2, signed::Bool = true)
    isnothing(v) && return "—"
    x = round(Float64(v); digits = digits)
    prefix = signed && x > 0 ? "+" : ""
    return string(prefix, x, "%")
end

function _fmt_num(v; digits::Int = 3)
    isnothing(v) && return "—"
    return string(round(Float64(v); digits = digits))
end

function _fmt_int(v)
    isnothing(v) && return "—"
    s = string(round(Int, v))
    parts = String[]
    while length(s) > 3
        pushfirst!(parts, s[(end - 2):end])
        s = s[1:(end - 3)]
    end
    pushfirst!(parts, s)
    return join(parts, ",")
end

function _fmt_pval(v)
    isnothing(v) && return "—"
    p = Float64(v)
    if p < 1e-4
        return "< 0.0001"
    else
        return string(round(p; digits = 4))
    end
end

function _fmt_pval_eq(v)
    isnothing(v) && return "= \\text{—}"
    p = Float64(v)
    return p < 1e-4 ? "< 0.0001" : "= $(round(p; digits = 4))"
end

function _find_fe(fe_list, term::AbstractString)
    for r in fe_list
        if get(r, "term", "") == term
            return r
        end
    end
    return nothing
end

function _find_gain(gains, baseline_pct::Real, to_exp::Int)
    for r in gains
        if abs(Float64(r["baseline_pct"]) - baseline_pct) < 0.2 && Int(r["to_exp"]) == to_exp
            return r
        end
    end
    return nothing
end

function shooting_content_en(res::AbstractDict, fig_dir::AbstractString)
    ds = res["dataset"]
    diag = res["diagnostics"]
    ft = res["ft_models"]
    tp = res["tp_models"]

    ft_slope = _find_fe(ft["random_slope_fe"], "log_exp")
    ft_olre_slope = _find_fe(ft["olre_fe"], "log_exp")
    ft_re = ft["random_slope_re"]
    ft_g5 = _find_gain(ft["gains"], 75.0, 5)
    ft_g8 = _find_gain(ft["gains"], 75.0, 8)
    ft_g8_65 = _find_gain(ft["gains"], 65.0, 8)
    ft_g8_85 = _find_gain(ft["gains"], 85.0, 8)

    tp_slope = _find_fe(tp["random_slope_fe"], "log_exp")
    tp_vol_slope = _find_fe(tp["volume_fe"], "log_exp")
    tp_g8 = _find_gain(tp["gains"], 35.0, 8)
    par_slope = _find_fe(tp["three_par_fe"], "log_exp")
    par_g8 = _find_gain(tp["three_par_gains"], 25.0, 8)

    age_logexp = _find_fe(ft["age_experience_fe"], "log_exp")
    age_lin = _find_fe(ft["age_experience_fe"], "age_c")
    age_sq = _find_fe(ft["age_experience_fe"], "age_sq")
    entry_age = _find_fe(ft["age_experience_fe"], "entry_age_c")

    p_ft_1_5 = diag["paired_ft_1_5"]
    p_ft_1_8 = diag["paired_ft_1_8"]
    p_3p_1_5 = diag["paired_3p_1_5"]

    hero = DOM.section(
        DOM.span("Topic 1 · Shooting Development"; class = "topic-badge"),
        DOM.h1(
            "Can NBA Shooting Really Be Improved? A Longitudinal Mixed-Effects Study ($(ds["season_min"] - 1)–$(ds["season_max"]))";
            class = "article-title",
        ),
        DOM.p(
            "Ten years ago, I wrote an article on HoopChina asking whether NBA shooting is an innate touch or a trainable craft, using career-year free throw percentage as a proxy. Today, that old HoopChina post has long since vanished amid database migrations, yet with $(ds["n_seasons"]) seasons of complete NBA data and longitudinal Binomial GLMMs, we can separate genuine within-player shooting growth from survivorship bias, small-sample sampling noise, era drift, and biological aging to deliver a more rigorous scientific answer.";
            class = "article-subtitle",
        ),
        DOM.div(
            DOM.span("Seasons: $(ds["season_min"] - 1)–$(ds["season_max"]) ($(ds["n_seasons"]) seasons)"),
            DOM.span("Sample: $(_fmt_int(ds["n_players"])) players · $(_fmt_int(ds["n_rows"])) player-seasons"),
            DOM.span("Method: Longitudinal Binomial GLMM (MixedModels.jl)");
            class = "article-meta",
        );
        class = "hero",
    )

    kpis = kpi_grid([
        (
            label = "Total Free Throws Modeled",
            value = _fmt_int(ds["total_fta"]),
            note = "$(_fmt_int(ds["ft_panel_players"])) NBA players across $(ds["n_seasons"]) seasons",
        ),
        (
            label = "Model-Estimated FT% Gain (Yr 1 → Yr 8)",
            value = isnothing(ft_g8) ? "—" : _fmt_delta_pct(ft_g8["delta_pp"]; digits = 2),
            note = isnothing(ft_g8) ? "" : "For a 75% Yr-1 baseline (95% CI: $(_fmt_delta_pct(ft_g8["ci_lower_pp"]; digits=2)) to $(_fmt_delta_pct(ft_g8["ci_upper_pp"]; digits=2)))",
        ),
        (
            label = "Cross-Sectional FT% Jump",
            value = _fmt_delta_pct(diag["naive_ft_jump_pp"]; digits = 2),
            note = "Year 1 → Year 10 aggregate rise (mixes growth, era & selection)",
        ),
        (
            label = "Model-Estimated 3P% Gain (Yr 1 → Yr 8)",
            value = isnothing(tp_g8) ? "—" : _fmt_delta_pct(tp_g8["delta_pp"]; digits = 2),
            note = "For a 35% Yr-1 baseline (controls for era & volume)",
        ),
    ])

    verdict = callout_box(
        "Executive Verdict: Yes — Shooting Improves, Mostly Early, and Unevenly",
        [
            "After controlling for survivorship bias and league-wide era drift, NBA players do measurably improve their free-throw shooting over their careers: the log-experience slope in our random-slope Binomial GLMM is $(tex("\\hat{\\beta}_1 = $(_fmt_num(ft_slope["estimate"]))")) ($(tex("\\mathrm{SE} = $(_fmt_num(ft_slope["se"])),\\; p $(_fmt_pval_eq(ft_slope["p_value"]))"))). For a typical 75% rookie baseline, that translates to $(_fmt_delta_pct(ft_g5["delta_pp"])) by Year 5 and $(_fmt_delta_pct(ft_g8["delta_pp"])) by Year 8 — real, and more modest than raw cross-sectional averages imply.",
            "Crucially, improvement follows a logarithmic curve with diminishing returns, occurring mainly in the first 3–5 years in the league, and exhibits substantial heterogeneity across individuals (random-slope standard deviation $(tex("\\hat{\\sigma}_{\\text{slope}} = $(_fmt_num(ft_re["sigma_slope"]))"))). The latent correlation between rookie baseline skill and career slope is $(tex("\\hat{\\rho} = $(_fmt_num(ft_re["rho_intercept_slope"]))")), indicating that lower-baseline players still tend to show larger modeled upside even after accounting for binomial regression-to-the-mean noise.",
        ];
        kind = :verdict,
    )

    sec1 = [
        DOM.h2("1. Revisiting a Decade-Old HoopChina Question"),
        DOM.p(
            "From fan debates to front-office draft evaluations, few questions in basketball are as classic as whether shooting can truly be taught. Can a non-shooting forward rookie really develop a reliable three-point shot after entering the league? How much can a poor free-throw shooting center actually improve through offseason grinding? Ten years ago, on HoopChina, I used an intuitive and classic approach: using Free Throw Percentage (FT%) as a proxy for \"pure shooting skill\" and calculating average shooting percentage by NBA career year. Free throws remain the closest thing to a controlled experiment on a basketball court — fixed 15-foot distance, zero defense, and highly consistent rim geometry and conditions.",
        ),
        DOM.p(
            "Yet plotting raw averages by career year conflates five distinct statistical forces: (1) survivorship bias — the composition of players who stay in the league longer may shift across career years, (2) binomial sampling noise (a 40-attempt season carries far less information than a 400-attempt season), (3) historical era drift (the 2025 league-wide shooting environment differs from 1997), (4) the coupling of professional experience and biological aging, and (5) changes in three-point shot diet (volume-efficiency trade-offs). To deliver a scientific answer, we must disentangle all five with a modern longitudinal statistical model.",
        ),
    ]

    sec2 = [
        DOM.h2("2. Data & Longitudinal Binomial GLMM Framework"),
        DOM.p(
            "Using data from Basketball Reference, we analyze $(_fmt_int(ds["n_rows"])) player-seasons covering $(_fmt_int(ds["n_players"])) NBA players from $(ds["season_min"] - 1)–$(ds["season_min"]) through $(ds["season_max"] - 1)–$(ds["season_max"]), encompassing $(_fmt_int(ds["total_fta"])) free-throw attempts and $(_fmt_int(ds["total_fg3a"])) three-point attempts. Rather than treating seasonal percentages as equally weighted Gaussian observations, we model observed seasonal makes $(tex("k_{it}")) out of attempts $(tex("n_{it}")) for player $(tex("i")) in season $(tex("t")) via a longitudinal Binomial Generalized Linear Mixed Model (GLMM):",
        ),
        tex_block(
            "\\begin{aligned}\n" *
            "k_{it} \\mid \\mathbf{b}_i &\\sim \\operatorname{Binomial}(n_{it},\\, p_{it}) \\\\[6pt]\n" *
            "\\operatorname{logit}(p_{it}) &= \\underbrace{\\beta_0}_{\\text{baseline}} + \\underbrace{\\beta_1 \\ln(E_{it})}_{\\text{avg. experience curve}} + \\underbrace{\\gamma_t}_{\\text{season era effect}} + \\underbrace{b_{0i}}_{\\text{player baseline}} + \\underbrace{b_{1i} \\ln(E_{it})}_{\\text{player-specific slope}}\n" *
            "\\end{aligned}",
        ),
        DOM.p(
            "Here $(tex("E_{it} \\in \\{1, 2, \\dots, 15\\}")) denotes player $(tex("i"))'s NBA career year, and $(tex("\\mathbf{b}_i = (b_{0i}, b_{1i})^{\\top} \\sim \\mathcal{N}(\\mathbf{0}, \\boldsymbol{\\Sigma})")).",
        ),
        callout_box(
            "Method Primer: What Is a Binomial GLMM?",
            [
                "This statistical method breaks down into three intuitive building blocks:",
                "1. Binomial likelihood: Instead of treating a 7-for-10 (70%) season and a 350-for-500 (70%) season as equally reliable numbers, the model approximates every free throw as a make/miss trial. Every season is naturally weighted by its attempt volume $(tex("n_{it}")) — high-volume seasons carry proportionally more weight, and noisy low-volume seasons never distort the curve, without crudely discarding low-volume seasons.",
                "2. Generalized linear (logit link): Because shooting percentages are bounded between 0% and 100%, the model maps probabilities onto the log-odds scale via $(tex("\\operatorname{logit}(p) = \\ln\\!\\left(\\frac{p}{1-p}\\right)")), adds experience and season effects linearly there, and converts back to percentages. This naturally respects the 100% ceiling: climbing from 65% to 70% is mechanically easier than climbing from 85% to 90%.",
                "3. Mixed effects (Fixed + Random): Fixed effects capture league-wide patterns — the shared learning trend $(tex("\\beta_1 \\ln(E_{it})")) and season-specific era shifts $(tex("\\gamma_t")). Random effects give each individual player their own personal baseline $(tex("b_{0i}")) and personal improvement slope $(tex("b_{1i}")). Because change is measured strictly relative to each player's own baseline, shifts in cohort composition are largely prevented from masquerading as individual improvement.",
            ];
            kind = :insight,
        ),
    ]

    sec3 = [
        DOM.h2("3. Checking Confounder #1: How Large Is Survivorship Bias?"),
        DOM.p(
            "In our dataset, the cross-sectional FT% curve rises from $(_fmt_pct(diag["naive_y1_ft"])) in Year 1 to $(_fmt_pct(diag["naive_y10_ft"])) in Year 10 — an aggregate jump of $(_fmt_delta_pct(diag["naive_ft_jump_pp"])). A common criticism of naive career curves is that this climb could simply be survivorship bias, with weak shooters washing out of the league early.",
        ),
        DOM.p(
            "Panel B of Figure 1 puts that hypothesis to the test — and yields a result more interesting than intuition suggests. Stratifying players by observed career longevity within our sample shows that across all four tiers — 1–3 yr ($(_fmt_pct(diag["y1_short_career_ft"]))), 4–7 yr ($(_fmt_pct(get(diag, "y1_mid_career_ft", nothing)))), 8–11 yr ($(_fmt_pct(get(diag, "y1_vet_career_ft", nothing)))), and 12+ yr careers ($(_fmt_pct(diag["y1_long_career_ft"]))) — ",
            DOM.strong("Year-1 weighted FT% is actually remarkably similar"),
            " (the 12+ yr and 1–3 yr groups differ by only ~0.5%, with the 8–11 yr group actually starting slightly higher; part of this reflects right-censoring, as 2022–2024 rookies who have not yet played four seasons sit in the 1–3 yr bucket while recent rookies enter with a higher FT% baseline). Clearly, ",
            DOM.strong("Year-1 free-throw accuracy alone cannot explain who washes out early"),
            ".",
        ),
        DOM.p(
            "At the same time, Panel B of Figure 1 reveals two critical facts: first, ",
            DOM.strong("within every surviving longevity cohort"),
            " (4–7 yrs, 8–11 yrs, and 12+ yrs), the curve still climbs steeply by +3% to +5% after entering the league, showing that most of the gain is genuinely developed by the players themselves; second, after Year 2, the 12+ yr longevity group pulls upward noticeably faster than the 1–3 yr group — indicating that whether a player keeps improving after entering the league is itself dynamically linked to career longevity. Therefore, we still cannot rely on cross-sectional aggregates alone and must track within-player changes among the exact same players.",
        ),
        figure_block(
            joinpath(fig_dir, "fig1_survivorship_ft.svg");
            number = "Figure 1",
            title = "Cross-Sectional FT% Curve vs. Career-Longevity Stratification",
            caption = "Panel A shows the aggregate cross-sectional FT% curve by NBA career year. Panel B stratifies players by career longevity: Year-1 starting levels differ modestly across tiers, while every surviving cohort still climbs sharply after Year 1.",
        ),
        DOM.p(
            "A clean first check that removes cross-player cohort composition shifts is a matched within-player comparison tracking the exact same players with $(tex("n \\ge 50")) attempts at both career milestones:",
        ),
        data_table(
            [
                "Metric & Window",
                "Matched Players",
                "Early Mean",
                "Late Mean",
                "Paired $(tex("\\Delta"))",
                "IVW $(tex("\\Delta \\pm \\mathrm{SE}"))",
                "$(tex("p"))-value",
                "% Improved",
            ],
            [
                [
                    "FT%: Year 1 → Year 5",
                    _fmt_int(p_ft_1_5["n_players"]),
                    _fmt_pct(p_ft_1_5["mean_early"]),
                    _fmt_pct(p_ft_1_5["mean_late"]),
                    _fmt_delta_pct(100.0 * Float64(p_ft_1_5["mean_delta"])),
                    "$(_fmt_delta_pct(100.0 * Float64(p_ft_1_5["ivw_delta"]))) (±$(round(100.0 * Float64(p_ft_1_5["ivw_se"]); digits=2))%)",
                    _fmt_pval(p_ft_1_5["p_value"]),
                    _fmt_pct(p_ft_1_5["frac_improved"]),
                ],
                [
                    "FT%: Year 1 → Year 8",
                    _fmt_int(p_ft_1_8["n_players"]),
                    _fmt_pct(p_ft_1_8["mean_early"]),
                    _fmt_pct(p_ft_1_8["mean_late"]),
                    _fmt_delta_pct(100.0 * Float64(p_ft_1_8["mean_delta"])),
                    "$(_fmt_delta_pct(100.0 * Float64(p_ft_1_8["ivw_delta"]))) (±$(round(100.0 * Float64(p_ft_1_8["ivw_se"]); digits=2))%)",
                    _fmt_pval(p_ft_1_8["p_value"]),
                    _fmt_pct(p_ft_1_8["frac_improved"]),
                ],
                [
                    "3P%: Year 1 → Year 5",
                    _fmt_int(p_3p_1_5["n_players"]),
                    _fmt_pct(p_3p_1_5["mean_early"]),
                    _fmt_pct(p_3p_1_5["mean_late"]),
                    _fmt_delta_pct(100.0 * Float64(p_3p_1_5["mean_delta"])),
                    "$(_fmt_delta_pct(100.0 * Float64(p_3p_1_5["ivw_delta"]))) (±$(round(100.0 * Float64(p_3p_1_5["ivw_se"]); digits=2))%)",
                    _fmt_pval(p_3p_1_5["p_value"]),
                    _fmt_pct(p_3p_1_5["frac_improved"]),
                ],
            ];
            caption = "Table 1: Matched within-player paired shooting changes among players with at least 50 attempts in both career years. Tracking the exact same players still shows decisive positive growth.",
        ),
    ]

    sec4 = [
        DOM.h2("4. Checking Confounder #2: Three Decades of League Era Drift"),
        DOM.p(
            "Figure 2 highlights an illuminating historical fact across $(ds["season_min"] - 1)–$(ds["season_max"]): league-wide ",
            DOM.strong("three-point accuracy stayed essentially flat"),
            " (from $(_fmt_pct(diag["era_start_3p"])) to $(_fmt_pct(diag["era_end_3p"])), holding steady in the 35%–36% range), and league ",
            DOM.strong("free-throw accuracy drifted only gently upward"),
            " (from $(_fmt_pct(diag["era_start_ft"])) to $(_fmt_pct(diag["era_end_ft"]))); what truly transformed the league was the ",
            DOM.strong("three-point attempt rate"),
            " ($(tex("\\mathrm{3PAr} = \\mathrm{3PA} / \\mathrm{FGA}"))) doubling from $(_fmt_pct(diag["era_start_3par"])) to $(_fmt_pct(diag["era_end_3par"])).",
        ),
        DOM.p(
            "In other words, the NBA doubled its three-point share while holding 3P% steady, alongside a gradual +4% league-wide FT% climb. Including non-parametric season fixed effects $(tex("\\gamma_t")) in every longitudinal model ensures we never mistake these calendar-time shifts for individual player development.",
        ),
        figure_block(
            joinpath(fig_dir, "fig2_era_drift.svg");
            number = "Figure 2",
            title = "League-Wide Shooting Accuracy vs. the Doubling of Three-Point Share",
            caption = "Historical NBA regular-season 3P% stayed nearly flat (~36%) and FT% drifted modestly upward (73.8% → 78.0%), while 3PAr doubled (21.2% → 42.1%). Season fixed effects $(tex("\\gamma_t")) isolate individual growth from these era trends.",
        ),
    ]

    ft_cmp_rows = [
        [
            r["model"],
            string(r["dof"]),
            _fmt_num(r["loglik"]; digits = 1),
            _fmt_num(r["aic"]; digits = 1),
            _fmt_num(r["delta_aic"]; digits = 1),
            _fmt_num(r["dispersion"]; digits = 2),
            _fmt_pval(r["lrt_p_vs_base"]),
        ] for r in ft["comparison"]
    ]

    sec5 = [
        DOM.h2("5. The Controlled Lab: Longitudinal Binomial GLMM for Free Throws"),
        DOM.p(
            "To test both whether shooting improves and whether improvement varies across players, we fit four nested Binomial GLMMs to $(_fmt_int(ds["ft_panel_rows"])) player-seasons (all controlling for season fixed effects $(tex("\\gamma_t")) and player baselines $(tex("b_{0i}"))):",
        ),
        callout_box(
            "What Each Model (M0–M3) Tests",
            [
                "• M0 (Null — No Growth): Assumes shooting cannot improve with experience (slope forced to 0); players keep a fixed personal skill level plus season era shifts. Serves as the benchmark.",
                "• M1 (Log Experience): Adds a single league-average logarithmic learning curve $(tex("\\beta_1 \\ln(E_{it})")) capturing rapid early gains with diminishing returns.",
                "• M2 (Quadratic Experience): Replaces the log curve with a parabola $(tex("\\beta_1 (E_{it}-1) + \\beta_2 (E_{it}-1)^2")) to test whether FT% peaks and declines sharply late in careers.",
                "• M3 (Random Slope): Extends M1 by letting every player have their own personal improvement slope $(tex("b_{1i}")), testing whether players improve uniformly or diverge dramatically.",
            ];
            kind = :insight,
        ),
        data_table(
            ["Model", "df", "$(tex("\\ell")) (LogLik)", "AIC", "$(tex("\\Delta\\mathrm{AIC}"))", "Dispersion $(tex("\\phi"))", "LRT $(tex("p")) (vs M0)"],
            ft_cmp_rows;
            caption = "Table 2: Nested Binomial GLMM comparison for NBA Free Throw Percentage (FT%). Model M3 (random slopes) outperforms all three alternatives.",
        ),
        callout_box(
            "How to Read Table 2",
            [
                "• df (Degrees of Freedom): Total number of fitted model parameters (higher = more flexible model).",
                "• Log-Likelihood ($(tex("\\ell"))): How well the model matches all 1.64 million observed free throws (higher / less negative is better).",
                "• AIC & $(tex("\\Delta\\mathrm{AIC}")): Balances goodness-of-fit against model complexity (lower is better; $(tex("\\Delta\\mathrm{AIC} = 0")) marks the winning model, and gaps above 10 already constitute strong evidence).",
                "• Dispersion ($(tex("\\phi"))): Compares observed season-to-season variance to pure binomial coin-flip variance (ideal = 1.0; ~$(_fmt_num(ft["random_slope_dispersion"]; digits=2)) signals mild extra-binomial noise from injuries and role shifts).",
                "• LRT $(tex("p")) (Likelihood Ratio Test): Formal test against the no-growth null model M0; $(tex("p < 0.0001")) means the improvement in fit is very unlikely by binomial sampling noise alone.",
            ];
            kind = :insight,
        ),
        callout_box(
            "Robustness Check: Does Extra-Binomial Noise Change the Verdict?",
            [
                "Because real NBA seasons show mild extra-binomial variance ($(tex("\\hat{\\phi} = $(_fmt_num(ft["random_slope_dispersion"]; digits=2))"))), we re-fit the model with an observation-level random effect $(tex("\\varepsilon_{it} \\sim \\mathcal{N}(0, \\sigma_\\varepsilon^2)")). Dispersion drops to $(tex("\\hat{\\phi} = $(_fmt_num(ft["olre_dispersion"]; digits=2))")) while the log-experience improvement slope remains virtually intact: $(tex("\\hat{\\beta}_1 = $(_fmt_num(ft_olre_slope["estimate"]))")) ($(tex("\\mathrm{SE} = $(_fmt_num(ft_olre_slope["se"])),\\; p $(_fmt_pval_eq(ft_olre_slope["p_value"]))"))). The finding is not an artifact of binomial overdispersion.",
            ];
            kind = :caution,
        ),
        DOM.p(
            "To translate the log-odds learning slope into concrete shooting percentages, Figure 3 plots predicted within-player career trajectories. Importantly, these three lines do not split NBA players into three binned subgroups. Instead, they show predictions from the exact same global GLMM evaluated at three hypothetical rookie starting levels — a below-average 65% rookie, a typical 75% rookie, and an elite 85% rookie — applying the same population-average log-odds gain $(tex("\\hat{\\beta}_1 \\ln(E_{it})")) to each. Because of the nonlinear logit ceiling, the same underlying skill gain yields $(_fmt_delta_pct(ft_g8_65["delta_pp"])) by Year 8 for a 65% rookie, $(_fmt_delta_pct(ft_g8["delta_pp"])) for a 75% rookie, and $(_fmt_delta_pct(ft_g8_85["delta_pp"])) for an 85% rookie. The overlaid dark dots come from an unconstrained yearly factor GLMM (anchored at 75%), confirming that the smooth logarithmic curve faithfully tracks the empirical year-by-year trajectory.",
        ),
        figure_block(
            joinpath(fig_dir, "fig3_aging_ft.svg");
            number = "Figure 3",
            title = "Model-Predicted FT% Trajectories for Three Hypothetical Rookie Baselines",
            caption = "These three lines are not binned subsets of players; they show predictions from the same random-slope Binomial GLMM evaluated at hypothetical 65%, 75%, and 85% Year-1 baselines (95% CI ribbons), overlaid with unconstrained yearly factor GLMM estimates anchored at 75% (dots).",
        ),
        DOM.h3("NBA Experience vs. Biological Age: Is It Practice or Simply Growing Older?"),
        DOM.p(
            "Because NBA rookies enter the league between ages 18 and 24 (spanning teenage prodigies and mature four-year college seniors), we can separately identify NBA experience $(tex("E_{it}")), biological age $(tex("A_{it}")), and rookie entry age $(tex("A_{i0}")) in a joint model:",
        ),
        tex_block(
            "\\operatorname{logit}(p_{it}) = \\beta_0 + \\beta_{\\text{exp}} \\ln(E_{it}) + \\beta_{\\text{age}} (A_{it} - 25) + \\beta_{\\text{age}^2} (A_{it} - 25)^2 + \\beta_{\\text{entry}} (A_{i0} - 21) + \\gamma_t + b_{0i}",
        ),
        DOM.p(
            "In this decomposition, NBA experience retains a strong positive effect ($(tex("\\hat{\\beta}_{\\text{exp}} = $(_fmt_num(age_logexp["estimate"])),\\; p $(_fmt_pval_eq(age_logexp["p_value"]))"))), while biological aging exhibits only a gentle concave curvature ($(tex("\\hat{\\beta}_{\\text{age}} = $(_fmt_num(age_lin["estimate"])),\\; \\hat{\\beta}_{\\text{age}^2} = $(_fmt_num(age_sq["estimate"]; digits=5))")); rookie entry age $(tex("\\hat{\\beta}_{\\text{entry}} = $(_fmt_num(entry_age["estimate"])),\\; p $(_fmt_pval_eq(entry_age["p_value"]))"))). In short, factors accumulating alongside NBA tenure — on-court adaptation, repetition, and coaching — appear to drive rapid early gains, while pure free-throw touch shows little late-career age decay.",
        ),
    ]

    top_ft_rows = [
        [
            string(idx),
            r["player_name"],
            r["position_group"],
            string(r["rookie_season"]),
            _fmt_int(r["total_attempts"]),
            _fmt_pct(r["implied_y1_pct"]),
            _fmt_pct(r["implied_cmp_pct"]),
            _fmt_delta_pct(r["implied_gain_pp"]; digits = 1),
        ] for (idx, r) in enumerate(ft["top_improvers"])
    ]

    sec6 = [
        DOM.h2("6. Who Actually Improves? Individual Heterogeneity & Representative Cases"),
        DOM.p(
            "An average gain of $(_fmt_delta_pct(ft_g8["delta_pp"])) for a 75% rookie masks dramatic individual diversity. To rank individual players fairly without being fooled by noisy low-attempt seasons, we extract Empirical Bayes estimates (BLUPs) from our random-slope GLMM.",
        ),
        callout_box(
            "Method Primer: What Is Empirical Bayes Shrinkage?",
            [
                "Suppose a player shoots 50% on 20 free throws as a rookie and 84% on 25 attempts in Year 3. Raw subtraction would crown him a +34% miracle improver, even though almost all of that swing is random binomial noise.",
                "Empirical Bayes solves this by blending two sources of information for every player: (1) the league-wide distribution of baselines and slopes learned directly from all $(_fmt_int(ds["ft_panel_players"])) NBA players (that is why it is called Empirical Bayes — the prior is estimated from the data rather than guessed), and (2) that individual player's own observed makes and attempt volume.",
                "The result is intelligent shrinkage: low-volume careers are pulled strongly toward the league-average curve so lucky flukes do not hijack the leaderboard, while high-volume multi-season careers (such as Brandon Ingram's 2,429 FTA or Andre Drummond's 3,696 FTA) are governed primarily by their own data.",
            ];
            kind = :insight,
        ),
        DOM.p(
            "Our model also directly estimates the correlation between a player's rookie baseline $(tex("b_{0i}")) and his personal improvement slope $(tex("b_{1i}")): $(tex("\\hat{\\rho} = \\operatorname{Corr}(b_{0i},\\, b_{1i}) = $(_fmt_num(ft_re["rho_intercept_slope"]))")). Why is this number negative? A negative correlation means the two quantities move in opposite directions: players who enter with a lower baseline $(tex("b_{0i}")) tend to have a larger positive career slope $(tex("b_{1i}")), whereas rookies who already shoot 85%+ have smaller slopes. Visually, this appears as the gentle downward-sloping cloud from top-left to bottom-right in Figure 5, Panel B.",
        ),
        DOM.p(
            "Crucially, this is not merely statistical regression to the mean. Correlating raw Year-1 FT% with raw change automatically produces a spurious negative correlation whenever rookies have an unlucky first season. Because the Binomial GLMM separates binomial sampling noise from latent skill, $(tex("\\hat{\\rho} = $(_fmt_num(ft_re["rho_intercept_slope"]))")) supports a genuine relationship between latent baseline touch and modeled improvement rate. Combined with the nonlinear logit ceiling on the percentage scale, a hypothetical 65% rookie gains $(_fmt_delta_pct(ft_g8_65["delta_pp"])) by Year 8 compared to $(_fmt_delta_pct(ft_g8_85["delta_pp"])) for an 85% rookie.",
        ),
        figure_block(
            joinpath(fig_dir, "fig5_heterogeneity_ft.svg");
            number = "Figure 5",
            title = "Distribution of Career FT% Gains and Baseline-vs-Slope Relationship",
            caption = "Panel A shows the distribution of Empirical Bayes shrunk Year-1 to Year-8 FT% gains across high-volume NBA careers. Panel B plots implied rookie FT% against career gain, colored by Guard, Forward, and Center.",
        ),
        data_table(
            ["Rank", "Player", "Pos", "Debut", "Career FTA", "Est. Yr 1 FT%", "Est. Yr 8 FT%", "Shrunk Gain"],
            top_ft_rows;
            caption = "Table 3: Top Empirical Bayes NBA Free Throw career improvers (shrunk Year 1 → Year 8 gain among qualified multi-season careers).",
        ),
        DOM.p(
            "To make the model's individual trajectories tangible, Figure 6 displays nine iconic NBA legends spanning eras and archetypes — Stephen Curry, LeBron James, Kevin Durant, Tracy McGrady, Kobe Bryant, Kawhi Leonard, Shaquille O'Neal, Allen Iverson, and Yao Ming. Together they capture the full spectrum of NBA shooting development: all-time sharpshooters like Curry, Durant, and Bryant polishing already-elite baselines; major climbers like Leonard, Iverson, and Yao Ming achieving tier-jumping leaps; LeBron James holding a remarkably flat line for over two decades; and Shaquille O'Neal illustrating the declining tail.",
        ),
        figure_block(
            joinpath(fig_dir, "fig6_player_trajectories_ft.svg");
            number = "Figure 6",
            title = "Nine NBA Legends: Seasonal FT% vs. GLMM Fitted-Skill Trajectories (1996–2025)",
            caption = "Raw seasonal FT% (bubbles sized by FTA, $(tex("\\pm 1")) binomial SE bars), with the red line showing each player's random-slope GLMM fitted latent-skill curve.",
        ),
    ]

    top_3p_rows = [
        [
            string(idx),
            r["player_name"],
            r["position_group"],
            string(r["rookie_season"]),
            _fmt_int(r["total_attempts"]),
            _fmt_pct(r["implied_y1_pct"]),
            _fmt_pct(r["implied_cmp_pct"]),
            _fmt_delta_pct(r["implied_gain_pp"]; digits = 1),
        ] for (idx, r) in enumerate(tp["top_improvers"])
    ]

    sec7 = [
        DOM.h2("7. Beyond Free Throws: Three-Point Accuracy, Era Revolution & Positions"),
        DOM.p(
            "Free throws test mechanics in isolation; three-point shooting tests mechanics under game speed, defensive closeouts, and evolving roles. In our 3P% random-slope GLMM ($(_fmt_int(ds["tp_panel_rows"])) player-seasons), within-player three-point accuracy also climbs significantly with experience ($(tex("\\hat{\\beta}_1 = $(_fmt_num(tp_slope["estimate"])),\\; \\mathrm{SE} = $(_fmt_num(tp_slope["se"])),\\; p $(_fmt_pval_eq(tp_slope["p_value"]))"))), lifting a hypothetical 35% rookie baseline by $(_fmt_delta_pct(tp_g8["delta_pp"])) by Year 8.",
        ),
        DOM.p(
            "Meanwhile, modeling individual three-point attempt rate ($(tex("\\mathrm{3PAr}"))) reveals a striking contrast: although Figure 2 shows league-wide $(tex("\\mathrm{3PAr}")) doubled over thirty years (21.2% → 42.1%), once we strip out the league-wide era tide via season fixed effects $(tex("\\gamma_t")), ",
            DOM.strong("a typical player's personal 3PAr relative to that season's league average is virtually flat — even slightly negative and statistically insignificant"),
            " ($(tex("\\hat{\\beta}_1 = $(_fmt_num(par_slope["estimate"])),\\; p $(_fmt_pval_eq(par_slope["p_value"]))")); $(_fmt_delta_pct(par_g8["delta_pp"]; digits = 1)) by Year 8 for a 25% 3PAr baseline). That shows the doubling of three-point share is primarily ",
            DOM.strong("an era-wide tactical revolution"),
            " (rookies and veterans shooting more threes together with the era) rather than an individual aging trajectory (as core stars take on more usage, they sometimes develop more midrange shots and rim attacks, slightly diluting their personal three-point share).",
        ),
        DOM.p(
            "Crucially, when we explicitly control for both seasonal 3P attempt volume $(tex("\\ln(1 + \\mathrm{3PA}_{it})")) and $(tex("\\mathrm{3PAr}_{it}")) inside the 3P% accuracy model, the experience effect stays strongly positive ($(tex("\\hat{\\beta}_1 = $(_fmt_num(tp_vol_slope["estimate"])),\\; p $(_fmt_pval_eq(tp_vol_slope["p_value"]))"))) — confirming that genuine perimeter shooting accuracy improves with NBA experience even after accounting for era and shot diet.",
        ),
        figure_block(
            joinpath(fig_dir, "fig4_aging_3p.svg");
            number = "Figure 4",
            title = "Model-Predicted 3P% Trajectories for Three Hypothetical Rookie Baselines",
            caption = "As in Figure 3, these three lines evaluate the same global 3P% Binomial GLMM at hypothetical 30%, 35%, and 40% Year-1 baselines (95% CI ribbons), overlaid with unconstrained yearly factor estimates anchored at 35%.",
        ),
        figure_block(
            joinpath(fig_dir, "fig7_position_comparison.svg");
            number = "Figure 7",
            title = "Guards vs. Forwards vs. Centers: Shooting Development by Position",
            caption = "Position-moderated Binomial GLMM trajectories comparing how Guards, Forwards, and Centers develop both FT% (Panel A) and 3P% (Panel B) over their careers.",
        ),
        data_table(
            ["Rank", "Player", "Pos", "Debut", "Career 3PA", "Est. Yr 1 3P%", "Est. Yr 8 3P%", "Shrunk Gain"],
            top_3p_rows;
            caption = "Table 4: Top Empirical Bayes NBA Three-Point career improvers (shrunk Year 1 → Year 8 gain among qualified careers).",
        ),
    ]

    cs = get(res, "case_studies", Dict())
    cs_players = get(cs, "players", Any[])
    lopez = get(cs, "lopez_split", Dict())
    cs_rows = [
        [
            r["group"] == "improver" ? "Right Tail (Improver)" : "Left Tail (Decliner)",
            r["player_name"],
            r["position_group"],
            _fmt_int(r["total_fta"]),
            "$(_fmt_pct(r["early3_ft"])) → $(_fmt_pct(r["late3_ft"]))",
            "$(_fmt_pct(r["early3_3p"])) ($(_fmt_int(r["early3_3pa"]))) → $(_fmt_pct(r["late3_3p"])) ($(_fmt_int(r["late3_3pa"])))",
            _fmt_delta_pct(r["ft_gain_blup"]; digits = 1),
        ] for r in cs_players
    ]

    sec8 = [
        DOM.h2("8. Tale of Two Tails: Legendary Improvers vs. Superstar Decliners"),
        DOM.p(
            "Because Figure 5 reveals such a wide spread of individual outcomes, nothing illuminates the basketball mechanics behind our model better than inspecting both tails of the distribution side by side. In the upper tail sit three famous shooting transformations — Jason Kidd, Kawhi Leonard, and Brook Lopez. In the lower tail of our Empirical Bayes FT% distribution sit three decorated MVP and Finals MVP superstars with massive 3,900–7,300+ FTA samples — Andre Iguodala, Giannis Antetokounmpo, and Russell Westbrook.",
        ),
        data_table(
            ["Tail", "Player", "Pos", "Career FTA", "First 3 → Last 3 FT%", "First 3 → Last 3 3P% (3PA)", "GLMM Yr 1→8 FT%"],
            cs_rows;
            caption = "Table 5: Early- vs. late-career observed shooting and Empirical Bayes GLMM FT% trajectories for three iconic improvers and three high-profile decliners (1996–2025 sample).",
        ),
        figure_block(
            joinpath(fig_dir, "fig8_extremes_case_studies.svg");
            number = "Figure 8",
            title = "Two Tails of Shooting Development: Iconic Improvers (Top) vs. Notable Decliners (Bottom)",
            caption = "Top row: Jason Kidd, Kawhi Leonard, and Brook Lopez. Bottom row: Andre Iguodala, Giannis Antetokounmpo, and Russell Westbrook — all high-volume careers (3,900+ FTA each) confirming genuine downward free-throw drift rather than small-sample noise.",
        ),
        DOM.h3("Upper Tail: Three Distinct Paths to Shooting Transformation"),
        DOM.p(
            "• Jason Kidd: Famously mocked early in his career as 'Ason Kidd' (no jumper), Kidd lifted his FT% in our sample from 75.0% in his first three seasons to 84.3% in his final three (GLMM shrunk change +5.5%) while doubling his three-point volume and maintaining accuracy, becoming a championship-winning floor-spacing point guard for Dallas late in his career.",
        ),
        DOM.p(
            "• Kawhi Leonard: A classic template for shooting-coach refinement. Working with San Antonio Spurs shooting coach Chip Engelland, Leonard stabilized and refined his shooting mechanics, climbing from 80.3% FT% in his first three seasons to 86.6% in his most recent three (GLMM Year 1→8 +7.1%), while raising his 3P% from 37.6% to 41.5%.",
        ),
        DOM.p(
            "• Brook Lopez: Illustrates another illuminating path of development — 'range unlock.' Unlike the first two, Lopez entered the NBA with elite free-throw touch (80.1% in his first three seasons and over 80% for his career), yet attempted only $(_fmt_int(get(lopez, "early_3pa", 31))) total three-pointers across his first eight seasons ($(_fmt_int(get(lopez, "early_3pm", 3))) makes). From Year 9 onward, he expanded into reliable perimeter range while preserving his free-throw accuracy, attempting $(_fmt_int(get(lopez, "late_3pa", 3024))) threes and making $(_fmt_int(get(lopez, "late_3pm", 1072))) ($(_fmt_pct(get(lopez, "late_3p_pct", 0.354)))) — echoing the practical observation that strong free-throw touch often signals latent three-point upside.",
        ),
        DOM.h3("Lower Tail: Why Even MVPs and Finals MVPs Can Regress at the Line"),
        DOM.p(
            "• Andre Iguodala: The 2015 Finals MVP shot a crisp 78.5% FT over his first three seasons before sliding to 68.9% in his final three (GLMM Year 1→8 shrunk change -12.2% across 3,918 FTA), suggesting that cumulative injuries, altered shooting rhythm, and confidence swings can contribute to long-term decline even among solid free-throw shooters.",
        ),
        DOM.p(
            "• Giannis Antetokounmpo: A two-time regular-season MVP and 2021 Finals MVP. Across his first three seasons, with a leaner frame and fluid mechanics, he shot 72.1% FT (peaking near 77% in Year 3), before adding substantial muscle mass to dominate the paint and repeatedly tweaking his form, sliding to 64.0% in his most recent three seasons (GLMM -9.7% across 7,134 FTA) — often cited as a case where major physical changes and form adjustments coincided with declining shooting accuracy.",
        ),
        DOM.p(
            "• Russell Westbrook: The 2017 regular-season MVP shot 81.6% FT over his first three seasons and remained an 82%–85% free-throw shooter during his Oklahoma City Thunder peak. After the NBA's 2017–18 rule prohibited his signature walk past the three-point line between free throws, his FT% declined noticeably, falling to 66.5% in his latest three seasons (GLMM -8.5% across 7,352 FTA) — a parallel shift suggesting free-throw consistency may be sensitive to fixed rhythms and pre-shot routines (alongside aging, hand injuries, and role changes).",
        ),
    ]

    sec9 = [
        DOM.h2("9. Conclusion & Full Reproducibility"),
        DOM.p(
            "Looking back at that HoopChina post from ten years ago, today's statistical verdict both confirms the original intuition and refines the details: NBA shooting genuinely is a trainable skill. Improvement is concentrated in Years 1 through 5 (following a logarithmic learning pattern), withstands controls for survivorship selection, overdispersion, era drift, and shot volume, and shows up both at the free-throw line and beyond the arc. At the same time, it is never automatic or strictly one-directional — a typical player's model-estimated net career gain is roughly +2% to +4%, with legends like Jason Kidd, Kawhi Leonard, and Brook Lopez rewriting their scouting labels in the right tail, while the superstar declines in the lower tail remind us that shooting touch is equally fragile and requires lifelong maintenance.",
        ),
        DOM.div(
            "# Run unit tests, recompute statistical models, and build the bilingual site:\n" *
            "julia --project=. -e 'using Pkg; Pkg.test()'\n" *
            "julia --project=articles articles/shooting/run.jl\n" *
            "julia --project=site site/build.jl",
            ;
            class = "formula-box",
        ),
    ]

    return [
        hero,
        kpis,
        verdict,
        DOM.article(sec1..., sec2..., sec3..., sec4..., sec5..., sec6..., sec7..., sec8..., sec9...),
    ]
end
