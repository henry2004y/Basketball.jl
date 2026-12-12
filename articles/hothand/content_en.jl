# English (EN) translation strictly synchronized with content_zh.jl for Topic 3: The Hot Hand

function _hh_zone_en(name::AbstractString)
    return name
end

function _hh_subgroup_en(name::AbstractString)
    return name
end

function _hh_slot_en(name::AbstractString)
    name == "1_of_2" && return "Shot 1 of 2"
    name == "2_of_2" && return "Shot 2 of 2"
    name == "1_of_1" && return "And-1 (1 of 1)"
    name == "tech_flagrant" && return "Technical / Flagrant"
    name == "1_of_3" && return "Shot 1 of 3"
    name == "2_of_3" && return "Shot 2 of 3"
    name == "3_of_3" && return "Shot 3 of 3"
    return name
end

function hothand_content_en(res::AbstractDict, fig_dir::AbstractString)
    ds = res["dataset"]
    sim = res["theory_simulations"]
    xfg = res["xfg_model"]
    ft = res["free_throw"]
    fg = res["field_goal"]
    lat = res["latent_state"]
    cases = res["case_studies"]
    figs = res["figures"]

    ms_rows = sim["miller_sanjurjo"]
    ms_n10_k1 = _hh_find_by2(ms_rows, "n_shots", 10, "streak_k", 1)
    ms_n10_k2 = _hh_find_by2(ms_rows, "n_shots", 10, "streak_k", 2)
    ms_n20_k1 = _hh_find_by2(ms_rows, "n_shots", 20, "streak_k", 1)
    ms_n20_k2 = _hh_find_by2(ms_rows, "n_shots", 20, "streak_k", 2)

    rs_rows = sim["random_streaks"]
    rs_20_3 = _hh_find_by2(rs_rows, "n_shots", 20, "streak_len", 3)
    rs_20_4 = _hh_find_by2(rs_rows, "n_shots", 20, "streak_len", 4)
    rs_25_4 = _hh_find_by2(rs_rows, "n_shots", 25, "streak_len", 4)

    fg_ct = fg["contrast_table"]
    fg_k1 = _hh_find_by(fg_ct, "streak_k", 1)
    fg_k2 = _hh_find_by(fg_ct, "streak_k", 2)
    fg_k3 = _hh_find_by(fg_ct, "streak_k", 3)

    fg_sp = fg["streak_profile"]
    sp_m3 = _hh_find_by(fg_sp, "streak_bucket", "<=-3")
    sp_m1 = _hh_find_by(fg_sp, "streak_bucket", "-1")
    sp_p1 = _hh_find_by(fg_sp, "streak_bucket", "+1")
    sp_p2 = _hh_find_by(fg_sp, "streak_bucket", "+2")
    sp_p3 = _hh_find_by(fg_sp, "streak_bucket", ">=+3")

    ft_seq_k1 = _hh_find_by(ft["seq_table"], "streak_k", 1)
    ft_seq_k2 = _hh_find_by(ft["seq_table"], "streak_k", 2)

    sub_rows = fg["subgroups"]
    sub_3p = _hh_find_by(sub_rows, "subgroup", "3-Pointers")
    sub_rim = _hh_find_by(sub_rows, "subgroup", "Rim / Layup / Dunk")
    sub_mid = _hh_find_by(sub_rows, "subgroup", "2PT Mid-Range / Paint")
    sub_pull = _hh_find_by(sub_rows, "subgroup", "Pullup / Stepback")
    tg_60 = _hh_find_by(sub_rows, "subgroup", "< 60s")
    tg_180 = _hh_find_by(sub_rows, "subgroup", "60–180s")

    od_all = lat["overdispersion_all"]
    od_3p = lat["overdispersion_3p"]
    od_ft = lat["overdispersion_ft"]
    hmm_all = lat["hmm_all"]
    hmm_3p = lat["hmm_3p"]

    curry = cases["curry"]
    giannis = cases["giannis"]
    c_hot = curry["hottest_game"]
    c_cold = curry["coldest_game"]
    g_hot = giannis["hottest_game"]
    g_cold = giannis["coldest_game"]

    hero = DOM.section(
        DOM.span("Topic 3 · The Hot Hand & Shooting Streaks"; class = "topic-badge"),
        DOM.h1(
            "Is the Shooting \"Hot Hand\" Real, or Just Our Brain Misreading Randomness?";
            class = "article-title",
        ),
        DOM.p(
            "Every basketball player recognizes the feeling: on some nights you enter \"the Zone\" where every shot looks effortless, while on others the rim feels sealed shut. Using all $(_hh_fmt_int(ds["n_games"])) games and $(_hh_fmt_int(ds["n_total_shots"])) shot-by-shot play-by-play events from the $(ds["season_label"]) NBA Regular Season, we combine Miller–Sanjurjo finite-sample debiasing, a pre-shot expected field-goal model (",
            tex("\\widehat{\\text{xFG}}"),
            "), 21-point Gauss–Hermite game-level volatility estimation, and a 2-state Hidden Markov Model to put the Hot Hand on rigorous statistical trial.";
            class = "article-subtitle",
        ),
        DOM.div(
            DOM.span("Sample: $(ds["season_label"]) Regular Season"),
            DOM.span("Methods: Permutation Nulls · Conditional Bernoulli · 21-pt Gauss–Hermite · 2-State HMM"),
            DOM.span("Case Studies: Stephen Curry & Giannis Antetokounmpo");
            class = "article-meta",
        );
        class = "hero",
    )

    kpis = kpi_grid([
        (
            label = "Play-by-Play Shot Sample",
            value = _hh_fmt_int(ds["n_fg"]),
            note = "Field-goal attempts (plus $(_hh_fmt_int(ds["n_ft"])) free throws) across $(_hh_fmt_int(ds["n_games"])) games",
        ),
        (
            label = "Unguarded Free-Throw Hot Hand",
            value = _hh_fmt_pp(ft["cmh_diff_pp"]),
            note = "Within-player CMH test (" * tex("p $(_hh_fmt_pval_eq(ft["cmh_p_value"]))") * "); night-to-night " * tex("\\hat{\\sigma}_{\\text{FT}} = $(_hh_fmt_num(od_ft["sigma_game"]; digits=3))"),
        ),
        (
            label = "Heat Check Difficulty Penalty",
            value = _hh_fmt_pp(fg_k1["heat_check_xfg_pp"]),
            note = "Expected xFG drops after a make (" * tex("p $(_hh_fmt_pval_eq(fg_k1["heat_check_p_value"]))") * "); avg distance +$(_hh_fmt_num(fg_k1["delta_dist_ft"])) ft",
        ),
        (
            label = "Difficulty-Adjusted FG Hot Hand",
            value = _hh_fmt_pp(fg_k1["debiased_resid_pp"]),
            note = "All FGs conditional-Bernoulli " * tex("p $(_hh_fmt_pval_eq(fg_k1["resid_p_value"]))") * "; 2-state HMM does not beat null",
        ),
    ])

    verdict = callout_box(
        "Core Verdict: Neither Pure Myth Nor Supernatural Zone—A Dual-Mechanism Reality",
        [
            "In unguarded free throws—our cleanest laboratory free of shot-selection shifts and defenders—a small but statistically genuine hot hand does exist: within two-shot trips, making the first free throw raises the same player's second-shot conversion by $(_hh_fmt_pp(ft["cmh_diff_pp"])) under exact Cochran–Mantel–Haenszel pairing (" *
            tex("p $(_hh_fmt_pval_eq(ft["cmh_p_value"]))") *
            "; covariate-adjusted logistic marginal effect $(_hh_fmt_pp(ft["glm_marginal_pp"])), " *
            tex("p $(_hh_fmt_pval_eq(ft["glm_prev_make_p_value"]))") *
            "), accompanied by significant game-to-game state variance (" *
            tex("\\hat{\\sigma}_{\\text{game}} = $(_hh_fmt_num(od_ft["sigma_game"]; digits=3))") *
            ", or $(_hh_fmt_pp(od_ft["plus_1sd_pp"])) / $(_hh_fmt_pp(od_ft["minus_1sd_pp"])) at " *
            tex("\\pm 1") *
            " SD, " *
            tex("p $(_hh_fmt_pval_eq(od_ft["p_value"]))") *
            ").",
            "In live NBA field goals, however, once we control for shot location, distance, shot type, and leave-one-game-out player baseline skill, the league-wide shot-to-shot residual hot hand vanishes to zero (" *
            tex("k=1") *
            " debiased residual $(_hh_fmt_pp(fg_k1["debiased_resid_pp"])), " *
            tex("p $(_hh_fmt_pval_eq(fg_k1["resid_p_value"]))") *
            "). Game-to-game field-goal overdispersion is likewise non-significant (" *
            tex("\\hat{\\sigma}_{\\text{game}} = $(_hh_fmt_num(od_all["sigma_game"]; digits=3))") *
            ", " *
            tex("p $(_hh_fmt_pval_eq(od_all["p_value"]))") *
            "), and the 2-state \"Zone\" Hidden Markov Model fails both BIC selection and likelihood-ratio testing (" *
            tex("\\text{LRT} = $(_hh_fmt_num(hmm_all["lrt_stat"]))") *
            ", " *
            tex("p $(_hh_fmt_pval_eq(hmm_all["p_value"]))") *
            ").",
            "What players and fans experience as dramatic hot and cold streaks stems primarily from three forces: (1) pure i.i.d. randomness routinely generates 4-make streaks (occurring in $(_hh_fmt_pct(rs_20_4["prob_make_streak"])) of 20-shot games by chance alone); (2) shooters actively change shot selection after makes (the Heat Check reduces expected xFG by $(_hh_fmt_pp(fg_k1["heat_check_xfg_pp"]))); and (3) defenses tighten perimeter closeouts, creating a slight $(_hh_fmt_pp(sub_3p["prev_make_pp"])) residual dip on subsequent threes, whereas rim finishes show a modest $(_hh_fmt_pp(sub_rim["prev_make_pp"])) momentum boost.",
        ];
        kind = :verdict,
    )

    sec1 = DOM.section(
        DOM.h2("1. Why Both Intuition and Naive Statistics Get Fooled"),
        DOM.p(
            "The Hot Hand is famous in modern statistics because of two opposing traps. The first is human intuition underestimating random clustering: even for a shooter whose true hit probability never budges from the $(ds["season_label"]) league average of $(_hh_fmt_pct(ds["league_fg_pct"])), a 20-shot game produces at least one streak of 3+ consecutive makes $(_hh_fmt_pct(rs_20_3["prob_make_streak"])) of the time and a 4+ make streak $(_hh_fmt_pct(rs_20_4["prob_make_streak"])) of the time; in a 25-shot game, a 4-make streak appears nearly half the time ($(_hh_fmt_pct(rs_25_4["prob_make_streak"]))) purely from coin-flip variance. Counting cold streaks too, a 20-shot game contains a 4-make or 4-miss run $(_hh_fmt_pct(rs_20_4["prob_either_streak"])) of the time.",
        ),
        DOM.p(
            "The second trap is the counter-intuitive theorem proved by Miller and Sanjurjo (2018, Econometrica). In 1985, Gilovich, Vallone, and Tversky compared sample shooting percentages following makes versus misses and famously declared the hot hand a fallacy. Miller and Sanjurjo proved that in a finite i.i.d. sequence of length ",
            tex("n"),
            ", conditioning on trials immediately preceded by ",
            tex("k"),
            " makes induces a strict downward selection bias below true ",
            tex("p"),
            ". In our Monte Carlo demonstration at ",
            tex("p"),
            " = $(_hh_fmt_pct(ms_n10_k1["true_p"])), a 10-shot i.i.d. sequence yields an expected naive contrast ",
            tex("\\hat{P}(\\text{Hit} \\mid +1) - \\hat{P}(\\text{Hit} \\mid -1)"),
            " of $(_hh_fmt_pp(100.0 * ms_n10_k1["naive_hit_minus_miss"])) (and $(_hh_fmt_pp(100.0 * ms_n10_k2["naive_hit_minus_miss"])) for ",
            tex("k=2"),
            "); even at 20 shots, naive differences remain biased downward by $(_hh_fmt_pp(100.0 * ms_n20_k1["naive_hit_minus_miss"])) (",
            tex("k=1"),
            ") and $(_hh_fmt_pp(100.0 * ms_n20_k2["naive_hit_minus_miss"])) (",
            tex("k=2"),
            "). Subtracting each sequence's exact within-game permutation null completely eliminates this artifact.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig1_miller_sanjurjo"]);
            number = "Figure 1",
            title = "Streaks Under Pure Chance and the Miller–Sanjurjo Finite-Sample Bias",
            caption = "Panel A: Probability of observing a 3–6 make streak in one game under an i.i.d. $(_hh_fmt_pct(ms_n10_k1["true_p"])) shooter. Panel B: Expected naive conditional contrast under the same i.i.d. null, alongside exact within-sequence permutation debiasing.",
        ),
        callout_box(
            "Intuition Check: Why Does a 3-Flip Fair Coin Average 41.7%?",
            [
                "A fair coin does not actually lose accuracy after heads (its true next-flip probability is always 50%). Rather, computing a conditional proportion within each short sequence and averaging across sequences introduces weighting distortion. With 3 fair coin flips (1 = make, 0 = miss), 6 of the 8 equally likely outcomes contain at least one flip immediately following a 1: 1,1,1 gives 100% (2/2), 1,1,0 gives 50% (1/2), 1,0,1, 1,0,0, and 0,1,0 each give 0% (0/1), and 0,1,1 gives 100% (1/1). Averaging those 6 sequences yields " *
                tex("(100\\% + 50\\% + 0\\% + 0\\% + 100\\% + 0\\%) / 6 \\approx 41.7\\% < 50\\%") *
                ". Because streaks pack multiple opportunities into one denominator while make-then-miss sequences get full single-sequence weight at 0%, post-miss accuracy symmetrically averages 58.3%, creating a spurious -16.7% contrast on a fair coin.",
                "Importantly, fixing this mathematical bias simply re-zeroes the measuring ruler—it does not guarantee a hot hand in every setting. When Miller and Sanjurjo (2018) re-analyzed the original 1985 unguarded shooting-experiment data after removing this negative bias, a modest positive hot hand emerged (matching our NBA free-throw finding in Section 2). In live NBA field goals with active defensive closeouts and Heat Checks, however, the league-wide net sequential effect remains near zero even on a perfectly calibrated ruler.",
            ];
            kind = :insight,
        ),
    )

    streak_tbl_rows = []
    for n_val in (10, 15, 20, 25)
        r3 = _hh_find_by2(rs_rows, "n_shots", n_val, "streak_len", 3)
        r4 = _hh_find_by2(rs_rows, "n_shots", n_val, "streak_len", 4)
        r5 = _hh_find_by2(rs_rows, "n_shots", n_val, "streak_len", 5)
        r6 = _hh_find_by2(rs_rows, "n_shots", n_val, "streak_len", 6)
        push!(
            streak_tbl_rows,
            [
                "$(n_val) FGA",
                _hh_fmt_pct(r3["prob_make_streak"]),
                _hh_fmt_pct(r4["prob_make_streak"]),
                _hh_fmt_pct(r5["prob_make_streak"]),
                _hh_fmt_pct(r6["prob_make_streak"]),
                _hh_fmt_pct(r4["prob_either_streak"]),
            ],
        )
    end

    sec1_tbl = data_table(
        ["Game Volume", "P(≥3 Makes)", "P(≥4 Makes)", "P(≥5 Makes)", "P(≥6 Makes)", "P(≥4 Make or Miss)"],
        streak_tbl_rows;
        caption = "Table 1: Probability of observing shooting streaks within a single game under pure i.i.d. Bernoulli shooting at $(_hh_fmt_pct(ms_n10_k1["true_p"])) (20,000 simulations).",
    )

    sec2 = DOM.section(
        DOM.h2("2. A Modest Real Hot Hand in NBA Free Throws"),
        DOM.p(
            "To test physiological rhythm without defensive pressure or shot-selection shifts, the free-throw line is the ideal natural experiment: fixed 15-foot distance, zero defense, and identical setup. Across $(_hh_fmt_int(ft["n_ft_total"])) free throws in $(ds["season_label"]), there are $(_hh_fmt_int(ft["n_pairs"])) paired two-shot trips (",
            tex("1\\text{ of }2 \\to 2\\text{ of }2"),
            ").",
        ),
        DOM.p(
            "First, the data expose a sharp mechanical calibration jump: Shot 1 converts at $(_hh_fmt_pct(ft["pct_shot1"])), whereas Shot 2 jumps to $(_hh_fmt_pct(ft["pct_shot2"])) ($(_hh_fmt_pp(ft["warmup_jump_pp"]))). Thus, Shot 2 should not be directly benchmarked against pooled Shot 1+2 averages. Naively pooling Shot 2 after a Shot 1 make ($(_hh_fmt_pct(ft["naive_p2_given_make"]))) versus after a miss ($(_hh_fmt_pct(ft["naive_p2_given_miss"]))) shows a $(_hh_fmt_pp(ft["naive_pair_diff_pp"])) gap—mostly inflated by player-skill heterogeneity.",
        ),
        DOM.p(
            "Using an exact within-player Cochran–Mantel–Haenszel (CMH) stratified estimator across $(ft["cmh_n_players"]) players eliminates both between-player skill differences and the Shot 1-to-2 calibration shift simultaneously. A clean, statistically significant signal remains: making Shot 1 raises the same shooter's Shot 2 conversion by $(_hh_fmt_pp(ft["cmh_diff_pp"])) (SE $(_hh_fmt_pp(ft["cmh_se_pp"])), ",
            tex("z = $(_hh_fmt_num(ft["cmh_z"]))"),
            ", ",
            tex("p $(_hh_fmt_pval_eq(ft["cmh_p_value"]))"),
            "). A covariate-adjusted logistic GLM controlling for leave-one-game-out player FT baseline, home court, and clutch context yields a log-odds coefficient of ",
            tex("$(_hh_fmt_num(ft["glm_prev_make_logit"]; digits=3, signed=true))"),
            " (marginal effect $(_hh_fmt_pp(ft["glm_marginal_pp"])), ",
            tex("p $(_hh_fmt_pval_eq(ft["glm_prev_make_p_value"]))"),
            "). In unguarded repetition, these results support modest short-term carryover—though its magnitude is ~1.6% to 2.2% rather than +20%.",
        ),
        DOM.p(
            "When extending the test across all in-game free throws separated by many minutes of gameplay ($(_hh_fmt_int(ft_seq_k1["n_games"])) player-games with ≥4 FTA), the observed ",
            tex("k=1"),
            " gap of $(_hh_fmt_pp(ft_seq_k1["obs_diff_pp"])) falls slightly below the within-game permutation null of $(_hh_fmt_pp(ft_seq_k1["perm_null_pp"])) (debiased $(_hh_fmt_pp(ft_seq_k1["debiased_diff_pp"])), ",
            tex("p $(_hh_fmt_pval_eq(ft_seq_k1["p_value"]))"),
            "), and similarly for ",
            tex("k=2"),
            " ($(_hh_fmt_pp(ft_seq_k2["debiased_diff_pp"])), ",
            tex("p $(_hh_fmt_pval_eq(ft_seq_k2["p_value"]))"),
            "). Sequential free-throw carryover operates primarily over seconds within the same trip.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig2_free_throw"]);
            number = "Figure 2",
            title = "Free-Throw Calibration Jump, Pooling Bias, and Within-Player Hot Hand",
            caption = "Panel A: Shot 2 rises $(_hh_fmt_pp(ft["warmup_jump_pp"])) over Shot 1; naive conditional second-shot differences conflate shooter skill with sequence. Panel B: Within-player CMH pairing isolates a genuine $(_hh_fmt_pp(ft["cmh_diff_pp"])) effect (" *
            tex("p $(_hh_fmt_pval_eq(ft["cmh_p_value"]))") *
            "), whereas cross-trip within-game permutations center on zero.",
        ),
    )

    slot_rows = []
    for r in ft["trip_slot_table"]
        push!(slot_rows, [_hh_slot_en(r["ft_slot"]), _hh_fmt_int(r["n_attempts"]), _hh_fmt_pct(r["ft_pct"])])
    end
    sec2_tbl = data_table(
        ["Free-Throw Slot", "Attempts", "Observed FT%"],
        slot_rows;
        caption = "Table 2: $(ds["season_label"]) NBA regular-season free-throw accuracy by trip slot, showing consistent within-trip warm-up gains.",
    )

    sec3 = DOM.section(
        DOM.h2("3. Field Goals: Separating the \"Heat Check\" Penalty from True Hot-Hand Skill"),
        DOM.p(
            "Across live field-goal attempts ($(_hh_fmt_int(ds["n_fg"])) non-heave shots), raw streaks face endogenous difficulty feedback: hot shooters take deeper, tougher \"heat check\" pullups while defenders crowd and double-team them. To disentangle tougher shot selection from genuine conversion boosts, we fit a strict pre-shot expected field-goal model (",
            tex("\\widehat{\\text{xFG}}"),
            ") using only pre-release observables: 2PT/3PT indicator, shot distance, quadratic distance, zone, shot category, home/away, pre-shot score margin, clutch/end-of-quarter context, and each player's leave-one-game-out (LOGO) Empirical Bayes 2PT/3PT shooting baseline. Post-shot outcomes such as assists (recorded only on makes) and blocks (recorded only on misses) are strictly excluded so the model never peeks at the result.",
        ),
        tex_block("\\text{logit}\\!\\left(\\widehat{\\text{xFG}}_{igt}\\right) = \\beta_0 + f(\\text{Distance},\\, \\text{Zone},\\, \\text{Shot Type},\\, \\text{Context}) + \\gamma \\cdot \\text{LOGO\\_Skill}_{i,-g}"),
        DOM.p(
            "The model lowers Brier score from $(_hh_fmt_num(xfg["baseline_brier"]; digits=4)) to $(_hh_fmt_num(xfg["brier_score"]; digits=4)) (Brier skill score $(_hh_fmt_pct(xfg["brier_skill_score"])), log-loss $(_hh_fmt_num(xfg["log_loss"]; digits=4))) and aligns tightly across all five court zones (Restricted Area $(_hh_fmt_pct(_hh_find_by(xfg["zone_summary"], "shot_zone", "Restricted Area")["obs_fg_pct"])), Corner 3 $(_hh_fmt_pct(_hh_find_by(xfg["zone_summary"], "shot_zone", "Corner 3")["obs_fg_pct"])), Above-the-Break 3 $(_hh_fmt_pct(_hh_find_by(xfg["zone_summary"], "shot_zone", "Above-the-Break 3")["obs_fg_pct"])), etc.).",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig3_xfg_calibration"]);
            number = "Figure 3",
            title = "Pre-Shot Expected FG% Calibration and Court-Zone Alignment",
            caption = "Panel A: Decile reliability curve comparing predicted " * tex("\\widehat{\\text{xFG}}") * " against observed FG%. Panel B: Observed FG% matches mean expected FG% across all five NBA court zones.",
        ),
        DOM.p(
            "Decomposing every shot into expected difficulty ",
            tex("\\widehat{\\text{xFG}}_{igt}"),
            " and residual performance ",
            tex("r_{igt} = y_{igt} - \\widehat{\\text{xFG}}_{igt}"),
            " reveals two decisive findings:",
        ),
        DOM.p(
            "First, ",
            DOM.strong("the Heat Check behavioral shift is highly significant"),
            ". Immediately after a make (",
            tex("k=1"),
            "), shooters step back +$(_hh_fmt_num(fg_k1["delta_dist_ft"])) feet farther from the rim and increase 3PT attempt share by $(_hh_fmt_pp(fg_k1["delta_3pr_pp"])), reducing expected ",
            tex("\\widehat{\\text{xFG}}"),
            " by $(_hh_fmt_pp(fg_k1["heat_check_xfg_pp"])) (",
            tex("p $(_hh_fmt_pval_eq(fg_k1["heat_check_p_value"]))"),
            "). At ",
            tex("k=3"),
            ", compositional selection flips because players reaching 3+ consecutive makes disproportionately include rim-running bigs (3PT rate shifts by $(_hh_fmt_pp(fg_k3["delta_3pr_pp"])), raising ",
            tex("\\widehat{\\text{xFG}}"),
            " by $(_hh_fmt_pp(fg_k3["heat_check_xfg_pp"]))).",
        ),
        DOM.p(
            "Second, ",
            DOM.strong("after adjusting for pre-shot observables, the league-wide sequential hot hand sits near zero"),
            ". Against a conditional-Bernoulli null (",
            tex("y^*_{igt} \\sim \\text{Bernoulli}(\\widehat{\\text{xFG}}_{igt})"),
            ", $(_hh_fmt_int(ds["n_perm"])) replicates), the debiased residual contrast is $(_hh_fmt_pp(fg_k1["debiased_resid_pp"])) at ",
            tex("k=1"),
            " (",
            tex("z = $(_hh_fmt_num(fg_k1["resid_z"]))"),
            ", ",
            tex("p $(_hh_fmt_pval_eq(fg_k1["resid_p_value"]))"),
            "), $(_hh_fmt_pp(fg_k2["debiased_resid_pp"])) at ",
            tex("k=2"),
            " (",
            tex("p $(_hh_fmt_pval_eq(fg_k2["resid_p_value"]))"),
            "), and $(_hh_fmt_pp(fg_k3["debiased_resid_pp"])) at ",
            tex("k=3"),
            " (",
            tex("p $(_hh_fmt_pval_eq(fg_k3["resid_p_value"]))"),
            "). Player-clustered logistic regression with a fixed ",
            tex("\\text{logit}(\\widehat{\\text{xFG}}_{igt})"),
            " offset similarly shows a null prior-make slope of ",
            tex("$(_hh_fmt_num(fg["prev_make_logit"]; digits=4, signed=true))"),
            " ($(_hh_fmt_pp(fg["prev_make_pp"])), ",
            tex("p $(_hh_fmt_pval_eq(fg["prev_make_p_value"]))"),
            ").",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig4_heat_check_vs_hothand"]);
            number = "Figure 4",
            title = "Shot Difficulty (Heat Check) vs. Difficulty-Adjusted Residuals Across Streaks",
            caption = "Panel A: Observed FG% tracks expected " * tex("\\widehat{\\text{xFG}}") * " closely and dips after +1/+2 makes as shots become tougher. Panel B: Excess conversion fluctuates tightly around zero across all streak buckets.",
        ),
        callout_box(
            "Reading Figure 4A: Why Do Both Observed FG% and Expected xFG% Rebound at ≥+3?",
            [
                "Two opposing forces trade off as the streak threshold rises. At +1 and +2, most perimeter shooters qualify frequently, so the Heat Check dominates: compared with the -1 bucket (mean distance $(_hh_fmt_num(sp_m1["mean_dist"])) ft, 3PT rate $(_hh_fmt_pct(sp_m1["three_pt_rate"]))), average shot distance stretches to $(_hh_fmt_num(sp_p1["mean_dist"])) and $(_hh_fmt_num(sp_p2["mean_dist"])) ft while 3PT share jumps to $(_hh_fmt_pct(sp_p1["three_pt_rate"])) and $(_hh_fmt_pct(sp_p2["three_pt_rate"])), pulling both curves downward. At ≥+3, however, cross-player selection overwhelms the Heat Check: a 36% perimeter shooter hits three in a row only " *
                tex("0.36^3 \\approx 4.7\\%") *
                " of the time, whereas a 65% rim finisher hits three in a row " *
                tex("0.65^3 \\approx 27.5\\%") *
                " of the time—nearly six times as often. Consequently, the ≥+3 bucket heavily concentrates closer, higher-baseline finishers: mean distance drops back to $(_hh_fmt_num(sp_p3["mean_dist"])) ft, 3PT share falls to $(_hh_fmt_pct(sp_p3["three_pt_rate"])), and expected xFG% climbs to $(_hh_fmt_pct(sp_p3["mean_xfg"]; digits = 2)).",
                "This is exactly why Figure 4A cannot be read without the residuals in Figure 4B: at ≥+3, observed FG% ($(_hh_fmt_pct(sp_p3["raw_fg_pct"]; digits = 2))) and expected xFG% ($(_hh_fmt_pct(sp_p3["mean_xfg"]; digits = 2))) align closely (residual $(_hh_fmt_pp(100.0 * sp_p3["mean_resid"]))), showing the rebound reflects who reaches three consecutive makes rather than a hot-hand boost. Symmetrically, the ≤-3 bucket concentrates missed-three sequences (3PT rate $(_hh_fmt_pct(sp_m3["three_pt_rate"]))), pulling expected xFG% down to $(_hh_fmt_pct(sp_m3["mean_xfg"]; digits = 2)).",
            ];
            kind = :insight,
        ),
    )

    ct_rows = []
    for r in fg_ct
        push!(
            ct_rows,
            [
                "k = $(r["streak_k"])",
                _hh_fmt_int(r["n_hot"]) * " / " * _hh_fmt_int(r["n_cold"]),
                _hh_fmt_pp(r["raw_diff_pp"]),
                _hh_fmt_pp(r["heat_check_xfg_pp"]),
                _hh_fmt_pp(r["delta_3pr_pp"]),
                _hh_fmt_pp(r["debiased_resid_pp"]),
                _hh_fmt_pval(r["resid_p_value"]),
            ],
        )
    end
    sec3_tbl = data_table(
        ["Streak Threshold", "Shots (+k / -k)", "Raw FG% Diff", "Heat Check ΔxFG", "Δ3PT Rate", "Debiased Residual", "Cond-Null p-value"],
        ct_rows;
        caption = "Table 3: Field-goal Heat Check difficulty shifts and conditional-Bernoulli difficulty-adjusted hot-hand tests ($(ds["season_label"])).",
    )

    sec4 = DOM.section(
        DOM.h2("4. Shot-Type Divergence & Time Decay: Perimeter Tightening vs. Rim Momentum"),
        DOM.p(
            "Breaking the $(_hh_fmt_int(ds["n_fg"])) field-goal attempts into shot categories uncovers a striking tactical split behind the zero league-wide average:",
        ),
        DOM.p(
            "• ",
            DOM.strong("3-Pointers ($(_hh_fmt_int(sub_3p["n_shots"])) shots)"),
            ": After a make, subsequent threes exhibit a ",
            DOM.strong(_hh_fmt_pp(sub_3p["prev_make_pp"])),
            " residual (",
            tex("p $(_hh_fmt_pval_eq(sub_3p["prev_make_p"]))"),
            "). Rather than shooters cooling down, this likely reflects tighter defensive closeouts—defenders closing an extra half-step on hot perimeter shooters, an adjustment invisible to static shot coordinates.",
        ),
        DOM.p(
            "• ",
            DOM.strong("Rim / Layup / Dunk ($(_hh_fmt_int(sub_rim["n_shots"])) shots)"),
            ": The sole category with a significant positive carryover (",
            DOM.strong(_hh_fmt_pp(sub_rim["prev_make_pp"])),
            ", ",
            tex("p $(_hh_fmt_pval_eq(sub_rim["prev_make_p"]))"),
            "; conditional-null ",
            tex("p $(_hh_fmt_pval_eq(sub_rim["resid_k1_p"]))"),
            "), capturing transition momentum, interior mismatches, and rim-protector foul trouble.",
        ),
        DOM.p(
            "• ",
            DOM.strong("2PT Mid-Range / Paint ($(_hh_fmt_int(sub_mid["n_shots"])) shots) & Pullup / Stepbacks ($(_hh_fmt_int(sub_pull["n_shots"])) shots)"),
            ": Both sit statistically indistinguishable from zero at $(_hh_fmt_pp(sub_mid["prev_make_pp"])) (",
            tex("p $(_hh_fmt_pval_eq(sub_mid["prev_make_p"]))"),
            ") and $(_hh_fmt_pp(sub_pull["prev_make_pp"])) (",
            tex("p $(_hh_fmt_pval_eq(sub_pull["prev_make_p"]))"),
            ").",
        ),
        DOM.p(
            "• ",
            DOM.strong("Time-Gap Decay"),
            ": Shots taken within 60 seconds of a make lean slightly positive ($(_hh_fmt_pp(tg_60["prev_make_pp"])), ",
            tex("p $(_hh_fmt_pval_eq(tg_60["prev_make_p"]))"),
            "), dip at 60–180 seconds ($(_hh_fmt_pp(tg_180["prev_make_pp"])), ",
            tex("p $(_hh_fmt_pval_eq(tg_180["prev_make_p"]))"),
            "), and settle near zero (statistically null) beyond three minutes.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig5_shot_type_decay"]);
            number = "Figure 5",
            title = "Difficulty-Adjusted Hot-Hand Effect by Shot Type and Inter-Shot Time Gap",
            caption = "Panel A: 3-pointers show a $(_hh_fmt_pp(sub_3p["prev_make_pp"])) post-make dip (consistent with tighter closeouts), rim finishes show $(_hh_fmt_pp(sub_rim["prev_make_pp"])) momentum, and mid-range/pullups are null. Panel B: Any faint short-interval bump under 60s fades toward zero after 3 minutes.",
        ),
    )

    sec5 = DOM.section(
        DOM.h2("5. Quantifying \"Hot Nights\" and the Latent Zone State"),
        DOM.p(
            "Could the Hot Hand operate at the game or multi-possession level rather than strictly from one shot to the next? We test both possibilities directly.",
        ),
        DOM.p(
            "First, we estimate ",
            DOM.strong("game-level overdispersion"),
            ": for player ",
            tex("i"),
            " in game ",
            tex("g"),
            ", let ",
            tex("\\text{logit}(p_{igt}) = \\text{logit}(\\widehat{\\text{xFG}}_{igt}) + u_{ig}"),
            " with latent game-night state ",
            tex("u_{ig} \\sim \\mathcal{N}(0, \\sigma_{\\text{game}}^2)"),
            ", evaluated via 21-point Gauss–Hermite marginal likelihood:",
        ),
        DOM.p(
            "• Across $(_hh_fmt_int(od_all["n_games"])) player-games with ≥6 FGA, standardized game residuals ",
            tex("Z_{ig}"),
            " hug the pure independent ",
            tex("\\mathcal{N}(0, 1)"),
            " null: dispersion ratio ",
            tex("\\hat{\\phi} = $(_hh_fmt_num(od_all["dispersion_ratio"]; digits=3))"),
            " (null = 1.000), with $(_hh_fmt_pct(od_all["frac_gt_2sd"]; digits=2)) of games exceeding ",
            tex("|Z| \\ge 1.96"),
            " (vs. $(_hh_fmt_pct(od_all["expected_frac_gt_2sd"]; digits=2)) theoretical). The MLE game volatility is ",
            tex("\\hat{\\sigma}_{\\text{game}} = $(_hh_fmt_num(od_all["sigma_game"]; digits=3))"),
            " (95% profile CI [$(_hh_fmt_num(od_all["sigma_ci_low"]; digits=3)), $(_hh_fmt_num(od_all["sigma_ci_high"]; digits=3))], ",
            tex("\\text{LRT} = $(_hh_fmt_num(od_all["lrt_stat"]))"),
            ", ",
            tex("p $(_hh_fmt_pval_eq(od_all["p_value"]))"),
            "). On 3-pointers alone ($(_hh_fmt_int(od_3p["n_games"])) games), dispersion is $(_hh_fmt_num(od_3p["dispersion_ratio"]; digits=3)) and ",
            tex("\\hat{\\sigma}_{\\text{game}} = 0.000"),
            " (",
            tex("p $(_hh_fmt_pval_eq(od_3p["p_value"]))"),
            ").",
        ),
        DOM.p(
            "• By contrast, ",
            DOM.strong("free throws show highly significant night-to-night state variance"),
            ": across $(_hh_fmt_int(od_ft["n_games"])) games with ≥4 FTA, dispersion rises to $(_hh_fmt_num(od_ft["dispersion_ratio"]; digits=3)) and ",
            tex("\\hat{\\sigma}_{\\text{game}} = $(_hh_fmt_num(od_ft["sigma_game"]; digits=3))"),
            " (95% CI [$(_hh_fmt_num(od_ft["sigma_ci_low"]; digits=3)), $(_hh_fmt_num(od_ft["sigma_ci_high"]; digits=3))], ",
            tex("\\text{LRT} = $(_hh_fmt_num(od_ft["lrt_stat"]))"),
            ", ",
            tex("p $(_hh_fmt_pval_eq(od_ft["p_value"]))"),
            "), translating to $(_hh_fmt_pp(od_ft["plus_1sd_pp"])) / $(_hh_fmt_pp(od_ft["minus_1sd_pp"])) at ",
            tex("\\pm 1"),
            " SD around the $(_hh_fmt_pct(od_ft["base_pct"])) FT baseline.",
        ),
        DOM.p(
            "Second, fitting a ",
            DOM.strong("2-state Hidden Markov \"Zone\" Model"),
            " (Normal vs. Zone) via exact log-space Forward likelihood confirms the same verdict: neither all field goals (",
            tex("\\text{LRT} = $(_hh_fmt_num(hmm_all["lrt_stat"]))"),
            ", ",
            tex("p $(_hh_fmt_pval_eq(hmm_all["p_value"]))"),
            ", ",
            tex("\\text{BIC}_{\\text{HMM}} = $(_hh_fmt_int(hmm_all["bic_hmm"]))"),
            " worse than null ",
            tex("\\text{BIC}_0 = $(_hh_fmt_int(hmm_all["bic_null"]))"),
            ", implied Zone duration only $(_hh_fmt_num(hmm_all["expected_zone_shots"])) shots) nor 3-pointers (",
            tex("\\text{LRT} = $(_hh_fmt_num(hmm_3p["lrt_stat"]))"),
            ", ",
            tex("p $(_hh_fmt_pval_eq(hmm_3p["p_value"]))"),
            ") justify a latent Markov Zone state over the difficulty-adjusted null.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig6_overdispersion_hmm"]);
            number = "Figure 6",
            title = "Game-Level Standardized Residuals and Latent Night-to-Night Volatility",
            caption = "Panel A: Standardized game residuals " *
            tex("Z_{ig}") *
            " across $(_hh_fmt_int(od_all["n_games"])) field-goal games closely follow the pure Binomial " *
            tex("\\mathcal{N}(0, 1)") *
            " null (" *
            tex("\\hat{\\phi} = $(_hh_fmt_num(od_all["dispersion_ratio"]; digits=3))") *
            "). Panel B: Game-level " *
            tex("\\hat{\\sigma}_{\\text{game}}") *
            " is indistinguishable from zero for field goals and 3-pointers, but statistically significant for unguarded free throws (" *
            tex("\\hat{\\sigma}_{\\text{FT}} = $(_hh_fmt_num(od_ft["sigma_game"]; digits=3)),\\; p $(_hh_fmt_pval_eq(od_ft["p_value"]))") *
            ").",
        ),
    )

    od_rows = [
        [
            "All Field Goals (≥6 FGA)",
            _hh_fmt_int(od_all["n_games"]),
            _hh_fmt_int(od_all["n_shots"]),
            _hh_fmt_num(od_all["dispersion_ratio"]; digits = 3),
            _hh_fmt_num(od_all["sigma_game"]; digits = 3) * " [$(_hh_fmt_num(od_all["sigma_ci_low"]; digits=3)), $(_hh_fmt_num(od_all["sigma_ci_high"]; digits=3))]",
            _hh_fmt_pp(od_all["plus_1sd_pp"]),
            _hh_fmt_pval(od_all["p_value"]),
        ],
        [
            "3-Pointers (≥4 3PA)",
            _hh_fmt_int(od_3p["n_games"]),
            _hh_fmt_int(od_3p["n_shots"]),
            _hh_fmt_num(od_3p["dispersion_ratio"]; digits = 3),
            _hh_fmt_num(od_3p["sigma_game"]; digits = 3) * " [$(_hh_fmt_num(od_3p["sigma_ci_low"]; digits=3)), $(_hh_fmt_num(od_3p["sigma_ci_high"]; digits=3))]",
            _hh_fmt_pp(abs(od_3p["plus_1sd_pp"]); signed = false),
            _hh_fmt_pval(od_3p["p_value"]),
        ],
        [
            "Free Throws (≥4 FTA)",
            _hh_fmt_int(od_ft["n_games"]),
            _hh_fmt_int(od_ft["n_shots"]),
            _hh_fmt_num(od_ft["dispersion_ratio"]; digits = 3),
            _hh_fmt_num(od_ft["sigma_game"]; digits = 3) * " [$(_hh_fmt_num(od_ft["sigma_ci_low"]; digits=3)), $(_hh_fmt_num(od_ft["sigma_ci_high"]; digits=3))]",
            _hh_fmt_pp(od_ft["plus_1sd_pp"]),
            _hh_fmt_pval(od_ft["p_value"]),
        ],
    ]
    sec5_tbl = data_table(
        ["Domain", "Games", "Shots", "Dispersion φ", "Game SD σ (95% CI)", "+1 SD Effect", "LRT p-value"],
        od_rows;
        caption = "Table 4: Exact 21-point Gauss–Hermite estimates of latent game-to-game shooting volatility.",
    )

    sec6 = DOM.section(
        DOM.h2("6. Star Case Studies: Stephen Curry vs. Giannis Antetokounmpo"),
        DOM.p(
            "Beyond league averages, fans naturally ask about superstars with radically different shot diets: ",
            DOM.strong("Stephen Curry"),
            " (the quintessential perimeter shooter) and ",
            DOM.strong("Giannis Antetokounmpo"),
            " (the relentless paint force).",
        ),
        DOM.p(
            "• ",
            DOM.strong("Mirror-Image Shot Profiles"),
            ": Across $(curry["n_games"]) games ($(_hh_fmt_int(curry["fga"])) FGA), $(_hh_fmt_pct(curry["three_pt_rate"])) of Curry's attempts are threes (shooting $(_hh_fmt_pct(curry["fg3_pct"]))) at an average distance of $(_hh_fmt_num(curry["mean_dist"]; digits=1)) ft and $(_hh_fmt_pct(curry["ft_pct"])) FT%. Across $(giannis["n_games"]) games ($(_hh_fmt_int(giannis["fga"])) FGA), Giannis shoots just $(_hh_fmt_pct(giannis["three_pt_rate"])) threes at $(_hh_fmt_num(giannis["mean_dist"]; digits=1)) ft average distance, converting $(_hh_fmt_pct(giannis["fg_pct"])) from the field alongside $(_hh_fmt_int(giannis["fta"])) free throws at $(_hh_fmt_pct(giannis["ft_pct"])).",
        ),
        DOM.p(
            "• ",
            DOM.strong("Field-Goal Heat Checks Without a Hidden Zone"),
            ": After a make, Curry's 3PT rate jumps $(_hh_fmt_pp(curry["heat_check_3pr_pp"])) and average distance stretches +$(_hh_fmt_num(curry["heat_check_dist_ft"])) ft (",
            tex("\\Delta \\widehat{\\text{xFG}}"),
            " = $(_hh_fmt_pp(curry["heat_check_k1_pp"]))); Giannis also steps out +$(_hh_fmt_num(giannis["heat_check_dist_ft"])) ft (",
            tex("\\Delta \\widehat{\\text{xFG}}"),
            " = $(_hh_fmt_pp(giannis["heat_check_k1_pp"]))). After difficulty adjustment, neither shows a positive sequential hot hand (Curry $(_hh_fmt_pp(curry["debiased_resid_k1_pp"])), ",
            tex("p $(_hh_fmt_pval_eq(curry["resid_k1_p_value"]))"),
            "; Giannis $(_hh_fmt_pp(giannis["debiased_resid_k1_pp"])), ",
            tex("p $(_hh_fmt_pval_eq(giannis["resid_k1_p_value"]))"),
            "), and both have ",
            tex("\\hat{\\sigma}_{\\text{game}} = 0.000"),
            " (dispersion $(_hh_fmt_num(curry["dispersion_ratio"]; digits=3)) for Curry, $(_hh_fmt_num(giannis["dispersion_ratio"]; digits=3)) for Giannis). Across high-volume scorers league-wide, most stars cluster near zero night-to-night volatility.",
        ),
        DOM.p(
            "• ",
            DOM.strong("A Notable Free-Throw Contrast"),
            ": Across $(giannis["ft_pair_n"]) two-shot free-throw trips, Giannis displays a ",
            DOM.strong(_hh_fmt_pp(giannis["ft_pair_diff_pp"])),
            " Shot 2 lift after making Shot 1 (subject to single-season sampling noise, whereas Curry's $(_hh_fmt_pct(curry["ft_pct"])) accuracy leaves too few misses across $(curry["ft_pair_n"]) trips, $(_hh_fmt_pp(curry["ft_pair_diff_pp"]))). This mirrors the league-wide finding: unguarded mechanical rhythm matters most where shooting consistency is fragile.",
        ),
        DOM.p(
            "• ",
            DOM.strong("Anatomy of Their Hottest Nights"),
            ": Figure 8 tracks both stars' top excess-make nights of $(ds["season_label"]): Curry on $(c_hot["game_date"]) vs. $(c_hot["opp_team_abbrev"]) ($(c_hot["fgm"])/$(c_hot["fga"]) FG, $(c_hot["fg3m"])/$(c_hot["fg3a"]) 3PT, +$(_hh_fmt_num(c_hot["excess_makes"]; digits=1)) excess makes, max streak $(c_hot["max_make_streak"])) and Giannis on $(g_hot["game_date"]) vs. $(g_hot["opp_team_abbrev"]) ($(g_hot["fgm"])/$(g_hot["fga"]) FG, +$(_hh_fmt_num(g_hot["excess_makes"]; digits=1)) excess makes, max streak $(g_hot["max_make_streak"])). Crucially, under pure independent ",
            tex("\\text{Bernoulli}(\\widehat{\\text{xFG}}_{t})"),
            " draws with zero Zone state, nights at least that hot occur with probability $(_hh_fmt_pct(c_hot["prob_ge_obs"]; digits=2)) for Curry and $(_hh_fmt_pct(g_hot["prob_ge_obs"]; digits=2)) for Giannis—meaning roughly one such eruption in expectation (and one matching cold night, e.g., Curry's $(c_cold["fgm"])/$(c_cold["fga"]) on $(c_cold["game_date"]) at $(_hh_fmt_pct(c_cold["prob_le_obs"]; digits=1)) and Giannis's $(g_cold["fgm"])/$(g_cold["fga"]) on $(g_cold["game_date"]) at $(_hh_fmt_pct(g_cold["prob_le_obs"]; digits=1))) is unsurprising over a ~70-game season by pure chance.",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig7_curry_vs_giannis"]);
            number = "Figure 7",
            title = "Curry vs. Giannis Shooting Decomposition and High-Volume Scorer Landscape",
            caption = "Panel A: Contrast breakdown after makes vs. misses across raw FG%, Heat Check difficulty, residual hot hand, and paired free throws (Giannis paired FT contrast reaches $(_hh_fmt_pp(giannis["ft_pair_diff_pp"]; digits=1))). Panel B: High-volume league scorers plotted by Heat Check shift vs. game-level volatility " *
            tex("\\hat{\\sigma}_{\\text{game}}") *
            ".",
        ),
        figure_block(
            joinpath(fig_dir, figs["fig8_zone_timelines"]);
            number = "Figure 8",
            title = "Shot-by-Shot Cumulative Excess Makes and HMM Posterior P(Zone) in Peak $(ds["season_label"]) Games",
            caption = "Solid curve (left axis): cumulative excess makes " *
            tex("\\sum (y_t - \\widehat{\\text{xFG}}_t)") *
            ". Dashed curve (right axis): smoothed 2-state HMM posterior " *
            tex("P(\\text{Zone})") *
            ". Both signature eruptions fall squarely within the ~1% tail expected under pure independent shooting.",
        ),
    )

    star_rows = []
    for r in cases["league_stars"]
        push!(
            star_rows,
            [
                r["player_name"],
                _hh_fmt_int(r["fga"]),
                _hh_fmt_pct(r["fg_pct"]),
                _hh_fmt_pct(r["three_pt_rate"]),
                _hh_fmt_pct(r["ft_pct"]),
                _hh_fmt_pp(r["heat_check_k1_pp"]),
                _hh_fmt_pp(r["debiased_resid_k1_pp"]),
                _hh_fmt_num(r["sigma_game"]; digits = 3),
            ],
        )
    end
    sec6_tbl = data_table(
        ["Player", "FGA", "FG%", "3PT Rate", "FT%", "Heat Check ΔxFG", "Residual k=1", "Game σ"],
        star_rows;
        caption = "Table 5: Top $(ds["season_label"]) volume scorers (plus Curry and Giannis) across shot mix, Heat Check shift, residual hot hand, and game volatility.",
    )

    sec7 = DOM.section(
        DOM.h2("7. Synthesis & Limitations: Why Pickup Players Still Feel \"The Zone\""),
        DOM.p(
            "Across $(_hh_fmt_int(ds["n_total_shots"])) shots in the $(ds["season_label"]) NBA season, the verdict is nuanced and clear: ",
            DOM.strong("supernatural field-goal \"Zone\" states that add +10–20% to shot-making are not supported by this NBA regular-season dataset"),
            ". Once we strip away Miller–Sanjurjo selection bias and shot-difficulty shifts via pre-shot ",
            tex("\\widehat{\\text{xFG}}"),
            ", league-wide field-goal sequences show zero net sequential carryover and negligible night-to-night variance.",
        ),
        DOM.p(
            "Yet the Hot Hand is not entirely imaginary. First, ",
            DOM.strong("unguarded free throws reveal a genuine ~+1.6% to +2.2% within-trip carryover and significant night-to-night state variance"),
            " (",
            tex("\\hat{\\sigma}_{\\text{FT}} = $(_hh_fmt_num(od_ft["sigma_game"]; digits=3)),\\; p $(_hh_fmt_pval_eq(od_ft["p_value"]))"),
            "). Second, ",
            DOM.strong("rim finishes carry $(_hh_fmt_pp(sub_rim["prev_make_pp"])) momentum while 3-pointers dip $(_hh_fmt_pp(sub_3p["prev_make_pp"])), likely reflecting tighter defensive closeouts"),
            ". Finally, pickup players experience the Zone far more vividly than NBA tracking indicates for two reasons: (1) recreational defenses do not punish heat checks with NBA-level closeouts and traps, allowing confidence and open looks to compound; and (2) pure randomness produces 4–5 make streaks and ~1% eruption nights in expectation over a season, which human memory selectively remembers.",
        ),
        callout_box(
            "Methodological Limitations & Future Directions",
            [
                "1. Public ESPN Play-by-Play logs record coordinates, shot types, and game clocks, but lack optical defender proximity and shot-clock time remaining; defensive closeout tightening after makes is therefore absorbed into negative perimeter residuals.",
                "2. This study analyzes one full regular season ($(ds["season_label"]); $(_hh_fmt_int(ds["n_games"])) games, $(_hh_fmt_int(ds["n_total_shots"])) shots) for temporal consistency and fast reproducibility. Incorporating optical defender-distance tracking or multi-season panels could cleanly separate defensive reaction from shooter physiology.",
            ];
            kind = :caution,
        ),
    )

    return [hero, kpis, verdict, sec1, sec1_tbl, sec2, sec2_tbl, sec3, sec3_tbl, sec4, sec5, sec5_tbl, sec6, sec6_tbl, sec7]
end
