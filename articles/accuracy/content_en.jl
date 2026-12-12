# English prose, tables, and captions for Topic 4: Shooting Accuracy Inference & Prediction
# Synchronized 1-to-1 with content_zh.jl on the exact same results.json keys and SVG figures.

function _acc_scenario_3pt_en(lbl::AbstractString)
    return lbl
end

function _acc_scenario_ft_en(lbl::AbstractString)
    return lbl
end

function _acc_streak_lbl_en(lbl::AbstractString)
    lbl == "Isolated 10/10" && return "Isolated 10/10 (no search window)"
    lbl == "Isolated 5/5" && return "Isolated 5/5 (no search window)"
    lbl == "N = 20" && return "Within " * tex("N = 20") * " shots"
    lbl == "N = 30" && return "Within " * tex("N = 30") * " shots"
    lbl == "N = 50" && return "Within " * tex("N = 50") * " shots"
    lbl == "N = 100" && return "Within " * tex("N = 100") * " shots"
    lbl == "N = 200" && return "Within " * tex("N = 200") * " shots"
    lbl == "First hit T10 = 50" && return "Stopping rule: first 10-streak at shot 50"
    lbl == "First hit T5 = 50" && return "Stopping rule: first 5-streak at shot 50"
    return lbl
end

function _acc_est_en(name::AbstractString)
    name == "Raw Year-t" && return "Raw Year-" * tex("t")
    return name
end

function _acc_proto_en(name::AbstractString)
    name == "Full Counts (makes / N)" && return "Full Counts (" * tex("k / N") * ")"
    name == "Waiting Time (T_k <= N)" && return "Waiting Time (" * tex("T_5 \\le N") * ")"
    name == "Binary Streak (L_N >= k)" && return "Binary Streak (" * tex("L_N \\ge 5") * ")"
    return name
end

function _acc_regime_en(reg::AbstractString, pnm::AbstractString)
    reg == "i.i.d. Baseline" && return "i.i.d. Baseline (no volatility, no hot hand)"
    if reg == "Session Overdispersion"
        val = strip(split(pnm, "=")[end])
        return "Session Overdispersion (" * tex("\\sigma_{\\text{logit}} = $(val)") * ")"
    end
    if reg == "Markov Hot Hand"
        val = strip(split(pnm, "=")[end])
        return "1st-Order Markov Hot Hand (" * tex("\\Delta_{\\text{logit}} = +$(val)") * ")"
    end
    return reg
end

function accuracy_content_en(res::AbstractDict, fig_dir::AbstractString)
    ds = res["dataset"]
    ps = res["precision_and_stabilization"]
    bs = res["bayesian_shrinkage"]
    si = res["streak_inverse"]
    nba = res["nba_empirical"]
    ctx = res["context_and_scouting"]
    figs = res["figures"]

    prec_rows = ps["precision_table"]
    p35_n20 = _acc_find_by2(prec_rows, "target_p", 0.35, "n_shots", 20)
    p35_n100 = _acc_find_by2(prec_rows, "target_p", 0.35, "n_shots", 100)
    p35_n400 = _acc_find_by2(prec_rows, "target_p", 0.35, "n_shots", 400)
    p75_n100 = _acc_find_by2(prec_rows, "target_p", 0.75, "n_shots", 100)

    priors = ps["population_priors"]
    pr_nba_3p = _acc_find_by(priors, "name", "NBA 3PT")
    pr_var_3p = _acc_find_by(priors, "name", "Varsity / Gym 3PT")
    pr_am_3p = _acc_find_by(priors, "name", "Pickup / Amateur 3PT")
    pr_am_ft = _acc_find_by(priors, "name", "Pickup / Amateur FT")

    ft_wait = si["ft_waiting_table"]
    ft_w75 = _acc_find_by(ft_wait, "true_p", 0.75)
    ft_w80 = _acc_find_by(ft_wait, "true_p", 0.80)
    ft_w85 = _acc_find_by(ft_wait, "true_p", 0.85)
    ft_w90 = _acc_find_by(ft_wait, "true_p", 0.90)

    tp_wait = si["tp_waiting_table"]
    tp_w35 = _acc_find_by(tp_wait, "true_p", 0.35)
    tp_w40 = _acc_find_by(tp_wait, "true_p", 0.40)
    tp_w50 = _acc_find_by(tp_wait, "true_p", 0.50)
    tp_w60 = _acc_find_by(tp_wait, "true_p", 0.60)

    ft_posts = si["ft_10_posteriors"]
    ft_p_iso = _acc_find_by(ft_posts, "label", "Isolated 10/10")
    ft_p_50 = _acc_find_by(ft_posts, "label", "N = 50")
    ft_p_100 = _acc_find_by(ft_posts, "label", "N = 100")

    tp_posts = si["tp_5_posteriors"]
    tp_p_iso = _acc_find_by(tp_posts, "label", "Isolated 5/5")
    tp_p_100 = _acc_find_by(tp_posts, "label", "N = 100")
    tp_p_200 = _acc_find_by(tp_posts, "label", "N = 200")

    stop_posts = si["stopping_rule_posteriors"]
    stop_ft50 = _acc_find_by(stop_posts, "label", "First hit T10 = 50")
    stop_tp50 = _acc_find_by(stop_posts, "label", "First hit T5 = 50")

    nba_stab = nba["stabilization"]
    stab_ft = _acc_find_by(nba_stab, "shot_type", "Free Throw")
    stab_3p = _acc_find_by(nba_stab, "shot_type", "3-Pointers (All)")
    stab_c3 = _acc_find_by(nba_stab, "shot_type", "Corner 3")
    stab_atb = _acc_find_by(nba_stab, "shot_type", "Above-the-Break 3")

    e3 = nba["early_3pt_metrics"]
    e3_25_mle = _acc_find_by2(e3, "n_obs", 25, "estimator", "Raw MLE")
    e3_25_eb = _acc_find_by2(e3, "n_obs", 25, "estimator", "Empirical Bayes")
    e3_100_mle = _acc_find_by2(e3, "n_obs", 100, "estimator", "Raw MLE")
    e3_100_eb = _acc_find_by2(e3, "n_obs", 100, "estimator", "Empirical Bayes")
    e3_100_mul = _acc_find_by2(e3, "n_obs", 100, "estimator", "Multi-Signal EB")

    c3_rows = nba["cross_3pt_metrics"]
    c3_mle = _acc_find_by(c3_rows, "estimator", "Raw Year-t")
    c3_eb = _acc_find_by(c3_rows, "estimator", "Empirical Bayes")
    c3_mul = _acc_find_by(c3_rows, "estimator", "Multi-Signal EB")

    sv3_rows = nba["streak_validation_3pt"]
    sv3_36_40 = _acc_find_by(sv3_rows, "accuracy_bin", "36% – 40%")
    sv3_ge40 = _acc_find_by(sv3_rows, "accuracy_bin", ">= 40%")

    ex_rows = nba["notable_100_3pa_examples"]
    jokic_ex = _acc_find_by(ex_rows, "player_name", "Nikola Jokic")

    sens3 = si["sensitivity_3pt"]
    sens3_od35 = _acc_find_by2(sens3, "regime", "Session Overdispersion", "param_val", 0.35)
    sens3_mk30 = _acc_find_by2(sens3, "regime", "Markov Hot Hand", "param_val", 0.30)

    pr_rows = ctx["scouting_protocols"]
    pr_40_full = _acc_find_by2(pr_rows, "true_p", 0.4, "protocol", "Full Counts (makes / N)")
    pr_40_wait = _acc_find_by2(pr_rows, "true_p", 0.4, "protocol", "Waiting Time (T_k <= N)")
    pr_40_bin = _acc_find_by2(pr_rows, "true_p", 0.4, "protocol", "Binary Streak (L_N >= k)")

    hero = DOM.section(
        DOM.span("Topic 4 · Accuracy Inference & Prediction"; class = "topic-badge"),
        DOM.h1("10 Free Throws in a Row & 5 Straight Threes: What Can Small Samples Actually Tell Us About True Shooting Skill?"; class = "article-title"),
        DOM.p(
            "Going 4-for-6 in a pickup game, hitting five consecutive threes during a one-hour workout, or knocking down 10 straight free throws in warmups—how much do these finite snapshots reveal about a shooter's true underlying accuracy? " *
            "Combining exact binomial sampling theory, Empirical Bayes shrinkage, Markov-chain streak inversion, and $(ds["season_label"]) NBA play-by-play data ($(_acc_fmt_int(ds["n_total_shots"])) shots) plus $(ds["season_min"])–$(ds["season_max"]) multi-season records, we quantify how many shots it takes to know who can really shoot.",
            class = "article-subtitle",
        ),
        DOM.div(
            DOM.span("Empirical Data: $(ds["season_label"]) PBP ($(_acc_fmt_int(ds["n_3pt"])) 3PA / $(_acc_fmt_int(ds["n_ft"])) FTA)"),
            DOM.span("Methods: Beta-Binomial EB · Exact Markov Streak Chains · 21-pt Gauss–Hermite Sensitivity"),
            DOM.span("Contexts: Pickup Games · 1-Hour Practice · NBA Out-of-Sample Benchmarks");
            class = "article-meta",
        );
        class = "hero",
    )

    kpis = kpi_grid(
        [
            (
                label = "Expected Shots for 10 Straight FTs",
                value = "$(_acc_fmt_num(ft_w80["expected_shots"]; digits = 1)) shots",
                note = "An 80% FT shooter needs only $(_acc_fmt_num(ft_w80["expected_shots"]; digits = 1)) attempts on average; even a 75% shooter hits 10 straight $(_acc_fmt_pct(ft_w75["prob_n50"])) of the time in 50 shots",
            ),
            (
                label = "5-Make 3PT Streak in 200 Shots",
                value = _acc_fmt_pct(tp_w35["prob_n200"]),
                note = "Even a true 35% shooter sees a 5-make streak nearly half the time in a 200-shot hour; usually only frequent streaks within ~30 shots point toward ~55%–60% gym accuracy",
            ),
            (
                label = "NBA 3PT 50% Reliability (" * tex("N_{50}") * ")",
                value = "$(_acc_fmt_int(stab_3p["n_50"])) 3PA",
                note = "Above-the-break 3s require $(_acc_fmt_int(stab_atb["n_50"])) attempts for 50% signal reliability, versus just $(_acc_fmt_int(stab_ft["n_50"])) for NBA free throws",
            ),
            (
                label = "Out-of-Sample 3PT RMSE (First 100 3PA)",
                value = "$(_acc_fmt_pct(e3_100_eb["rmse_weighted"]; digits = 2)) vs. $(_acc_fmt_pct(e3_100_mle["rmse_weighted"]; digits = 2))",
                note = "Empirical Bayes shrinkage substantially lowers rest-of-season prediction error over Raw MLE (at 25 3PA, RMSE drops from $(_acc_fmt_pct(e3_25_mle["rmse_weighted"]; digits = 2)) to $(_acc_fmt_pct(e3_25_eb["rmse_weighted"]; digits = 2)))",
            ),
        ]
    )

    verdict = callout_box(
        "Core Verdict: Small Samples Mislead, But Hidden Denominators in Streaks Mislead More",
        [
            "Evaluating shooting from limited observation triggers two opposite intuition traps: treating 10–30 shots from one pickup run as a stable measure of talent, or inferring a shooter's true rate from memorable streaks ('10 straight free throws feels easy' / '5 straight threes in practice') while ignoring the hidden search window " *
                tex("N") *
                ". Exact Markov-chain calculation shows an 80% free-throw shooter completes a 10-make streak $(_acc_fmt_pct(ft_w80["prob_n50"])) of the time within 50 shots and $(_acc_fmt_pct(ft_w80["prob_n100"])) within 100 shots; a 40% three-point shooter hits 5 straight $(_acc_fmt_pct(tp_w40["prob_n200"])) of the time in a 200-shot session.",
            "How quickly sample percentages separate shooters depends on the ratio of true population spread to binomial noise. In the NBA, elite selection narrows true 3PT standard deviation (empirically estimated at $(_acc_fmt_pct(stab_3p["true_sd"])) from 2024–25 data), so it takes $(_acc_fmt_int(stab_3p["n_50"])) attempts before half of observed differences across players reflect true skill rather than luck (the 50% reliability bar). By contrast, because pickup courts lack a public shot-tracking database, modeling a typical recreational skill spread (15% to 55%, modeled with an assumed reference SD of $(_acc_fmt_pct(pr_am_3p["sd"]))) reaches the same 50% reliability bar in roughly $(_acc_fmt_int(pr_am_3p["effective_n"])) attempts.",
            "If you only observe 100 shots to evaluate a friend, count total makes and attempts (" *
                tex("k / N") *
                ") rather than tracking streaks alone. For a 40% shooter, judging solely by whether a 5-make streak occurred inflates RMSE to $(_acc_fmt_pct(pr_40_bin["rmse"]; digits = 2)), with a relative information efficiency of just $(_acc_fmt_pct(pr_40_bin["relative_efficiency"]))—meaning that watching 100 shots and recording only the streak extracts roughly as much statistical information as recording full make/miss counts on just 22 shots.",
        ];
        kind = :verdict,
    )

    sec1 = DOM.section(
        DOM.h2("1. What Can One Pickup Game or Practice Hour Tell Us? Sampling Error & Stabilization"),
        DOM.p(
            "Under independent trials with constant make probability ",
            tex("p"),
            ", makes in ",
            tex("N"),
            " shots follow ",
            tex("K \\sim \\text{Binomial}(N, p)"),
            ", with standard error ",
            tex("\\sqrt{p(1-p)/N}"),
            ". That ",
            tex("1/\\sqrt{N}"),
            " scaling leaves considerable uncertainty at recreational volumes: at true ",
            tex("p = 35\\%"),
            ", an ",
            tex("N = 20"),
            "-shot pickup sample carries a 95% Wilson CI half-width of ",
            tex("\\pm"),
            " $(_acc_fmt_pct(p35_n20["wilson_half_width"]; digits = 1)) (anything from 16% to 54% is routine noise). Even ",
            tex("N = 100"),
            " shots leaves ",
            tex("\\pm"),
            " $(_acc_fmt_pct(p35_n100["wilson_half_width"]; digits = 1)), and narrowing precision within ",
            tex("\\pm 5\\%"),
            " requires roughly $(_acc_fmt_int(p35_n400["n_shots"])) attempts.",
        ),
        DOM.p(
            "Crucially, the sample size needed to rank shooters against peers depends on ",
            DOM.strong("how dispersed true talent is in that population"),
            ". Modeling player talent with a prior distribution (our initial belief about how accuracy varies across that group before watching a specific player) ",
            tex("p_i \\sim \\text{Beta}(\\alpha_0, \\beta_0)"),
            " with effective prior sample size ",
            tex("M_0 = \\alpha_0 + \\beta_0 = \\frac{\\mu(1-\\mu)}{\\sigma_{\\text{true}}^2} - 1"),
            ", classical test reliability—the share of observed variance driven by true skill—equals the Empirical Bayes shrinkage weight:",
        ),
        tex_block("R(N) = \\frac{\\text{Var}(p_i)}{\\text{Var}(\\hat{p}_i)} = \\frac{N}{N + M_0}, \\qquad N_{50} = M_0, \\quad N_{80} = 4 M_0."),
        DOM.p(
            "This formula explains a clear empirical contrast: ",
            DOM.strong("why pickup basketball separates shooters much faster than the NBA"),
            ". NBA shooters sit inside a tight talent band (empirically estimated prior SD ≈ $(_acc_fmt_pct(pr_nba_3p["sd"])), ",
            tex("M_0 \\approx $(_acc_fmt_int(pr_nba_3p["effective_n"]))"),
            "). Because amateur gyms lack a centralized shot-tracking dataset, we assign stylized reference assumptions for varsity/open-gym players (assumed SD ≈ $(_acc_fmt_pct(pr_var_3p["sd"])), ",
            tex("M_0 \\approx $(_acc_fmt_int(pr_var_3p["effective_n"]))"),
            ") and general pickup players spanning 15% to 55% (assumed SD ≈ $(_acc_fmt_pct(pr_am_3p["sd"])), ",
            tex("M_0 \\approx $(_acc_fmt_int(pr_am_3p["effective_n"]))"),
            "). As long as recreational skill spread is substantially wider than the NBA's (even across 10%–15% SD), 100 practice threes already reach $(_acc_fmt_pct(100 / (100 + pr_am_3p["effective_n"]))) reliability among pickup shooters, yet remain under 50% reliability in the NBA.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig1_sample_size_stabilization"]);
            number = "Figure 1",
            title = "Binomial Sampling Precision and Population Signal Reliability Curves",
            caption = "Panel A plots 95% Wilson confidence interval half-width versus attempt count " *
                tex("N") *
                " across baseline accuracies " *
                tex("p") *
                "; Panel B plots signal reliability " *
                tex("R(N) = N / (N + M_0)") *
                " versus " *
                tex("N") *
                ", showing how wider assumed recreational skill spread accelerates stabilization.",
        ),
        data_table(
            ["True Accuracy / Context", "Shots (" * tex("N") * ")", "95% CI Half-Width", "Practical Interpretation"],
            [
                ["35% 3PT (single pickup game)", "20", _acc_fmt_pct(p35_n20["wilson_half_width"]; digits = 1), "Large single-game sampling swings easily mask true differences among similar shooters"],
                ["35% 3PT (1-hour gym session)", "100", _acc_fmt_pct(p35_n100["wilson_half_width"]; digits = 1), "Separates weak from strong amateur shooters, but cannot distinguish 35% vs. 42%"],
                ["35% 3PT (high-precision benchmark)", "400", _acc_fmt_pct(p35_n400["wilson_half_width"]; digits = 1), "Approaches the threshold where 3PT% reflects mostly skill"],
                ["75% FT (100-shot test)", "100", _acc_fmt_pct(p75_n100["wilson_half_width"]; digits = 1), "Lower binomial variance away from 50% yields much tighter estimates"],
            ];
            caption = "Table 1: Binomial sample-size precision benchmarks across shooting contexts.",
        ),
    )

    lkp3_rows = [
        [
            _acc_scenario_3pt_en(r["label"]),
            _acc_fmt_pct(r["obs_pct"]),
            _acc_fmt_pct(r["post_mean"]),
            _acc_fmt_ci(r["ci95_low"], r["ci95_high"]),
            _acc_fmt_pct(r["shrinkage_weight"]),
            "$(r["pred10_low"])–$(r["pred10_high"]) makes (mean $(_acc_fmt_num(r["pred10_mean"]; digits = 1)))",
        ] for r in bs["lookup_3pt"]
    ]
    lkpf_rows = [
        [
            _acc_scenario_ft_en(r["label"]),
            _acc_fmt_pct(r["obs_pct"]),
            _acc_fmt_pct(r["post_mean"]),
            _acc_fmt_ci(r["ci95_low"], r["ci95_high"]),
            _acc_fmt_pct(r["shrinkage_weight"]),
            "$(r["pred10_low"])–$(r["pred10_high"]) makes (mean $(_acc_fmt_num(r["pred10_mean"]; digits = 1)))",
        ] for r in bs["lookup_ft"]
    ]
    sc_4_6 = bs["lookup_3pt"][1]
    sc_55_100 = bs["lookup_3pt"][4]

    sec2 = DOM.section(
        DOM.h2("2. Empirical Bayes Shrinkage: Inverting Limited Observations Into True Accuracy"),
        callout_box(
            "Primer: Priors, Posteriors, and the Conjugate Beta-Binomial Framework",
            [
                "Bayesian inference formalizes how we blend background context with small samples using three ingredients: (1) the Prior: our initial probability distribution over a shooter's true rate " *
                    tex("p") *
                    " before watching them shoot, anchored to their peer group; (2) the Likelihood: the Binomial probability " *
                    tex("P(K \\mid N, p) = \\binom{N}{K} p^K (1-p)^{N-K}") *
                    " of observing " *
                    tex("K") *
                    " makes in " *
                    tex("N") *
                    " shots given true accuracy " *
                    tex("p") *
                    "; and (3) the Posterior: the updated distribution " *
                    tex("P(p \\mid K, N) \\propto P(K \\mid N, p)\\,P(p)") *
                    " obtained by combining the prior and observed shots via Bayes' rule.",
                "Why use a " *
                    tex("\\text{Beta}(\\alpha_0, \\beta_0)") *
                    " prior—and why call it 'conjugate'? Defined on " *
                    tex("[0, 1]") *
                    " with density proportional to " *
                    tex("p^{\\alpha_0 - 1}(1-p)^{\\beta_0 - 1}") *
                    ", the Beta distribution acts just like pseudo-counts already on the scoreboard before the workout begins: " *
                    tex("\\alpha_0") *
                    " virtual makes and " *
                    tex("\\beta_0") *
                    " virtual misses, totaling an effective prior sample size " *
                    tex("M_0 = \\alpha_0 + \\beta_0") *
                    ". Multiplying this Beta prior by the Binomial likelihood " *
                    tex("p^K (1-p)^{N-K}") *
                    " simply adds the exponents, yielding another Beta distribution " *
                    tex("\\text{Beta}(\\alpha_0 + K,\\; \\beta_0 + N - K)") *
                    ". Because the posterior stays in the exact same distribution family with closed-form addition, Beta and Binomial form a conjugate pair.",
                "Finally, 'Empirical Bayes' simply means estimating the prior parameters " *
                    tex("(\\alpha_0, \\beta_0)") *
                    " from population-level data rather than guessing arbitrarily, and integrating over the posterior produces a calibrated posterior predictive distribution for future attempts.",
            ];
            kind = :insight,
        ),
        DOM.p(
            "Treating raw ",
            tex("K / N"),
            " as true skill tends in expectation to systematically overstate hot starts and understate cold spells. Under the conjugate Beta-Binomial framework above with prior ",
            tex("\\text{Beta}(\\alpha_0, \\beta_0)"),
            " (mean ",
            tex("\\mu_0"),
            ", effective sample size ",
            tex("M_0 = \\alpha_0 + \\beta_0"),
            "), observing ",
            tex("K"),
            " makes in ",
            tex("N"),
            " shots produces the exact posterior ",
            tex("\\text{Beta}(\\alpha_0 + K,\\; \\beta_0 + N - K)"),
            ", shrinking the raw rate smoothly toward the population mean:",
        ),
        tex_block("\\mathbb{E}[p \\mid K, N] = w \\cdot \\frac{K}{N} + (1 - w) \\cdot \\mu_0, \\qquad w = \\frac{N}{N + M_0}."),
        DOM.p(
            "Under the pickup/open-gym 3PT reference prior (mean $(_acc_fmt_pct(pr_am_3p["mean"])), ",
            tex("M_0 \\approx $(_acc_fmt_int(pr_am_3p["effective_n"]))"),
            "), going 4-for-6 ($(_acc_fmt_pct(sc_4_6["obs_pct"]))) carries only $(_acc_fmt_pct(sc_4_6["shrinkage_weight"])) data weight, pulling the posterior mean down to $(_acc_fmt_pct(sc_4_6["post_mean"])) (95% CI $(_acc_fmt_ci(sc_4_6["ci95_low"], sc_4_6["ci95_high"]))). By contrast, shooting 55-for-100 ($(_acc_fmt_pct(sc_55_100["obs_pct"]))) in a full 1-hour workout commands $(_acc_fmt_pct(sc_55_100["shrinkage_weight"])) weight, anchoring the posterior mean at $(_acc_fmt_pct(sc_55_100["post_mean"])) (95% CI $(_acc_fmt_ci(sc_55_100["ci95_low"], sc_55_100["ci95_high"]))). Using the Beta-Binomial posterior predictive distribution also yields calibrated forecasts for the next 10 attempts.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig2_bayesian_shrinkage"]);
            number = "Figure 2",
            title = "Empirical Bayes Shrinkage Across Realistic Pickup and Practice Scenarios",
            caption = "Hollow circles mark raw observed percentages; solid blue dots and horizontal bars show posterior means and 95% credible intervals under pickup/amateur reference priors (3PT mean 35%, " *
                tex("M_0 = 15") *
                "; FT mean 68%, " *
                tex("M_0 = 10") *
                ").",
        ),
        data_table(
            ["3-Point Observation Scenario", "Raw %", "Posterior Mean", "95% Credible Interval", "Data Weight", "Next-10 Forecast (10%–90%)"],
            lkp3_rows;
            caption = "Table 2: Posterior accuracy lookup table for pickup and gym 3-point observations.",
        ),
        data_table(
            ["Free-Throw Observation Scenario", "Raw %", "Posterior Mean", "95% Credible Interval", "Data Weight", "Next-10 Forecast (10%–90%)"],
            lkpf_rows;
            caption = "Table 3: Posterior accuracy lookup table for free-throw observations.",
        ),
    )

    ft_wait_tbl_rows = [
        [
            _acc_fmt_pct(r["true_p"]; digits = 0),
            "$(_acc_fmt_num(r["expected_shots"]; digits = 1)) shots",
            _acc_fmt_pct(r["prob_n30"]),
            _acc_fmt_pct(r["prob_n50"]),
            _acc_fmt_pct(r["prob_n100"]),
        ] for r in ft_wait
    ]
    tp_wait_tbl_rows = [
        [
            _acc_fmt_pct(r["true_p"]; digits = 0),
            "$(_acc_fmt_num(r["expected_shots"]; digits = 1)) shots",
            _acc_fmt_pct(r["prob_n30"]),
            _acc_fmt_pct(r["prob_n50"]),
            _acc_fmt_pct(r["prob_n100"]),
            _acc_fmt_pct(r["prob_n200"]),
        ] for r in tp_wait
    ]
    ft_post_tbl_rows = [
        [
            _acc_streak_lbl_en(r["label"]),
            _acc_fmt_pct(r["post_mean"]),
            _acc_fmt_pct(r["post_median"]),
            _acc_fmt_ci(r["ci80_low"], r["ci80_high"]),
            _acc_fmt_ci(r["ci95_low"], r["ci95_high"]),
        ] for r in vcat(ft_posts, [stop_ft50])
    ]
    tp_post_tbl_rows = [
        [
            _acc_streak_lbl_en(r["label"]),
            _acc_fmt_pct(r["post_mean"]),
            _acc_fmt_pct(r["post_median"]),
            _acc_fmt_ci(r["ci80_low"], r["ci80_high"]),
            _acc_fmt_ci(r["ci95_low"], r["ci95_high"]),
        ] for r in vcat(tp_posts, [stop_tp50])
    ]

    sec3 = DOM.section(
        DOM.h2("3. The Streak-Inversion Trap: What Do 'Easy 10-Streak FTs' and '5-Streak 3s' Really Mean?"),
        DOM.p(
            "Now return to the motivating question: feeling that 'making 10 free throws in a row is not hard,' or easily witnessing a friend hit '5 threes in a row' during practice. The critical statistical distinction is that ",
            DOM.strong("these observations do not mean '10-for-10 on a single isolated trial'—they mean 'at least one streak of length " * tex("k") * " occurred inside a larger session of " * tex("N") * " shots'"),
            " (",
            tex("L_N \\ge k"),
            "). Under i.i.d. ",
            tex("\\text{Bernoulli}(p)"),
            " shots, the expected waiting time ",
            tex("T_k"),
            " to hit the first ",
            tex("k"),
            "-make streak has an exact closed-form solution:",
        ),
        tex_block("\\mathbb{E}[T_k \\mid p] = \\frac{p^{-k} - 1}{1 - p}."),
        DOM.p(
            DOM.strong("Mean waiting time vs. 50% completion probability (median): "),
            "Note that 'expected' (",
            tex("\\mathbb{E}[T_k \\mid p]"),
            ") here is the arithmetic mean, ",
            DOM.strong("not"),
            " the number of shots required to have a 50% chance of finishing. Because the waiting time to a streak is ",
            DOM.strong("heavily right-skewed"),
            ", most trials finish faster than the mean, while a long tail of runs that repeatedly stall at 8 or 9 makes pulls the average upward. For example, a 75% FT shooter averages $(_acc_fmt_num(ft_w75["expected_shots"]; digits = 1)) shots to hit 10 straight, yet already crosses a 50% probability ($(_acc_fmt_pct(ft_w75["prob_n50"]))) within just 50 shots; similarly, an 80% shooter averages $(_acc_fmt_num(ft_w80["expected_shots"]; digits = 1)) shots, yet already reaches $(_acc_fmt_pct(ft_w80["prob_n30"])) within 30 shots.",
        ),
        DOM.p(
            "Plugging specific accuracies into this formula alongside the exact ",
            tex("(k+1)"),
            "-state Markov transition chain clarifies the exact quantitative mapping between streak frequency and true skill:",
        ),
        DOM.ul(
            DOM.li(
                DOM.strong("Free-Throw 10-Streak (" * tex("k = 10") * "): "),
                "A 75% FT shooter averages $(_acc_fmt_num(ft_w75["expected_shots"]; digits = 1)) attempts in expectation to hit 10 straight (with $(_acc_fmt_pct(ft_w75["prob_n50"])) probability within 50 shots and $(_acc_fmt_pct(ft_w75["prob_n100"])) within 100 shots). An 80% shooter averages $(_acc_fmt_num(ft_w80["expected_shots"]; digits = 1)) attempts ($(_acc_fmt_pct(ft_w80["prob_n50"])) in 50 shots; $(_acc_fmt_pct(ft_w80["prob_n100"])) in 100 shots). Thus, hitting 10 in a row comfortably during a 50–100 shot workout points to ~75%–80% accuracy—not 90%. Usually only hitting 10 straight routinely within 20–30 shots (",
                tex("\\mathbb{E}[T_{10}] \\approx $(_acc_fmt_num(ft_w90["expected_shots"]; digits = 1))"),
                ") leans toward 85%–90% shooting.",
            ),
            DOM.li(
                DOM.strong("3-Point 5-Streak (" * tex("k = 5") * "): "),
                "Even a 35% shooter hits 5 straight $(_acc_fmt_pct(tp_w35["prob_n200"])) of the time over a 200-shot hour; a 40% shooter sees it $(_acc_fmt_pct(tp_w40["prob_n100"])) of the time in 100 shots and $(_acc_fmt_pct(tp_w40["prob_n200"])) in 200 shots; and a 50% practice shooter averages $(_acc_fmt_num(tp_w50["expected_shots"]; digits = 1)) shots ($(_acc_fmt_pct(tp_w50["prob_n50"])) within 50 shots). Usually only hitting 5 straight right out of the gate within 20–30 shots (",
                tex("\\mathbb{E}[T_5] \\approx $(_acc_fmt_num(tp_w60["expected_shots"]; digits = 1))"),
                ") provides strong support for ~55%–60% uncontested accuracy.",
            ),
        ),
        figure_block(
            joinpath(fig_dir, figs["fig3_streak_forward"]);
            number = "Figure 3",
            title = "Exact Forward Probability of Observing a Target Streak Within " * tex("N") * " Attempts",
            caption = "Computed via exact " *
                tex("(k+1)") *
                "-state Markov transition chains under i.i.d. shooting. Panel A tracks 10-make free-throw streaks; Panel B tracks 5-make 3-point streaks across session volumes " *
                tex("N") *
                ".",
        ),
        DOM.p(
            "Inverting the exact likelihood ",
            tex("P(L_N \\ge k \\mid p)"),
            " via Bayes' rule ",
            tex("\\pi(p \\mid L_N \\ge k) \\propto P(L_N \\ge k \\mid p)\\,\\pi_0(p)"),
            " quantifies both the ",
            DOM.strong("hidden denominator " * tex("N") * " effect"),
            " and ",
            DOM.strong("stopping-rule bias"),
            ". Treating an FT 10-streak as an isolated 10/10 trial gives a posterior mean of $(_acc_fmt_pct(ft_p_iso["post_mean"])), whereas conditioning on a 50- or 100-shot session lowers it to $(_acc_fmt_pct(ft_p_50["post_mean"])) and $(_acc_fmt_pct(ft_p_100["post_mean"])). Under a stopping rule ('shoot until I hit 10 straight, which finished on shot 50', ",
            tex("T_{10}=50"),
            "), the failed earlier shots pull the posterior mean down further to $(_acc_fmt_pct(stop_ft50["post_mean"])). Likewise, a 3PT 5-streak shifts from $(_acc_fmt_pct(tp_p_iso["post_mean"])) (isolated 5/5) down to $(_acc_fmt_pct(tp_p_100["post_mean"])) in 100 shots and $(_acc_fmt_pct(tp_p_200["post_mean"])) in 200 shots.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig4_streak_inversion"]);
            number = "Figure 4",
            title = "Bayesian Streak Inversion: Hidden Session Window " * tex("N") * " and Stopping-Rule Shifts",
            caption = "As the background session window " *
                tex("N") *
                " grows, the same observed 10-FT streak (Panel A) or 5-3PT streak (Panel B) shifts the posterior density over true accuracy leftward; dashed curves show exact stopping-time posteriors (" *
                tex("T_k = 50") *
                ").",
        ),
        data_table(
            ["True FT Accuracy", "Expected Shots " * tex("\\mathbb{E}[T_{10}]"), "Prob. in 30 Shots", "Prob. in 50 Shots", "Prob. in 100 Shots"],
            ft_wait_tbl_rows;
            caption = "Table 4: Forward probabilities and expected waiting shots for a 10-make free-throw streak.",
        ),
        data_table(
            ["True 3PT Accuracy", "Expected Shots " * tex("\\mathbb{E}[T_5]"), "Prob. in 30 Shots", "Prob. in 50 Shots", "Prob. in 100 Shots", "Prob. in 200 Shots"],
            tp_wait_tbl_rows;
            caption = "Table 5: Forward probabilities and expected waiting shots for a 5-make 3-point streak.",
        ),
        data_table(
            ["FT 10-Streak Observation Context", "Posterior Mean", "Posterior Median", "80% Credible Interval", "95% Credible Interval"],
            ft_post_tbl_rows;
            caption = "Table 6: Posterior true free-throw accuracy after observing a 10-make streak across hidden session windows " * tex("N") * ".",
        ),
        data_table(
            ["3PT 5-Streak Observation Context", "Posterior Mean", "Posterior Median", "80% Credible Interval", "95% Credible Interval"],
            tp_post_tbl_rows;
            caption = "Table 7: Posterior true 3-point accuracy after observing a 5-make streak across hidden session windows " * tex("N") * ".",
        ),
    )

    sens3_rows = [
        [
            _acc_regime_en(r["regime"], r["param_name"]),
            _acc_fmt_pct(r["forward_prob_at_ref"]),
            _acc_fmt_pct(r["post_mean"]),
            _acc_fmt_ci(r["ci95_low"], r["ci95_high"]),
            r["delta_post_mean_pp"] == 0.0 ? "Baseline" : _acc_fmt_pp(r["delta_post_mean_pp"]; digits = 2),
        ] for r in sens3
    ]
    sensf_rows = [
        [
            _acc_regime_en(r["regime"], r["param_name"]),
            _acc_fmt_pct(r["forward_prob_at_ref"]),
            _acc_fmt_pct(r["post_mean"]),
            _acc_fmt_ci(r["ci95_low"], r["ci95_high"]),
            r["delta_post_mean_pp"] == 0.0 ? "Baseline" : _acc_fmt_pp(r["delta_post_mean_pp"]; digits = 2),
        ] for r in si["sensitivity_ft"]
    ]

    sec4 = DOM.section(
        DOM.h2("4. Link to Topic 3: How Day-to-Day Volatility or Mild Hot Hands Shift Streak Inference"),
        DOM.p(
            "Our baseline assumes constant i.i.d. accuracy across sessions. Yet Topic 3 established that even unguarded NBA free throws exhibit measurable game-to-game latent volatility (",
            tex("\\hat{\\sigma}_{\\text{FT}} \\approx 0.233"),
            " on the logit scale), and recreational shooters experience even wider day-to-day swings from fatigue or mechanics (e.g., ",
            tex("\\sigma_{\\text{logit}} = 0.35"),
            "). Likewise, if a shooter exhibits local hot-hand momentum (",
            tex("\\Delta_{\\text{hot}} > 0"),
            " after a make while keeping the same long-run mean ",
            tex("p"),
            "), how does streak inversion change?",
        ),
        DOM.p(
            "Both mechanisms work in the same direction: ",
            DOM.strong("positive session volatility or local hot-hand clustering makes streaks easier to hit, lowering the long-run baseline accuracy required to explain an observed streak."),
            " For a 3PT 5-streak inside 100 shots at a fixed 40% long-run mean, i.i.d. probability is $(_acc_fmt_pct(sens3[1]["forward_prob_at_ref"])). Under recreational session volatility (",
            tex("\\sigma_{\\text{logit}} = 0.35"),
            "), the posterior mean shifts down by $(_acc_fmt_pp(sens3_od35["delta_post_mean_pp"]; digits = 2)) to $(_acc_fmt_pct(sens3_od35["post_mean"])); under a strong Markov hot-hand boost (",
            tex("\\Delta_{\\text{hot}} = +0.30"),
            "), forward streak probability jumps to $(_acc_fmt_pct(sens3_mk30["forward_prob_at_ref"])) and the posterior mean shifts down by $(_acc_fmt_pp(sens3_mk30["delta_post_mean_pp"]; digits = 2)).",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig5_streak_sensitivity"]);
            number = "Figure 5",
            title = "Sensitivity of Bayesian Streak Inversion to Session Volatility and Hot-Hand Clustering",
            caption = "Forest plots comparing posterior means and 95% credible intervals across i.i.d. baseline, 21-point Gauss–Hermite session overdispersion, and 1st-order Markov hot-hand regimes for 3PT 5-streaks in 100 shots (A) and FT 10-streaks in 50 shots (B).",
        ),
        data_table(
            ["Model Regime (3PT 5-Streak in 100 Shots)", "Prob. at 40% Mean", "Posterior Mean", "95% Credible Interval", "Shift vs. i.i.d."],
            sens3_rows;
            caption = "Table 8: Sensitivity of 3-point 5-streak inference to overdispersion and Markov hot-hand effects.",
        ),
        data_table(
            ["Model Regime (FT 10-Streak in 50 Shots)", "Prob. at 80% Mean", "Posterior Mean", "95% Credible Interval", "Shift vs. i.i.d."],
            sensf_rows;
            caption = "Table 9: Sensitivity of free-throw 10-streak inference to overdispersion and Markov hot-hand effects.",
        ),
    )

    stab_rows = [
        [
            r["shot_type"],
            _acc_fmt_int(r["n_players"]),
            _acc_fmt_pct(r["prior_mean"]),
            _acc_fmt_pct(r["true_sd"]),
            "$(_acc_fmt_int(r["n_50"])) shots",
            "$(_acc_fmt_int(r["n_80"])) shots",
        ] for r in nba_stab
    ]
    sv3_tbl_rows = [
        [
            r["accuracy_bin"],
            _acc_fmt_int(r["n_blocks"]),
            _acc_fmt_pct(r["mean_p_lbo"]),
            _acc_fmt_pct(r["observed_streak_rate"]),
            _acc_fmt_ci(r["ci95_low"], r["ci95_high"]),
            _acc_fmt_pct(r["theory_iid_rate"]),
        ] for r in sv3_rows
    ]
    svf_tbl_rows = [
        [
            r["accuracy_bin"],
            _acc_fmt_int(r["n_blocks"]),
            _acc_fmt_pct(r["mean_p_lbo"]),
            _acc_fmt_pct(r["observed_streak_rate"]),
            _acc_fmt_ci(r["ci95_low"], r["ci95_high"]),
            "$(_acc_fmt_pct(r["theory_iid_rate"])) / $(_acc_fmt_pct(r["theory_od_rate"]))",
        ] for r in nba["streak_validation_ft"]
    ]
    e3_tbl_rows = [
        [
            "$(r["n_obs"]) 3PA",
            _acc_fmt_int(r["n_players"]),
            r["estimator"],
            _acc_fmt_pct(r["rmse_weighted"]; digits = 2),
            _acc_fmt_pct(r["talent_rmse"]; digits = 2),
            _acc_fmt_num(r["log_loss"]; digits = 4),
        ] for r in e3
    ]
    c3_tbl_rows = [
        [
            _acc_est_en(r["estimator"]),
            _acc_fmt_int(r["n_pairs"]),
            _acc_fmt_pct(r["rmse_weighted"]; digits = 2),
            _acc_fmt_pct(r["talent_rmse"]; digits = 2),
            _acc_fmt_num(r["log_loss"]; digits = 4),
        ] for r in c3_rows
    ]

    sec5 = DOM.section(
        DOM.h2("5. NBA Empirical Validation: Stabilization Thresholds, Observed Streaks, and Out-of-Sample Benchmarks"),
        DOM.p(
            "Testing these statistical laws against $(ds["season_label"]) NBA regular-season play-by-play data ($(_acc_fmt_int(ds["n_total_shots"])) shots, excluding backcourt heaves) and $(ds["season_min"])–$(ds["season_max"]) season totals ($(_acc_fmt_int(ds["n_season_rows"])) player-seasons) yields three empirical checks:",
        ),
        DOM.p(
            DOM.strong("1. Empirical Beta-Binomial stabilization across six shot types. "),
            "Free throws stabilize fastest because true player differences are wide (SD $(_acc_fmt_pct(stab_ft["true_sd"])), ",
            tex("N_{50} = $(_acc_fmt_int(stab_ft["n_50"]))"),
            "). Restricted-area finishing and corner threes stabilize at $(_acc_fmt_int(_acc_find_by(nba_stab, "shot_type", "Restricted Area")["n_50"])) and $(_acc_fmt_int(stab_c3["n_50"])) attempts, respectively, whereas all 3-pointers (SD $(_acc_fmt_pct(stab_3p["true_sd"]))) and above-the-break threes (SD $(_acc_fmt_pct(stab_atb["true_sd"]))) require $(_acc_fmt_int(stab_3p["n_50"])) and $(_acc_fmt_int(stab_atb["n_50"])) attempts just to reach 50% reliability—and well over 1,300 attempts for 80% reliability.",
        ),
        DOM.p(
            DOM.strong("2. Observed NBA streak frequencies and within-bin regression to the mean. "),
            "Slicing chronological player logs into non-overlapping 100-shot 3PT blocks and 50-shot FT blocks—grouped by leave-block-out accuracy to eliminate mechanical self-correlation—shows close agreement with theory: in the 36%–40% 3PT tier, $(_acc_fmt_pct(sv3_36_40["observed_streak_rate"])) of 100-shot blocks contain a 5-make streak, very close to the i.i.d. prediction of $(_acc_fmt_pct(sv3_36_40["theory_iid_rate"])). Notably, in the raw ",
            tex("\\ge 40\\%"),
            " leave-block-out bin, observed streaks sit at $(_acc_fmt_pct(sv3_ge40["observed_streak_rate"])) versus $(_acc_fmt_pct(sv3_ge40["theory_iid_rate"])) implied by the bin mean—a direct consequence of ",
            tex("N_{50} = $(_acc_fmt_int(stab_3p["n_50"]))"),
            ": many players clearing 40% on a noisy holdout slice actually possess ~37%–39% true skill and regress toward the mean inside the test block.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig6_nba_stabilization_streaks"]);
            number = "Figure 6",
            title = "2024–25 NBA Empirical Stabilization Thresholds and Block-Level Streak Rates",
            caption = "Panel A reports marginal Beta-Binomial " *
                tex("N_{50}") *
                " and " *
                tex("N_{80}") *
                " stabilization thresholds across six pre-shot NBA categories; Panel B compares observed 100-shot 3PT 5-streak and 50-shot FT 10-streak frequencies (with 95% Wilson CIs) against exact theoretical predictions.",
        ),
        DOM.p(
            DOM.strong("3. Strictly leak-free early-season and cross-season prediction benchmarks. "),
            "Using only each player's first ",
            tex("N_{\\text{obs}} \\in \\{25, 50, 100, 150, 200\\}"),
            " three-pointers (plus strictly prior FT% and shot-mix features) to predict rest-of-season 3PT%, Raw MLE suffers $(_acc_fmt_pct(e3_25_mle["rmse_weighted"]; digits = 2)) weighted RMSE at 25 attempts ($(_acc_fmt_pct(e3_25_mle["talent_rmse"]; digits = 2)) debiased true-talent RMSE), whereas Empirical Bayes cuts error to $(_acc_fmt_pct(e3_25_eb["rmse_weighted"]; digits = 2)) ($(_acc_fmt_pct(e3_25_eb["talent_rmse"]; digits = 2)) talent RMSE). Even at 100 attempts, Empirical Bayes ($(_acc_fmt_pct(e3_100_eb["rmse_weighted"]; digits = 2))) substantially outperforms Raw MLE ($(_acc_fmt_pct(e3_100_mle["rmse_weighted"]; digits = 2))).",
        ),
        isnothing(jokic_ex) ? DOM.p("") : DOM.p(
            "A vivid $(ds["season_label"]) example is Nikola Jokić: after shooting $(_acc_fmt_pct(jokic_ex["obs_pct"])) on his first 100 threes, Empirical Bayes shrunk his projection to $(_acc_fmt_pct(jokic_ex["eb_pred"])), and over his remaining $(_acc_fmt_int(jokic_ex["n_rem"])) threes his conversion rate regressed to $(_acc_fmt_pct(jokic_ex["rem_pct"])). Across 2015–2025 consecutive seasons (Year ",
            tex("t \\to t+1"),
            "), adding Year-",
            tex("t"),
            " free-throw accuracy and 3PT attempt rate in the Multi-Signal EB model improves out-of-sample RMSE further from $(_acc_fmt_pct(c3_mle["rmse_weighted"]; digits = 2)) (raw) and $(_acc_fmt_pct(c3_eb["rmse_weighted"]; digits = 2)) (EB) down to $(_acc_fmt_pct(c3_mul["rmse_weighted"]; digits = 2)) (talent RMSE $(_acc_fmt_pct(c3_mul["talent_rmse"]; digits = 2))).",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig7_nba_prediction_benchmark"]);
            number = "Figure 7",
            title = "2024–25 Early-Season Out-of-Sample Prediction Benchmark and Regression to the Mean",
            caption = "Panel A tracks weighted rest-of-season 3PT% prediction RMSE across early-season observation windows; Panel B plots each player's first 100 3PA against their rest-of-season 3PT%, showing how Empirical Bayes shrinkage closely tracks the regression-to-the-mean slope.",
        ),
        data_table(
            ["NBA Shot Type", "Qualifying Players", "Population Mean", "True Skill SD", tex("N_{50}") * " (50% Reliability)", tex("N_{80}") * " (80% Reliability)"],
            stab_rows;
            caption = "Table 10: Marginal Beta-Binomial dispersion and stabilization thresholds in 2024–25 NBA regular-season data.",
        ),
        data_table(
            ["Leave-Block-Out 3PT% Bin", "100-Shot Blocks", "Mean LBO %", "Observed 5-Streak Rate", "95% Wilson CI", "Theoretical i.i.d."],
            sv3_tbl_rows;
            caption = "Table 11: Observed vs. theoretical 5-make streak frequencies per 100 three-point attempts (2024–25 NBA).",
        ),
        data_table(
            ["Leave-Block-Out FT% Bin", "50-Shot Blocks", "Mean LBO %", "Observed 10-Streak Rate", "95% Wilson CI", "Theory (i.i.d. / " * tex("\\sigma = 0.23") * ")"],
            svf_tbl_rows;
            caption = "Table 12: Observed vs. theoretical 10-make streak frequencies per 50 free-throw attempts (2024–25 NBA).",
        ),
        data_table(
            ["Early Window", "Players", "Estimator", "Weighted RMSE", "Talent RMSE", "Binomial Log-Loss"],
            e3_tbl_rows;
            caption = "Table 13: Strictly leak-free out-of-sample rest-of-season 3PT% prediction benchmark (2024–25 NBA).",
        ),
        data_table(
            ["Cross-Season Estimator (2015–2025)", "Season Pairs", "Weighted RMSE", "Talent RMSE", "Binomial Log-Loss"],
            c3_tbl_rows;
            caption = "Table 14: Year " * tex("t") * " to Year " * tex("t+1") * " out-of-sample 3PT% prediction comparison (modern NBA era).",
        ),
    )

    ctx_tbl_rows = [
        [
            r["context"],
            _acc_fmt_int(r["attempts"]),
            _acc_fmt_pct(r["fg_pct"]),
            _acc_fmt_ci(r["ci95_low"], r["ci95_high"]),
        ] for r in ctx["context_summary"]
    ]
    trans_tbl_rows = [
        [
            _acc_fmt_pct(r["practice_3pt_pct"]; digits = 0),
            _acc_fmt_pct(r["pickup_game_3pt_pct"]),
            _acc_fmt_pp(r["pickup_discount_pp"]),
            _acc_fmt_pct(r["competitive_game_3pt_pct"]),
            _acc_fmt_pp(r["competitive_discount_pp"]),
        ] for r in ctx["practice_translation"]
    ]
    proto_tbl_rows = [
        [
            _acc_fmt_pct(r["true_p"]; digits = 0),
            _acc_proto_en(r["protocol"]),
            _acc_fmt_pct(r["rmse"]; digits = 2),
            _acc_fmt_pct(r["mean_post_sd"]; digits = 2),
            _acc_fmt_pct(r["relative_efficiency"]),
        ] for r in pr_rows
    ]

    sec6 = DOM.section(
        DOM.h2("6. Practice-to-Game Context Discounts & How to Evaluate a Shooter in One Hour"),
        DOM.p(
            "Finally, how do game percentages translate back to uncontested practice accuracy—and vice versa? Decomposing 2024–25 NBA shots strictly by pre-shot context (never using assist tags recorded only on makes) reveals steep difficulty gradients: shifting from catch/jump threes to pullup/stepback threes alone drops league conversion by $(_acc_fmt_num(ctx["jump_vs_pullup_3pt_diff_pp"]; digits = 2)) percentage points, while corner threes convert $(_acc_fmt_num(ctx["corner_vs_atb_3pt_diff_pp"]; digits = 2)) points higher than above-the-break threes. Meanwhile, unguarded free-throw percentage correlates positively with 3PT% across $(_acc_fmt_int(ctx["n_corr_players"])) high-volume NBA shooters (",
            tex("r = $(_acc_fmt_num(ctx["ft_to_3pt_r"]; digits = 2))"),
            ").",
        ),
        DOM.p(
            "Using a calibrated logit-scale contest and fatigue discount—",
            tex("-0.40"),
            " logit for casual pickup games and ",
            tex("-0.78"),
            " logit for competitive/NBA-level defense—we obtain a practical two-way lookup table: a shooter hitting 36%–41% in competitive games typically shoots 55%–60% in uncontested gym drills, while a pickup shooter averaging 35% in live 5-on-5 runs typically sits around 45% in solo practice.",
        ),
        DOM.p(
            "And if you only observe ~100 shots to measure a friend's true shooting ability, 2,000 Monte Carlo simulations compare the ",
            DOM.strong("relative information efficiency"),
            " of three observation protocols. In estimation theory, precision scales inversely with posterior variance (and proportionally to effective sample size), so we define a protocol's efficiency relative to full make/attempt counting as the ratio of posterior variances:",
        ),
        tex_block("\\text{Relative Efficiency} = \\frac{\\text{Var}_{\\text{Full Counts}}}{\\text{Var}_{\\text{Protocol}}} \\approx \\frac{N_{\\text{eff}}}{N}."),
        DOM.p(
            "Concretely, a relative efficiency of 22% means the protocol has roughly 4.5x higher posterior variance than full counting—watching 100 shots delivers only about 22 shots' worth of statistical information while discarding ~78% of the data:",
        ),
        DOM.ul(
            DOM.li(
                DOM.strong("Protocol A (Full Counts " * tex("k / N") * "): "),
                "Achieves 4.0%–5.5% RMSE across 30%–60% true accuracy—serving as the 100% information benchmark.",
            ),
            DOM.li(
                DOM.strong("Protocol B (First-Streak Waiting Time " * tex("T_5") * "): "),
                "RMSE rises to $(_acc_fmt_pct(pr_40_wait["rmse"]; digits = 2))–14.4% at 40%–60% accuracy, retaining just ~21%–24% statistical efficiency because every shot after (or prior to) the streak is discarded.",
            ),
            DOM.li(
                DOM.strong("Protocol C (Binary Streak Indicator " * tex("L_N \\ge 5") * "): "),
                "Loses even more statistical information for above-average shooters, since both 50% and 60% shooters almost always log at least one 5-streak in 100 attempts, making them difficult to separate.",
            ),
        ),
        callout_box(
            "Practical Playbook: Three Rules for Scouting Shooters Accurately",
            [
                "1. Count makes and attempts, not just streaks: simply tallying total makes out of 100 shots delivers more than 4x the statistical efficiency of watching for a 5-make streak.",
                "2. Check the hidden denominator " * tex("N") * ": hitting 10 straight free throws inside a 100-shot session centers true accuracy around 77%, not 90%; hitting 5 straight threes inside 200 practice shots implies roughly 43% gym accuracy (~34% in pickup games).",
                "3. Reproducible toolkit: all Beta-Binomial inference, exact Markov streak inversion, and context-translation routines backing this study live cleanly inside the package's modular accuracy submodule.",
            ];
            kind = :insight,
        ),
        figure_block(
            joinpath(fig_dir, figs["fig8_context_scouting"]);
            number = "Figure 8",
            title = "Practice-to-Game Translation Curves and One-Hour Scouting Protocol Efficiency",
            caption = "Panel A maps uncontested practice 3PT% to expected pickup and competitive game 3PT% alongside 2024–25 NBA empirical context benchmarks; Panel B compares posterior RMSE across three 100-shot scouting rules.",
        ),
        data_table(
            ["2024–25 NBA Pre-Shot Context", "Attempts", "Observed FG%", "95% Wilson CI"],
            ctx_tbl_rows;
            caption = "Table 15: 2024–25 NBA conversion rates by strictly pre-shot context.",
        ),
        data_table(
            ["Uncontested Practice 3PT%", "Expected Pickup Game 3PT%", "Pickup Discount", "Expected Competitive 3PT%", "Competitive Discount"],
            trans_tbl_rows;
            caption = "Table 16: Calibrated logit-scale practice-to-game 3-point translation lookup table.",
        ),
        data_table(
            ["True 3PT Accuracy", "Scouting Protocol (" * tex("N = 100") * " Shots)", "RMSE", "Mean Posterior SD", "Relative Efficiency"],
            proto_tbl_rows;
            caption = "Table 17: Information efficiency comparison across 100-shot scouting protocols (2,000 simulations).",
        ),
    )

    return [hero, kpis, verdict, sec1, sec2, sec3, sec4, sec5, sec6]
end
