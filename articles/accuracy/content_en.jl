# English prose, summary table, and captions for Topic 4: Shooting Accuracy Inference & Prediction
# Synchronized 1-to-1 with content_zh.jl on the exact same results.json keys and SVG figures.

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
    pr_mod_3p = _acc_find_by(priors, "name", "Moderate-Spread 3PT")
    pr_wide_3p = _acc_find_by(priors, "name", "Wide-Spread 3PT")
    pr_wide_ft = _acc_find_by(priors, "name", "Wide-Spread FT")

    ft_wait = si["ft_waiting_table"]
    ft_w75 = _acc_find_by(ft_wait, "true_p", 0.75)
    ft_w80 = _acc_find_by(ft_wait, "true_p", 0.80)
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
    stab_ra = _acc_find_by(nba_stab, "shot_type", "Restricted Area")

    e3 = nba["early_3pt_metrics"]
    e3_25_mle = _acc_find_by2(e3, "n_obs", 25, "estimator", "Raw MLE")
    e3_25_eb = _acc_find_by2(e3, "n_obs", 25, "estimator", "Empirical Bayes")
    e3_100_mle = _acc_find_by2(e3, "n_obs", 100, "estimator", "Raw MLE")
    e3_100_eb = _acc_find_by2(e3, "n_obs", 100, "estimator", "Empirical Bayes")

    eft = nba["early_ft_metrics"]
    eft_20_mle = _acc_find_by2(eft, "n_obs", 20, "estimator", "Raw MLE")
    eft_20_eb = _acc_find_by2(eft, "n_obs", 20, "estimator", "Empirical Bayes")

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
    pr_40_wait = _acc_find_by2(pr_rows, "true_p", 0.4, "protocol", "Waiting Time (T_k <= N)")
    pr_60_wait = _acc_find_by2(pr_rows, "true_p", 0.6, "protocol", "Waiting Time (T_k <= N)")
    pr_40_bin = _acc_find_by2(pr_rows, "true_p", 0.4, "protocol", "Binary Streak (L_N >= k)")

    hero = DOM.section(
        DOM.span("Topic 4 · Accuracy Inference & Prediction"; class = "topic-badge"),
        DOM.h1("10 Free Throws in a Row & 5 Straight Threes: Inferring True Shooting Accuracy From Small Samples"; class = "article-title"),
        DOM.p(
            "Going 4-for-6 from three, hitting five consecutive threes inside 200 attempts, or knocking down 10 straight free throws within 50–100 shots—how much do these finite counts actually reveal about true underlying shooting accuracy? " *
            "Combining binomial sampling theory, Empirical Bayes shrinkage, exact Markov-chain streak inversion, and $(ds["season_label"]) NBA play-by-play data ($(_acc_fmt_int(ds["n_total_shots"])) shots) plus $(ds["season_min"])–$(ds["season_max"]) multi-season records, we quantify how many shots it takes for accuracy to stabilize and how to invert small samples rigorously.",
            class = "article-subtitle",
        ),
        DOM.div(
            DOM.span("Empirical Data: $(ds["season_label"]) PBP ($(_acc_fmt_int(ds["n_3pt"])) 3PA / $(_acc_fmt_int(ds["n_ft"])) FTA)"),
            DOM.span("Methods: Beta-Binomial EB · Exact Markov Streak Chains · 21-pt Gauss–Hermite Sensitivity"),
            DOM.span("Focus: Stabilization Thresholds · Hidden-Denominator Streaks · Out-of-Sample Efficiency");
            class = "article-meta",
        );
        class = "hero",
    )

    kpis = kpi_grid(
        [
            (
                label = "Expected Shots for 10 Straight FTs",
                value = "$(_acc_fmt_num(ft_w80["expected_shots"]; digits = 1)) shots",
                note = "At 80% FT accuracy, 10 straight requires only $(_acc_fmt_num(ft_w80["expected_shots"]; digits = 1)) attempts on average; even at 75% accuracy it occurs $(_acc_fmt_pct(ft_w75["prob_n50"])) of the time within 50 shots",
            ),
            (
                label = "5-Make 3PT Streak in 200 Shots",
                value = _acc_fmt_pct(tp_w35["prob_n200"]),
                note = "Even at 35% true 3PT accuracy, a 5-make streak appears nearly half the time over 200 shots; only frequent streaks within ~30 shots point toward 55%–60% accuracy",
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
            "Evaluating shooting from finite shot counts triggers two opposite intuition traps: treating 10–30 attempts as a stable measure of talent, or inferring true accuracy from memorable streaks ('10 straight free throws' or '5 straight threes') while ignoring the hidden search window " *
                tex("N") *
                ". Exact Markov-chain calculation shows that 80% FT accuracy produces a 10-make streak $(_acc_fmt_pct(ft_w80["prob_n50"])) of the time within 50 shots and $(_acc_fmt_pct(ft_w80["prob_n100"])) within 100 shots; 40% 3PT accuracy produces a 5-make streak $(_acc_fmt_pct(tp_w40["prob_n200"])) of the time within 200 shots.",
            "How quickly observed percentages separate shooters depends on the signal-to-noise ratio between true population spread and binomial variance. In the NBA, elite selection narrows true 3PT standard deviation (empirically estimated at $(_acc_fmt_pct(stab_3p["true_sd"])) in 2024–25), requiring $(_acc_fmt_int(stab_3p["n_50"])) attempts to reach 50% reliability. In a much wider-spread population (modeled with SD $(_acc_fmt_pct(pr_wide_3p["sd"]))), the same 50% reliability bar is reached in roughly $(_acc_fmt_int(pr_wide_3p["effective_n"])) attempts.",
            "When estimating true accuracy from 100 shots, recording full make/attempt counts (" *
                tex("k / N") *
                ") far outperforms tracking streak events alone. For a 40% shooter, judging solely by whether a 5-make streak occurred inflates RMSE to $(_acc_fmt_pct(pr_40_bin["rmse"]; digits = 2)), yielding just $(_acc_fmt_pct(pr_40_bin["relative_efficiency"])) relative information efficiency—roughly the statistical value of counting full makes and misses on only 22 shots.",
        ];
        kind = :verdict,
    )

    sec1 = DOM.section(
        DOM.h2("1. Sampling Error & Stabilization Thresholds: How Many Shots Are Enough?"),
        DOM.p(
            "Under i.i.d. trials with constant make probability ",
            tex("p"),
            ", makes in ",
            tex("N"),
            " shots follow ",
            tex("K \\sim \\text{Binomial}(N, p)"),
            ", with standard error ",
            tex("\\sqrt{p(1-p)/N}"),
            ". That ",
            tex("1/\\sqrt{N}"),
            " scaling leaves substantial uncertainty at small counts: at true ",
            tex("p = 35\\%"),
            ", an ",
            tex("N = 20"),
            "-shot sample carries a 95% Wilson CI half-width of ",
            tex("\\pm"),
            " $(_acc_fmt_pct(p35_n20["wilson_half_width"]; digits = 1)); even ",
            tex("N = 100"),
            " attempts leaves ",
            tex("\\pm"),
            " $(_acc_fmt_pct(p35_n100["wilson_half_width"]; digits = 1)) (compared with ",
            tex("\\pm"),
            " $(_acc_fmt_pct(p75_n100["wilson_half_width"]; digits = 1)) at ",
            tex("p = 75\\%"),
            ", where binomial variance is smaller). Narrowing 3-point precision within ",
            tex("\\pm 5\\%"),
            " requires roughly $(_acc_fmt_int(p35_n400["n_shots"])) attempts.",
        ),
        DOM.p(
            "Crucially, the sample size required to separate shooters within a group also depends on ",
            DOM.strong("how dispersed true talent is in that population"),
            ". Modeling player accuracy with a population prior ",
            tex("p_i \\sim \\text{Beta}(\\alpha_0, \\beta_0)"),
            " and effective prior sample size ",
            tex("M_0 = \\alpha_0 + \\beta_0 = \\frac{\\mu(1-\\mu)}{\\sigma_{\\text{true}}^2} - 1"),
            ", classical reliability—the fraction of observed variance driven by true skill—equals the Empirical Bayes shrinkage weight:",
        ),
        tex_block("R(N) = \\frac{\\text{Var}(p_i)}{\\text{Var}(\\hat{p}_i)} = \\frac{N}{N + M_0}, \\qquad N_{50} = M_0, \\quad N_{80} = 4 M_0."),
        DOM.p(
            "This identity explains why stabilization speeds diverge across populations. NBA 3-point shooters sit inside a narrow band (prior SD $(_acc_fmt_pct(pr_nba_3p["sd"])), ",
            tex("M_0 \\approx $(_acc_fmt_int(pr_nba_3p["effective_n"]))"),
            "). In contrast, under a moderate-spread reference prior (SD $(_acc_fmt_pct(pr_mod_3p["sd"])), ",
            tex("M_0 \\approx $(_acc_fmt_int(pr_mod_3p["effective_n"]))"),
            ") or a wide-spread reference prior (SD $(_acc_fmt_pct(pr_wide_3p["sd"])), ",
            tex("M_0 \\approx $(_acc_fmt_int(pr_wide_3p["effective_n"]))"),
            "), wider true differences make 100 3-point attempts reach $(_acc_fmt_pct(100 / (100 + pr_wide_3p["effective_n"]))) reliability in the wide-spread group, yet remain below 50% reliability in the NBA.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig1_sample_size_stabilization"]);
            number = "Figure 1",
            title = "Binomial Sampling Precision and Population Signal Reliability Curves",
            caption = "Panel A plots 95% Wilson CI half-width versus sample size " *
                tex("N") *
                " across baseline accuracies " *
                tex("p") *
                " (highlighting " *
                tex("p = 35\\%") *
                " benchmarks at " *
                tex("N = 20, 100, 400") *
                "); Panel B plots signal reliability " *
                tex("R(N) = N / (N + M_0)") *
                " across populations with different true skill spreads.",
        ),
    )

    sc_4_6 = bs["lookup_3pt"][1]
    sc_55_100 = bs["lookup_3pt"][4]

    sec2 = DOM.section(
        DOM.h2("2. Empirical Bayes Shrinkage: Inverting Finite Counts Into True Accuracy"),
        callout_box(
            "Primer: Priors, Posteriors, and the Conjugate Beta-Binomial Framework",
            [
                "Bayesian inference blends population context with finite shot counts via three components: (1) the Prior: our initial distribution over true accuracy " *
                    tex("p") *
                    " before observing shots; (2) the Likelihood: the Binomial probability " *
                    tex("P(K \\mid N, p) = \\binom{N}{K} p^K (1-p)^{N-K}") *
                    " of observing " *
                    tex("K") *
                    " makes in " *
                    tex("N") *
                    " attempts; and (3) the Posterior: the updated distribution " *
                    tex("P(p \\mid K, N) \\propto P(K \\mid N, p)\\,P(p)") *
                    " combining prior and data.",
                "Using a " *
                    tex("\\text{Beta}(\\alpha_0, \\beta_0)") *
                    " prior (density proportional to " *
                    tex("p^{\\alpha_0 - 1}(1-p)^{\\beta_0 - 1}") *
                    ") acts like " *
                    tex("\\alpha_0") *
                    " prior virtual makes and " *
                    tex("\\beta_0") *
                    " virtual misses (totaling " *
                    tex("M_0 = \\alpha_0 + \\beta_0") *
                    "). Multiplying by the Binomial likelihood yields another Beta distribution " *
                    tex("\\text{Beta}(\\alpha_0 + K,\\; \\beta_0 + N - K)") *
                    ". Empirical Bayes estimates " *
                    tex("(\\alpha_0, \\beta_0)") *
                    " directly from population-level shooting statistics.",
            ];
            kind = :insight,
        ),
        DOM.p(
            "Treating raw ",
            tex("K / N"),
            " as true skill tends in expectation to overstate hot starts and understate cold stretches. Given prior ",
            tex("\\text{Beta}(\\alpha_0, \\beta_0)"),
            " (mean ",
            tex("\\mu_0"),
            ", effective sample size ",
            tex("M_0 = \\alpha_0 + \\beta_0"),
            "), observing ",
            tex("K"),
            " makes in ",
            tex("N"),
            " attempts shrinks the raw rate smoothly toward the prior mean:",
        ),
        tex_block("\\mathbb{E}[p \\mid K, N] = w \\cdot \\frac{K}{N} + (1 - w) \\cdot \\mu_0, \\qquad w = \\frac{N}{N + M_0}."),
        DOM.p(
            "Under the wide-spread 3PT reference prior (mean $(_acc_fmt_pct(pr_wide_3p["mean"])), ",
            tex("M_0 \\approx $(_acc_fmt_int(pr_wide_3p["effective_n"]))"),
            "), observing 4-for-6 ($(_acc_fmt_pct(sc_4_6["obs_pct"]))) carries only $(_acc_fmt_pct(sc_4_6["shrinkage_weight"])) weight, pulling the posterior mean down to $(_acc_fmt_pct(sc_4_6["post_mean"])) (95% CI $(_acc_fmt_ci(sc_4_6["ci95_low"], sc_4_6["ci95_high"]))). By contrast, 55-for-100 ($(_acc_fmt_pct(sc_55_100["obs_pct"]))) commands $(_acc_fmt_pct(sc_55_100["shrinkage_weight"])) weight, anchoring the posterior mean at $(_acc_fmt_pct(sc_55_100["post_mean"])) (95% CI $(_acc_fmt_ci(sc_55_100["ci95_low"], sc_55_100["ci95_high"]))). The same shrinkage mechanics apply to the wide-spread FT prior (mean $(_acc_fmt_pct(pr_wide_ft["mean"])), ",
            tex("M_0 \\approx $(_acc_fmt_int(pr_wide_ft["effective_n"]))"),
            ").",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig2_bayesian_shrinkage"]);
            number = "Figure 2",
            title = "Empirical Bayes Shrinkage Across Representative Make/Attempt Counts",
            caption = "Hollow circles mark raw percentages " *
                tex("K / N") *
                "; solid blue dots, thick bars, and thin lines show posterior means, 80% CIs, and 95% CIs under wide-spread priors (3PT mean 35%, " *
                tex("M_0 = 15") *
                "; FT mean 68%, " *
                tex("M_0 = 10") *
                "), with data weights " *
                tex("w") *
                " annotated on the right.",
        ),
    )

    sec3 = DOM.section(
        DOM.h2("3. The Streak-Inversion Trap: What Do 10-Streak FTs and 5-Streak 3s Really Mean?"),
        DOM.p(
            "Returning to the central puzzle: why do 10 straight free throws or 5 straight threes feel commonplace? The statistical distinction is that ",
            DOM.strong("observing a streak does not mean '10-for-10 in isolation'—it means 'at least one streak of length " * tex("k") * " inside a larger sequence of " * tex("N") * " attempts'"),
            " (",
            tex("L_N \\ge k"),
            "). Under i.i.d. ",
            tex("\\text{Bernoulli}(p)"),
            " trials, the expected waiting time ",
            tex("T_k"),
            " to complete the first ",
            tex("k"),
            "-make streak has an exact closed form:",
        ),
        tex_block("\\mathbb{E}[T_k \\mid p] = \\frac{p^{-k} - 1}{1 - p}."),
        DOM.p(
            DOM.strong("Mean waiting time vs. 50% completion probability (median): "),
            "Waiting time to a streak follows a ",
            DOM.strong("heavily right-skewed distribution"),
            "—most attempts finish faster than ",
            tex("\\mathbb{E}[T_k \\mid p]"),
            ", while a long tail of sequences that repeatedly stall just short pulls the arithmetic mean up. For instance, at 75% FT accuracy the expected wait is $(_acc_fmt_num(ft_w75["expected_shots"]; digits = 1)) shots, yet 50 shots already yield a $(_acc_fmt_pct(ft_w75["prob_n50"])) chance of hitting 10 straight; at 80% accuracy the mean wait is $(_acc_fmt_num(ft_w80["expected_shots"]; digits = 1)) shots, while 30 shots already reach $(_acc_fmt_pct(ft_w80["prob_n30"])).",
        ),
        DOM.p(
            "Using exact ",
            tex("(k+1)"),
            "-state Markov transition chains maps forward streak probabilities and waiting times directly (Figure 3):",
        ),
        DOM.ul(
            DOM.li(
                DOM.strong("Free-Throw 10-Streak (" * tex("k = 10") * "): "),
                "At 75% FT accuracy, hitting 10 straight takes $(_acc_fmt_num(ft_w75["expected_shots"]; digits = 1)) shots in expectation ($(_acc_fmt_pct(ft_w75["prob_n50"])) within 50 shots; $(_acc_fmt_pct(ft_w75["prob_n100"])) within 100 shots). At 80% accuracy, probabilities rise to $(_acc_fmt_pct(ft_w80["prob_n50"])) in 50 shots and $(_acc_fmt_pct(ft_w80["prob_n100"])) in 100 shots. Usually only hitting 10 straight routinely within 20–30 attempts (",
                tex("\\mathbb{E}[T_{10}] \\approx $(_acc_fmt_num(ft_w90["expected_shots"]; digits = 1))"),
                ") points toward 85%–90% accuracy.",
            ),
            DOM.li(
                DOM.strong("3-Point 5-Streak (" * tex("k = 5") * "): "),
                "Even at 35% true 3PT accuracy, a 5-make streak appears $(_acc_fmt_pct(tp_w35["prob_n200"])) of the time in 200 attempts (expected wait $(_acc_fmt_num(tp_w35["expected_shots"]; digits = 1)) shots); at 40% accuracy, probabilities reach $(_acc_fmt_pct(tp_w40["prob_n100"])) in 100 shots and $(_acc_fmt_pct(tp_w40["prob_n200"])) in 200 shots; at 50% accuracy, the mean wait is $(_acc_fmt_num(tp_w50["expected_shots"]; digits = 1)) shots ($(_acc_fmt_pct(tp_w50["prob_n50"])) in 50 shots). Only frequent 5-streaks within ~30 shots (",
                tex("\\mathbb{E}[T_5] \\approx $(_acc_fmt_num(tp_w60["expected_shots"]; digits = 1))"),
                ") strongly support 55%–60% accuracy.",
            ),
        ),
        figure_block(
            joinpath(fig_dir, figs["fig3_streak_forward"]);
            number = "Figure 3",
            title = "Exact Forward Streak Probabilities and Expected Waiting Times (i.i.d. Baseline)",
            caption = "Computed via exact " *
                tex("(k+1)") *
                "-state Markov chains. Top panels (A–B) show " *
                tex("P(L_N \\ge k \\mid p)") *
                " across shot windows " *
                tex("N") *
                "; bottom panels (C–D) plot expected shots to first streak " *
                tex("\\mathbb{E}[T_k \\mid p]") *
                " on a log scale.",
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
            " (Figure 4). Treating an FT 10-streak as an isolated 10/10 trial gives a posterior mean of $(_acc_fmt_pct(ft_p_iso["post_mean"])), whereas conditioning on a 50- or 100-shot window lowers it to $(_acc_fmt_pct(ft_p_50["post_mean"])) and $(_acc_fmt_pct(ft_p_100["post_mean"])). Under a stopping rule where the first 10-streak completes on shot 50 (",
            tex("T_{10}=50"),
            "), earlier misses pull the posterior mean down further to $(_acc_fmt_pct(stop_ft50["post_mean"])). Likewise, a 3PT 5-streak shifts from $(_acc_fmt_pct(tp_p_iso["post_mean"])) (isolated 5/5) down to $(_acc_fmt_pct(tp_p_100["post_mean"])) in 100 shots and $(_acc_fmt_pct(tp_p_200["post_mean"])) in 200 shots (with ",
            tex("T_5 = 50"),
            " at $(_acc_fmt_pct(stop_tp50["post_mean"]))).",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig4_streak_inversion"]);
            number = "Figure 4",
            title = "Bayesian Streak Inversion: Hidden Window " * tex("N") * " and Stopping-Rule Shifts",
            caption = "Top panels (A–B) plot full posterior densities across shot windows " *
                tex("N") *
                " and stopping-time censoring (" *
                tex("T_k = 50") *
                ", dashed); bottom panels (C–D) summarize posterior means with 80% (thick) and 95% (thin) credible intervals.",
        ),
    )

    sec4 = DOM.section(
        DOM.h2("4. Link to Topic 3: How State Volatility or Mild Hot Hands Shift Streak Inference"),
        DOM.p(
            "Our baseline assumes constant i.i.d. accuracy. Yet Topic 3 showed that even unguarded NBA free throws exhibit measurable latent volatility across games (",
            tex("\\hat{\\sigma}_{\\text{FT}} \\approx 0.233"),
            " on the logit scale). When state variance is larger (e.g., ",
            tex("\\sigma_{\\text{logit}} = 0.35"),
            ") or a shooter experiences first-order Markov hot-hand clustering (",
            tex("\\Delta_{\\text{hot}} > 0"),
            " after a make while holding long-run mean ",
            tex("p"),
            " fixed), how does streak inversion shift?",
        ),
        DOM.p(
            "Both mechanisms push in the same direction: ",
            DOM.strong("positive overdispersion or local hot-hand clustering makes streaks easier to hit, lowering the long-run baseline accuracy required to explain an observed streak."),
            " As shown in Figure 5, for a 3PT 5-streak within 100 shots at a fixed 40% long-run mean, i.i.d. probability is $(_acc_fmt_pct(sens3[1]["forward_prob_at_ref"])). Under state overdispersion (",
            tex("\\sigma_{\\text{logit}} = 0.35"),
            "), the posterior mean shifts down by $(_acc_fmt_pp(sens3_od35["delta_post_mean_pp"]; digits = 2)) to $(_acc_fmt_pct(sens3_od35["post_mean"])); under Markov hot-hand clustering (",
            tex("\\Delta_{\\text{hot}} = +0.30"),
            "), forward streak probability jumps to $(_acc_fmt_pct(sens3_mk30["forward_prob_at_ref"])) and the posterior mean shifts down by $(_acc_fmt_pp(sens3_mk30["delta_post_mean_pp"]; digits = 2)).",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig5_streak_sensitivity"]);
            number = "Figure 5",
            title = "Sensitivity of Forward Streak Odds and Bayesian Inversion to Volatility and Hot Hands",
            caption = "Top panels (A–B) compare forward streak probabilities at fixed reference accuracy (40% 3PT / 80% FT); bottom panels (C–D) show posterior mean and 95% CI shifts under 21-point Gauss–Hermite state overdispersion and 1st-order Markov hot-hand clustering.",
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

    sec5 = DOM.section(
        DOM.h2("5. NBA Empirical Validation: Stabilization Thresholds, Observed Streaks, and Out-of-Sample Benchmarks"),
        DOM.p(
            "Testing these statistical laws against $(ds["season_label"]) NBA regular-season play-by-play data ($(_acc_fmt_int(ds["n_total_shots"])) shots, excluding backcourt heaves) and $(ds["season_min"])–$(ds["season_max"]) season totals ($(_acc_fmt_int(ds["n_season_rows"])) player-seasons) yields three empirical checks:",
        ),
        DOM.p(
            DOM.strong("1. Empirical Beta-Binomial stabilization across six shot types. "),
            "As summarized in Table 1 and Figure 6A, free throws stabilize fastest because true player spread is wide (SD $(_acc_fmt_pct(stab_ft["true_sd"])), ",
            tex("N_{50} = $(_acc_fmt_int(stab_ft["n_50"]))"),
            "). Restricted-area finishing and corner threes stabilize at $(_acc_fmt_int(stab_ra["n_50"])) and $(_acc_fmt_int(stab_c3["n_50"])) attempts, respectively, whereas all 3-pointers (SD $(_acc_fmt_pct(stab_3p["true_sd"]))) and above-the-break threes (SD $(_acc_fmt_pct(stab_atb["true_sd"]))) require $(_acc_fmt_int(stab_3p["n_50"])) and $(_acc_fmt_int(stab_atb["n_50"])) attempts for 50% reliability—and well over 1,300 attempts for 80% reliability.",
        ),
        data_table(
            ["NBA Shot Type", "Qualifying Players", "Population Mean", "True Skill SD", tex("N_{50}") * " (50% Reliability)", tex("N_{80}") * " (80% Reliability)"],
            stab_rows;
            caption = "Table 1: Marginal Beta-Binomial dispersion and stabilization thresholds in 2024–25 NBA regular-season data.",
        ),
        DOM.p(
            DOM.strong("2. Observed NBA streak frequencies and within-bin regression to the mean. "),
            "Slicing chronological player logs into non-overlapping 100-shot 3PT blocks and 50-shot FT blocks—grouped by leave-block-out accuracy to eliminate mechanical self-correlation—aligns closely with theory (Figure 6B): in the 36%–40% 3PT tier, $(_acc_fmt_pct(sv3_36_40["observed_streak_rate"])) of 100-shot blocks contain a 5-make streak, matching the i.i.d. prediction of $(_acc_fmt_pct(sv3_36_40["theory_iid_rate"])). In the raw ",
            tex("\\ge 40\\%"),
            " leave-block-out bin, observed streaks sit at $(_acc_fmt_pct(sv3_ge40["observed_streak_rate"])) versus $(_acc_fmt_pct(sv3_ge40["theory_iid_rate"])) implied by the bin mean—reflecting regression to the mean inside noisy holdout slices.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig6_nba_stabilization_streaks"]);
            number = "Figure 6",
            title = "2024–25 NBA Empirical Stabilization Thresholds and Block-Level Streak Rates",
            caption = "Panel A reports marginal Beta-Binomial " *
                tex("N_{50}") *
                " and " *
                tex("N_{80}") *
                " thresholds across six pre-shot NBA categories; Panel B compares observed 100-shot 3PT 5-streak and 50-shot FT 10-streak frequencies (with block counts and 95% Wilson CIs) against exact theoretical curves.",
        ),
        DOM.p(
            DOM.strong("3. Strictly leak-free early-season and cross-season prediction benchmarks. "),
            "Using only each player's first ",
            tex("N_{\\text{obs}} \\in \\{25, 50, 100, 150, 200\\}"),
            " three-pointers (plus strictly prior FT% and shot-mix features) to predict rest-of-season 3PT% (Figure 7A–B), Raw MLE suffers $(_acc_fmt_pct(e3_25_mle["rmse_weighted"]; digits = 2)) weighted RMSE at 25 attempts ($(_acc_fmt_pct(e3_25_mle["talent_rmse"]; digits = 2)) true-talent RMSE), whereas Empirical Bayes cuts error to $(_acc_fmt_pct(e3_25_eb["rmse_weighted"]; digits = 2)) ($(_acc_fmt_pct(e3_25_eb["talent_rmse"]; digits = 2)) talent RMSE). Even at 100 attempts, Empirical Bayes ($(_acc_fmt_pct(e3_100_eb["rmse_weighted"]; digits = 2))) substantially beats Raw MLE ($(_acc_fmt_pct(e3_100_mle["rmse_weighted"]; digits = 2))).",
        ),
        isnothing(jokic_ex) ? DOM.p("") : DOM.p(
            "A clear $(ds["season_label"]) case is Nikola Jokić: after shooting $(_acc_fmt_pct(jokic_ex["obs_pct"])) on his first 100 threes, Empirical Bayes projected $(_acc_fmt_pct(jokic_ex["eb_pred"])), and over his remaining $(_acc_fmt_int(jokic_ex["n_rem"])) threes he regressed to $(_acc_fmt_pct(jokic_ex["rem_pct"])). Across 2015–2025 consecutive seasons ($(_acc_fmt_int(c3_mle["n_pairs"])) pairs, Figure 7C), Multi-Signal EB (adding Year-",
            tex("t"),
            " FT% and 3PT attempt rate) lowers out-of-sample RMSE from $(_acc_fmt_pct(c3_mle["rmse_weighted"]; digits = 2)) (raw) and $(_acc_fmt_pct(c3_eb["rmse_weighted"]; digits = 2)) (EB) to $(_acc_fmt_pct(c3_mul["rmse_weighted"]; digits = 2)) (talent RMSE from $(_acc_fmt_pct(c3_mle["talent_rmse"]; digits = 2)) to $(_acc_fmt_pct(c3_mul["talent_rmse"]; digits = 2))). Similarly, at 20 free-throw attempts (Figure 7D), shrinkage reduces weighted RMSE from $(_acc_fmt_pct(eft_20_mle["rmse_weighted"]; digits = 2)) to $(_acc_fmt_pct(eft_20_eb["rmse_weighted"]; digits = 2)).",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig7_nba_prediction_benchmark"]);
            number = "Figure 7",
            title = "NBA Early-Season and Cross-Season Out-of-Sample Prediction Benchmarks",
            caption = "Panel A tracks rest-of-season 3PT% weighted RMSE across early-season windows; Panel B plots first 100 3PA versus rest-of-season 3PT% highlighting Nikola Jokić; Panel C compares 2015–2025 Year " *
                tex("t \\to t+1") *
                " weighted and true-talent RMSE; Panel D shows rest-of-season FT% error across 20–100 attempts.",
        ),
    )

    sec6 = DOM.section(
        DOM.h2("6. Shot-Context Accuracy Gradients & Observation Protocol Information Efficiency"),
        DOM.p(
            "Raw shooting percentages are also confounded by shot difficulty. Decomposing $(ds["season_label"]) NBA shots strictly by pre-shot attributes (excluding assist labels recorded only on makes) reveals sharp conversion gradients (Figure 8A): catch/jump threes convert $(_acc_fmt_num(ctx["jump_vs_pullup_3pt_diff_pp"]; digits = 2)) percentage points higher than pullup/stepback threes, and corner threes convert $(_acc_fmt_num(ctx["corner_vs_atb_3pt_diff_pp"]; digits = 2)) points higher than above-the-break threes. Meanwhile, free-throw percentage correlates positively with 3PT% across $(_acc_fmt_int(ctx["n_corr_players"])) high-volume NBA shooters (",
            tex("r = $(_acc_fmt_num(ctx["ft_to_3pt_r"]; digits = 2))"),
            ", Figure 8B), explaining why FT% provides valuable cross-skill shrinkage signal.",
        ),
        DOM.p(
            "Finally, if you only observe ",
            tex("N = 100"),
            " three-point attempts to estimate true accuracy, which summary statistic should you record? Across 2,000 Monte Carlo simulations, we compare the ",
            DOM.strong("relative information efficiency"),
            " of three observation protocols—defined via the inverse ratio of posterior variances relative to full counting:",
        ),
        tex_block("\\text{Relative Efficiency} = \\frac{\\text{Var}_{\\text{Full Counts}}}{\\text{Var}_{\\text{Protocol}}} \\approx \\frac{N_{\\text{eff}}}{N}."),
        DOM.p(
            "Figures 8C and 8D quantify the efficiency gap across true accuracies from 30% to 60%:",
        ),
        DOM.ul(
            DOM.li(
                DOM.strong("Protocol A (Full Counts " * tex("k / N") * "): "),
                "Maintains 4.0%–5.5% RMSE across 30%–60% true accuracy, serving as the 100% statistical information benchmark.",
            ),
            DOM.li(
                DOM.strong("Protocol B (First-Streak Waiting Time " * tex("T_5") * "): "),
                "RMSE rises to $(_acc_fmt_pct(pr_40_wait["rmse"]; digits = 2))–$(_acc_fmt_pct(pr_60_wait["rmse"]; digits = 2)) across 40%–60% accuracy, retaining only ~$(_acc_fmt_pct(pr_40_wait["relative_efficiency"])) information efficiency because all remaining shot counts are discarded.",
            ),
            DOM.li(
                DOM.strong("Protocol C (Binary Streak Indicator " * tex("L_N \\ge 5") * "): "),
                "At 40% accuracy, RMSE is $(_acc_fmt_pct(pr_40_bin["rmse"]; digits = 2)) with $(_acc_fmt_pct(pr_40_bin["relative_efficiency"])) relative efficiency; at 50%–60%, nearly all sequences contain a 5-streak, leaving the indicator almost uninformative.",
            ),
        ),
        callout_box(
            "Summary: Three Statistical Rules for Evaluating Shooting Accuracy",
            [
                "1. Record full makes and attempts (" * tex("k / N") * ") rather than streaks alone: over 100 shots, full counts deliver more than 4x the statistical information of tracking 5-make streaks.",
                "2. Always recover the hidden denominator " * tex("N") * ": a 10-FT streak inside 100 attempts centers true accuracy around $(_acc_fmt_pct(ft_p_100["post_mean"])), and a 5-3PT streak inside 200 attempts centers around $(_acc_fmt_pct(tp_p_200["post_mean"])).",
                "3. Scale shrinkage to population spread: narrow-spread cohorts like NBA 3-point shooters require large stabilization counts (" * tex("N_{50} = $(_acc_fmt_int(stab_3p["n_50"]))") * "), making Empirical Bayes and multi-signal shrinkage essential.",
            ];
            kind = :insight,
        ),
        figure_block(
            joinpath(fig_dir, figs["fig8_context_scouting"]);
            number = "Figure 8",
            title = "NBA Pre-Shot Context Gradients, Cross-Skill Correlation, and 100-Shot Protocol Efficiency",
            caption = "Top panels (A–B) display 2024–25 NBA pre-shot context accuracy (with 95% Wilson CIs and sample sizes) and player-level FT% vs. 3PT% correlation; bottom panels (C–D) compare RMSE and relative information efficiency across three 100-shot observation protocols (2,000 simulations).",
        ),
    )

    return [hero, kpis, verdict, sec1, sec2, sec3, sec4, sec5, sec6]
end
